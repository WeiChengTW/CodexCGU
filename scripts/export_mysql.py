#!/usr/bin/env python3
"""Export the CGU SQLite database for import into an empty MariaDB database."""

import argparse
import math
import re
import sqlite3
from contextlib import closing, nullcontext
from io import StringIO
from pathlib import Path
from tempfile import NamedTemporaryFile
from zipfile import ZIP_DEFLATED, ZipFile


INDEXED_TEXT_LENGTHS = {
    ("departments", "slug"): 64,
    ("departments", "source_dir"): 255,
    ("source_documents", "path"): 255,
    ("curricula", "program_name"): 128,
    ("courses", "course_code"): 32,
    ("courses", "name"): 255,
    ("courses", "provider_unit_type"): 32,
    ("courses", "provider_name"): 128,
    ("course_offerings", "raw_text"): 640,
}
TEXT_ESCAPES = str.maketrans({
    "\\": "\\\\", "'": "''", "\x00": "\\0", "\n": "\\n",
    "\r": "\\r", "\t": "\\t", "\x1a": "\\Z",
})
MAX_INSERT_BYTES = 128 * 1024
TEXT_CHUNK_CHARACTERS = 24_000
PART_BYTES = 2 * 1024 * 1024
SESSION_SETTINGS = (
    "SET NAMES utf8mb4;\n"
    "SET SESSION sql_mode = 'STRICT_TRANS_TABLES,NO_AUTO_VALUE_ON_ZERO';\n"
    "SET SESSION FOREIGN_KEY_CHECKS = 1;\n"
    "SET SESSION group_concat_max_len = 1048576;\n"
)


def ident(name):
    return "`" + name.replace("`", "``") + "`"


def literal(value):
    if value is None:
        return "NULL"
    if isinstance(value, (int, float)) and math.isfinite(value):
        return str(value)
    if isinstance(value, str):
        return "'" + value.translate(TEXT_ESCAPES) + "'"
    raise ValueError(f"Unsupported SQLite value type: {type(value).__name__}")


def create_table(sqlite, out, name, columns):
    definitions = []
    for column in columns:
        kind = column["type"].upper()
        mysql_type = {
            "INTEGER": "BIGINT",
            "REAL": "DOUBLE",
            "TEXT": "LONGTEXT",
        }[kind]
        if kind == "TEXT":
            length = INDEXED_TEXT_LENGTHS.get((name, column["name"]))
            if length is None and column["dflt_value"] is not None:
                length = 255
            if length is not None:
                mysql_type = f"VARCHAR({length})"
                sql_name = '"' + column["name"].replace('"', '""') + '"'
                (actual,) = sqlite.execute(
                    f"SELECT max(length({sql_name})) FROM {ident(name)}"
                ).fetchone()
                if actual is not None and actual > length:
                    raise ValueError(f"{name}.{column['name']} exceeds {mysql_type}")
        definition = f"{ident(column['name'])} {mysql_type}"
        if column["pk"]:
            definition += " NOT NULL AUTO_INCREMENT PRIMARY KEY"
        elif column["notnull"]:
            definition += " NOT NULL"
        if column["dflt_value"] is not None:
            definition += f" DEFAULT {column['dflt_value']}"
        definitions.append(definition)

    for idx in sqlite.execute("SELECT * FROM pragma_index_list(?) ORDER BY origin, name", (name,)):
        keys = [
            ident(row["name"])
            for row in sqlite.execute("SELECT * FROM pragma_index_info(?) ORDER BY seqno", (idx["name"],))
        ]
        if idx["origin"] == "u":
            definitions.append(f"UNIQUE KEY ({', '.join(keys)})")
        else:
            definitions.append(f"KEY {ident(idx['name'])} ({', '.join(keys)})")

    for fk in sqlite.execute("SELECT * FROM pragma_foreign_key_list(?) ORDER BY id", (name,)):
        definitions.append(
            f"FOREIGN KEY ({ident(fk['from'])}) REFERENCES {ident(fk['table'])} ({ident(fk['to'])})"
        )

    if name == "courses":
        definitions.append("CHECK (`provider_unit_type` IN ('department','general_center','honors'))")
    if any(col["name"] == "source_page" for col in columns):
        definitions.append("CHECK (`source_page` > 0)")

    out.write(f"CREATE TABLE {ident(name)} (\n  ")
    out.write(",\n  ".join(definitions))
    out.write("\n) ENGINE=InnoDB ROW_FORMAT=DYNAMIC DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;\n\n")


