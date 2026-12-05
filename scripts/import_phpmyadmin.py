"""Upload a CGU SQL export through phpMyAdmin and verify it against SQLite."""

import argparse
import gzip
import hashlib
import http.cookiejar
import re
import sqlite3
import sys
import uuid
from contextlib import closing
from html.parser import HTMLParser
from pathlib import Path
from urllib.error import URLError
from urllib.parse import parse_qs, urlencode, urljoin, urlsplit
from urllib.request import (
    HTTPCookieProcessor,
    HTTPRedirectHandler,
    Request,
    build_opener,
)


class ImportFailure(Exception):
    pass


def origin(url):
    parts = urlsplit(url)
    return parts.scheme, parts.hostname, parts.port or (443 if parts.scheme == "https" else 80)


class SameOriginRedirect(HTTPRedirectHandler):
    def redirect_request(self, request, response, code, message, headers, new_url):
        if origin(new_url) != origin(request.full_url):
            raise ImportFailure("phpMyAdmin redirected to a different origin")
        return super().redirect_request(request, response, code, message, headers, new_url)


class Page(HTMLParser):
    def __init__(self, url, markup):
        super().__init__()
        self.url = url
        self.forms = {}
        self.databases = set()
        self.alerts = []
        self.result_values = []
        self.form = None
        self.alert = None
        self.alert_depth = 0
        self.noscript = False
        self.feed(markup)
        self.close()

    def handle_starttag(self, tag, attributes):
        attrs = dict(attributes)
        if tag == "form" and attrs.get("id"):
            self.form = {"action": attrs.get("action", ""), "fields": {}}
            self.forms[attrs["id"]] = self.form
        elif tag == "input" and self.form is not None and attrs.get("name"):
            if attrs.get("type") == "hidden" or attrs["name"] == "sql_delimiter":
                self.form["fields"][attrs["name"]] = attrs.get("value", "")
        elif tag == "a" and "href" in attrs:
            query = parse_qs(urlsplit(attrs["href"]).query)
            self.databases.update(query.get("db", []))
        elif tag == "noscript":
            self.noscript = True

        if tag != "div" or self.noscript:
            return
        if self.alert is not None:
            self.alert_depth += 1
            return
        alert_styles = {"alert-success", "alert-danger", "alert-warning", "success", "error"}
        if alert_styles.intersection(attrs.get("class", "").split()):
            self.alert = []
            self.alert_depth = 1

    def handle_endtag(self, tag):
        if tag == "form":
            self.form = None
        elif tag == "noscript":
            self.noscript = False
        elif tag == "div" and self.alert is not None:
            self.alert_depth -= 1
            if not self.alert_depth:
                self.alerts.append(" ".join(" ".join(self.alert).split()))
                self.alert = None

    def handle_data(self, data):
        value = data.strip()
        if value.startswith("CGU_VERIFY_V1|"):
            self.result_values.append(value)
        if self.alert is not None and value:
            self.alert.append(value)

    def form_for(self, form_id):
        form = self.forms.get(form_id)
        if form is None or not form["fields"].get("token"):
            raise ImportFailure(f"phpMyAdmin did not provide the {form_id} form. Check access.")
        action = urljoin(self.url, form["action"])
        if origin(action) != origin(self.url) or parse_qs(urlsplit(action).query).get("route") != ["/import"]:
            raise ImportFailure(f"phpMyAdmin returned an unexpected action for {form_id}")
        return action, form["fields"].copy()


class PhpMyAdmin:
    def __init__(self, url, timeout):
        self.index = urljoin(url.rstrip("/") + "/", "index.php")
        self.timeout = timeout
        self.opener = build_opener(
            HTTPCookieProcessor(http.cookiejar.CookieJar()), SameOriginRedirect()
        )

    def request(self, url, data=None, headers=None):
        request = Request(url, data=data, headers=headers or {})
        with self.opener.open(request, timeout=self.timeout) as response:
            markup = response.read().decode(response.headers.get_content_charset("utf-8"))
            return Page(response.url, markup)

    def page(self, route, **params):
        return self.request(f"{self.index}?{urlencode({'route': route, 'lang': 'en', **params})}")

    def upload(self, database, archive):
        page = self.page("/server/import")
        if database.casefold() in {name.casefold() for name in page.databases}:
            raise ImportFailure(f"Database {database} already exists. Upload stopped.")
        action, fields = page.form_for("import_file_form")
        size_limit = int(fields.get("MAX_FILE_SIZE", "0"))
        if size_limit and archive.stat().st_size > size_limit:
            raise ImportFailure(f"Upload exceeds phpMyAdmin's {size_limit:,}-byte limit")
        fields.update(
            charset_of_file="utf-8",
            skip_queries="0",
            fk_checks="1",
            format="sql",
            sql_compatibility="NONE",
            sql_no_auto_value_on_zero="something",
        )
        boundary = "phpmyadmin-" + uuid.uuid4().hex
        parts = [
            f'--{boundary}\r\nContent-Disposition: form-data; name="{key}"\r\n\r\n{value}\r\n'.encode()
            for key, value in fields.items()
        ]
        filename = "cgu_courses.sql.gz" if archive.suffix == ".gz" else "cgu_courses.sql"
        mime = "application/gzip" if archive.suffix == ".gz" else "application/sql"
        parts.extend([
            (f'--{boundary}\r\nContent-Disposition: form-data; name="import_file"; '
             f'filename="{filename}"\r\nContent-Type: {mime}\r\n\r\n').encode(),
            archive.read_bytes(),
            f"\r\n--{boundary}--\r\n".encode(),
        ])
        response = self.request(action, b"".join(parts), {
            "Content-Type": f"multipart/form-data; boundary={boundary}",
            "Referer": page.url,
        })
        return response, fields

    def query(self, database, query):
        page = self.page("/database/sql", db=database)
        action, fields = page.form_for("sqlqueryform")
        fields.update(db=database, sql_query=query, SQL="Go", fk_checks="1")
        response = self.request(action, urlencode(fields).encode(), {
            "Content-Type": "application/x-www-form-urlencoded",
            "Referer": page.url,
        })
        return response, fields