def insert_statements(sqlite, name, columns):
    header = f"INSERT INTO {ident(name)} ({', '.join(ident(col['name']) for col in columns)}) VALUES\n"
    text_index = next((i for i, col in enumerate(columns) if col["name"] == "extracted_text"), None)
    batch = []
    header_bytes = len(header.encode("utf-8"))
    batch_bytes = header_bytes
    for row in sqlite.execute(f"SELECT * FROM {ident(name)} ORDER BY id"):
        cells = list(row)
        raw_text = cells[text_index] if text_index is not None else None
        append_statements = []
        if raw_text is not None and len(raw_text) > TEXT_CHUNK_CHARACTERS:
            cells[text_index] = raw_text[:TEXT_CHUNK_CHARACTERS]
            for offset in range(TEXT_CHUNK_CHARACTERS, len(raw_text), TEXT_CHUNK_CHARACTERS):
                piece = literal(raw_text[offset : offset + TEXT_CHUNK_CHARACTERS])
                append_statements.append(
                    f"UPDATE {ident(name)} SET `extracted_text` = CONCAT(`extracted_text`, {piece}) "
                    f"WHERE `id` = {row['id']};\n"
                )
        values = "(" + ", ".join(map(literal, cells)) + ")"
        size = len(values.encode("utf-8")) + 2
        if header_bytes + size > MAX_INSERT_BYTES:
            raise ValueError(f"{name} row {row['id']} exceeds the SQL statement size limit")
        if batch and (append_statements or batch_bytes + size > MAX_INSERT_BYTES):
            yield header + ",\n".join(batch) + ";\n"
            batch.clear()
            batch_bytes = header_bytes
        if append_statements:
            # Keep all chunks for this row together in the same transaction.
            yield header + values + ";\n" + "".join(append_statements)
        else:
            batch.append(values)
            batch_bytes += size
    if batch:
        yield header + ",\n".join(batch) + ";\n"


def write_views(db, out):
    for name, sql in db.execute("SELECT name, sql FROM sqlite_schema WHERE type='view' ORDER BY rowid"):
        select = sql.split(" AS\n", 1)[1]
        if name == "all_courses":
            select = re.sub(
                r"group_concat\(pr\.requirement_type \|\| '=' \|\|\s+"
                r"COALESCE\(pr\.threshold_value, pr\.description\), '；'\)",
                "GROUP_CONCAT(CONCAT(pr.requirement_type, '=', "
                "COALESCE(pr.threshold_value, pr.description)) "
                "ORDER BY pr.applicable_entry_year, pr.id SEPARATOR '；')", select,
            )
        if "||" in select:
            raise ValueError(f"Unsupported SQLite expression in view {name}")
        out.write(f"CREATE SQL SECURITY INVOKER VIEW {ident(name)} AS\n{select};\n\n")


def write_dump(db, out, parts, database, tables, table_order):
    use_database = f"USE {ident(database)};\n\n"
    connection_setup = SESSION_SETTINGS + use_database
    schema = StringIO()
    schema.write(SESSION_SETTINGS)
    schema.write(f"CREATE DATABASE IF NOT EXISTS {ident(database)} CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;\n")
    schema.write(use_database)
    for name in table_order:
        create_table(db, schema, name, tables[name])
    out.write(schema.getvalue())
    if parts is not None:
        parts.writestr("00_schema.sql", schema.getvalue())

    part_number = 1
    part_size = 0
    statements = []
    for name in table_order:
        for statement in insert_statements(db, name, tables[name]):
            size = len(statement.encode("utf-8"))
            if statements and part_size + size > PART_BYTES:
                transaction = "START TRANSACTION;\n" + "".join(statements) + "COMMIT;\n\n"
                out.write(transaction)
                if parts is not None:
                    parts.writestr(f"{part_number:02d}_data.sql", connection_setup + transaction)
                part_number += 1
                part_size = 0
                statements.clear()
            statements.append(statement)
            part_size += size
    if statements:
        transaction = "START TRANSACTION;\n" + "".join(statements) + "COMMIT;\n\n"
        out.write(transaction)
        if parts is not None:
            parts.writestr(f"{part_number:02d}_data.sql", connection_setup + transaction)

    views = StringIO()
    write_views(db, views)
    out.write(views.getvalue())
    if parts is not None:
        parts.writestr("99_views.sql", connection_setup + views.getvalue())


def export(sqlite_path, output, database, parts_zip=None):
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]{0,63}", database):
        raise ValueError("Expected a MySQL database identifier")
    with closing(sqlite3.connect(sqlite_path.resolve().as_uri() + "?mode=ro", uri=True)) as db:
        if db.execute("PRAGMA integrity_check").fetchall() != [("ok",)] or db.execute(
            "PRAGMA foreign_key_check"
        ).fetchone():
            raise ValueError("SQLite integrity or foreign key check failed")
        db.row_factory = sqlite3.Row
        tables = {r["name"]: list(db.execute("SELECT * FROM pragma_table_info(?) ORDER BY cid", (r["name"],)))
                  for r in db.execute("SELECT name FROM sqlite_schema WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name")}
        table_order = []
        while len(table_order) < len(tables):
            available = [
                name for name in tables if name not in table_order
                and all(fk["table"] in table_order
                        for fk in db.execute("SELECT * FROM pragma_foreign_key_list(?)", (name,)))
            ]
            if not available:
                raise ValueError("Unresolved table dependencies")
            table_order.extend(available)

        with NamedTemporaryFile(mode="w", encoding="utf-8", newline="\n", dir=output.parent,
                                prefix=f".{output.name}.", delete=False) as out:
            temporary = Path(out.name)
            try:
                with (ZipFile(parts_zip, "w", compression=ZIP_DEFLATED) if parts_zip else nullcontext()) as parts:
                    write_dump(db, out, parts, database, tables, table_order)
                out.close()
                temporary.replace(output)
            finally:
                temporary.unlink(missing_ok=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=Path("cgu_courses.db"))
    parser.add_argument("--output", type=Path, default=Path("cgu_courses_mysql.sql"))
    parser.add_argument("--database", default="cgu_courses")
    parser.add_argument("--parts-zip", type=Path, help="Also write numbered SQL files for separate imports")
    args = parser.parse_args()
    export(args.source, args.output, args.database, args.parts_zip)