def quote(identifier):
    return "`" + identifier.replace("`", "``") + "`"


def verify_export_header(archive, database):
    read = gzip.open if archive.suffix == ".gz" else open
    with read(archive, "rb") as file:
        header = file.read(16_384).decode("utf-8", errors="ignore")
    name = re.escape(quote(database))
    create = re.search(rf"^CREATE\s+DATABASE\s+{name}(?=\s|;)[^;]*;", header, re.M | re.I)
    use = re.search(rf"^USE\s+{name}\s*;", header, re.M | re.I)
    if not create or not use or create.end() > use.start():
        raise ImportFailure(f"SQL must create fresh database {database} before selecting it")


def verification_query(sqlite_file):
    checks = {}
    expected = {}
    with closing(sqlite3.connect(sqlite_file.resolve().as_uri() + "?mode=ro", uri=True)) as db:
        tables_and_views = db.execute("""
            SELECT type, name FROM sqlite_schema
            WHERE type IN ('table', 'view') AND name NOT LIKE 'sqlite_%'
            ORDER BY type, name
        """).fetchall()
        for kind, name in tables_and_views:
            checks[name] = f"SELECT COUNT(*) FROM {quote(name)}"
        checks.update({
            "offering_sources": "SELECT COUNT(source_document_id) FROM course_offerings",
            "offering_pages": "SELECT COUNT(source_page) FROM course_offerings",
            "offering_curricula": "SELECT COUNT(curriculum_id) FROM course_offerings",
            "requirement_pages": "SELECT COUNT(source_page) FROM program_requirements",
        })
        for name, query in checks.items():
            expected[name] = str(db.execute(query).fetchone()[0])
        document_id, body = db.execute("""
            SELECT id, extracted_text FROM source_documents WHERE extracted_text IS NOT NULL
            ORDER BY LENGTH(CAST(extracted_text AS BLOB)) DESC, id LIMIT 1
        """).fetchone()
        checks["source_text_sha256"] = (
            f"SELECT SHA2(extracted_text, 256) FROM source_documents WHERE id = {document_id}"
        )
        expected["source_text_sha256"] = hashlib.sha256(body.encode()).hexdigest()

    metrics = ",\n  ".join(f"({query})" for query in checks.values())
    return f"SELECT CONCAT_WS('|', 'CGU_VERIFY_V1',\n  {metrics}) AS verification", expected


def report_alerts(page, fields):
    for alert in dict.fromkeys(page.alerts):
        for key in ("token", "noplugin"):
            if fields.get(key):
                alert = alert.replace(fields[key], "[redacted]")
        if alert:
            print(alert[:350])


def verify_remote(client, database, query, expected):
    response, fields = client.query(database, query)
    for result in response.result_values:
        values = result.split("|")[1:]
        if len(values) != len(expected):
            continue
        mismatches = [name for (name, wanted), found in zip(expected.items(), values) if wanted != found]
        if mismatches:
            raise ImportFailure("Verification mismatch for " + ", ".join(mismatches))
        print(f"Verified {len(values)} SQLite comparisons in {database}, including table counts, "
              "view counts, source links and one source-text checksum.")
        print(
            f"Courses {expected['courses']}; offerings {expected['course_offerings']}; "
            f"sources {expected['source_documents']}; department rules {expected['program_requirements']}."
        )
        return
    report_alerts(response, fields)
    raise ImportFailure("phpMyAdmin did not return the expected verification result")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--url", required=True, help="phpMyAdmin base URL")
    parser.add_argument("--database", default="cgu_courses")
    parser.add_argument("--sqlite", type=Path, default=Path("cgu_courses.db"))
    parser.add_argument("--timeout", type=float, default=240)
    parser.add_argument("--verify-only", action="store_true")
    parser.add_argument("archive", type=Path, nargs="?", help="SQL or gzipped SQL file")
    args = parser.parse_args()
    if not re.fullmatch(r"[a-zA-Z][a-zA-Z0-9_]{0,63}", args.database):
        parser.error("--database must be a valid unqualified MySQL database name")
    if not args.verify_only and args.archive is None:
        parser.error("archive is required unless --verify-only is set")
    url = urlsplit(args.url)
    if url.scheme not in {"http", "https"} or not url.hostname or url.username or url.password:
        parser.error("--url must be an HTTP(S) phpMyAdmin URL without embedded credentials")

    try:
        query, expected = verification_query(args.sqlite)
        client = PhpMyAdmin(args.url, args.timeout)
        if not args.verify_only:
            verify_export_header(args.archive, args.database)
            response, fields = client.upload(args.database, args.archive)
            report_alerts(response, fields)
        verify_remote(client, args.database, query, expected)
    except (ImportFailure, URLError, OSError, sqlite3.Error, ValueError) as error:
        print(f"phpMyAdmin: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
