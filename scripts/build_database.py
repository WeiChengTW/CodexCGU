#!/usr/bin/env python3
"""Build a traceable SQLite course database from the CGU source directory.

The crawler export contains both formal curriculum documents and unrelated web
pages.  This importer keeps an inventory of every source, then structures the
course tables that can be read with high confidence.  For PDFs whose text layer
is incomplete, the raw extracted text and an extraction issue are retained so
the missing rows can be reviewed or OCRed later.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import re
import sqlite3
from contextlib import closing
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import Iterable, Optional


try:
    from pypdf import PdfReader
except ImportError as exc:  # pragma: no cover - exercised in user environments
    raise SystemExit(
        "需要 pypdf 才能讀取 PDF。請先執行 python3 -m pip install pypdf"
    ) from exc

try:
    from honors import parse_honors
except ImportError:  # pragma: no cover
    parse_honors = None

try:
    from department import parse_department
except ImportError:  # pragma: no cover
    parse_department = None

try:
    from general import parse_general
except ImportError:  # pragma: no cover
    parse_general = None


YEAR_RE = re.compile(r"(?<!\d)(11[2-9]|12\d)(?!\d)")
CODE_RE = re.compile(r"\b[A-Z]{1,5}\d{3,5}\b")
NUMBER_RE = re.compile(r"(?<!\d)(\d+(?:\.\d+)?)(?!\d)")
COURSE_NAME_EXCLUDE = (
    "課程名稱", "科目名稱", "畢業學分", "必修學分", "選修學分", "通識學分",
    "小計", "備註", "課程分類", "課程性質", "修課年級", "科目代號",
)


def is_summary_row(name: str) -> bool:
    compact = clean(name).replace(" ", "")
    if compact in {"必修", "選修", "小計", "合計", "畢業學分"}:
        return True
    return bool(re.search(
        r"^(?:\(?[一二三四五六七八九十\d]+\)?[.、．]?\s*)?(?:系)?(?:必修|選修)(?:至少|至多)?$|"
        r"^(?:系選修|系必修|選修他系|管院共構必修|深耕學園必修)|"
        r"(?:課程至少|課程如下|畢業學分|修課規定)", compact
    ))


DATABASE_DIR = Path(__file__).resolve().parents[1] / "database"
SCHEMA = (DATABASE_DIR / "schema.sql").read_text(encoding="utf-8")


def clean(value: object) -> str:
    return re.sub(r"\s+", " ", str(value or "")).strip()


def slug(text: str) -> str:
    result = re.sub(r"[^0-9A-Za-z一-龥]+", "_", text).strip("_")
    return result or "unit"


def year_from(text: str) -> Optional[int]:
    match = YEAR_RE.search(text)
    return int(match.group(1)) if match else None


def semester_from(text: str) -> Optional[str]:
    match = re.search(r"(11[2-9]|12\d)\s*[-_年]?\s*([12])", text)
    return match.group(2) if match else None


def number(value: object) -> Optional[float]:
    if value is None:
        return None
    match = NUMBER_RE.search(clean(value).replace(",", ""))
    return float(match.group(1)) if match else None


def requirement(value: object) -> Optional[str]:
    text = clean(value)
    if "必" in text:
        return "required"
    if "選" in text:
        return "elective"
    return None


def infer_kind(path: Path) -> str:
    is_pdf = path.suffix.lower() == ".pdf"
    if is_pdf and "通識課表" in path.parts:
        return "general_course_schedule"
    if is_pdf and "榮譽學程手冊" in path.parts:
        return "honors_manual"
    # Formal department curriculum documents have several naming variants.
    # A generic "課表" page is only a web index and must not become a curriculum.
    if re.search(r"必選修|必修科目|入學.*科目", path.name):
        return "department_curriculum"
    if path.suffix.lower() == ".pdf" and (
        "大學部" in path.name or "學士班" in path.name or "學士學位" in path.name
    ) and (re.search(r"(?:^|[_\- ])(?:112|113|114|115)(?:[^0-9]|$)", path.name)
           or "學士學位學程" in path.name):
        return "department_curriculum"
    if path.suffix.lower() == ".pdf":
        return "pdf"
    if path.suffix.lower() == ".csv":
        return "table_export"
    if path.suffix.lower() in {".txt", ".html", ".htm"}:
        return "web_export"
    return "other"


def read_pdf(path: Path) -> tuple[str, str, Optional[str]]:
    try:
        reader = PdfReader(str(path))
        pages = []
        for page in reader.pages:
            pages.append(page.extract_text() or "")
        text = "\n\n".join(pages)
        if not text.strip():
            return "", "no_text", None
        if len(text.strip()) < 500:
            return text, "low_text", None
        return text, "ok", None
    except Exception as exc:  # keep source inventory even for damaged PDFs
        return "", "error", str(exc)


def read_text(path: Path) -> tuple[str, str, Optional[str]]:
    try:
        return path.read_text(encoding="utf-8-sig", errors="replace"), "ok", None
    except Exception as exc:
        return "", "error", str(exc)


def extract_source(path: Path) -> tuple[str, str, Optional[str]]:
    return read_pdf(path) if path.suffix.lower() == ".pdf" else read_text(path)


def discover_departments(root: Path) -> list[dict]:
    result = []
    for manifest in sorted(root.glob("**/manifest.json")):
        parts = manifest.parent.relative_to(root).parts
        if len(parts) < 2:
            continue
        college, name = parts[0], parts[1]
        result.append({"college": college, "name": name, "source_dir": str(manifest.parent)})
    return result


def csv_rows(path: Path) -> Iterable[tuple[list[str], list[str]]]:
    try:
        rows = list(csv.reader(path.open(encoding="utf-8-sig", errors="replace")))
    except Exception:
        return
    for index, row in enumerate(rows):
        header = [clean(x) for x in row]
        if any(x in header for x in ("課程名稱", "科目名稱")) and any("學分" in x for x in header):
            for data in rows[index + 1 :]:
                if data and any(clean(x) for x in data):
                    yield header, [clean(x) for x in data]
            return


def csv_course_records(path: Path, department: Optional[dict]) -> Iterable[dict]:
    for header, row in csv_rows(path):
        values = {header[i]: row[i] if i < len(row) else "" for i in range(len(header))}
        name = clean(values.get("課程名稱") or values.get("科目名稱") or values.get("課程名稱及課程大綱"))
        if not name or len(name) > 180 or is_summary_row(name) or any(x in name for x in COURSE_NAME_EXCLUDE):
            continue
        credits = number(values.get("學分"))
        if credits is None and "課程名稱及課程大綱" in values:
            credits = number(name)
        code_match = CODE_RE.search(values.get("科目代號", ""))
        req = requirement(values.get("必修/選修") or values.get("必 / 選") or values.get("課程性質"))
        category = clean(values.get("課程分類") or values.get("類別") or values.get("課程性質")) or "department"
        provider_type = "department" if department else "general_center"
        provider = department["name"] if department else "通識中心"
        yield {
            "code": code_match.group(0) if code_match else None,
            "name": re.sub(r"\s+", " ", name),
            "credits": credits,
            "requirement": req,
            "category": category,
            "grade_year": clean(values.get("年級") or values.get("修課 年級學期")),
            "semester": clean(values.get("學期")),
            "notes": clean(values.get("備註")),
            "provider_type": provider_type,
            "provider": provider,
            "confidence": "high",
            "raw": " | ".join(row),
        }


def candidate_name(text: str) -> str:
    text = clean(text)
    text = re.sub(r"^\s*[\d一二三四五六七八九十]+[.)、．]\s*", "", text)
    text = re.sub(r"^[*＊]\s*", "", text)
    text = re.sub(r"\s*(?:\d+(?:\.\d+)?)\s*學分.*$", "", text)
    return text.strip(" |/")


def pdf_course_records(text: str, kind: str, path: Path, department: Optional[dict]) -> Iterable[dict]:
    """Extract conservative rows from text-layer PDFs.

    PDF table extraction often interleaves columns. Rows are therefore marked
    medium confidence and retain the exact source line for review.
    """
    lines = [clean(x) for x in text.splitlines()]
    section = ""
    provider_type = "department" if department else ("honors" if kind == "honors_manual" else "general_center")
    provider = department["name"] if department else ("榮譽學程" if provider_type == "honors" else "通識中心")
    current_year = year_from(path.name) or year_from(text[:500])
    for i, line in enumerate(lines):
        if not line:
            continue
        if provider_type == "general_center":
            for marker in ("核心", "多元", "人文藝術", "社會科學", "自然科學", "運算思維", "跨域學習與實踐"):
                if marker in line and len(line) <= 60:
                    section = marker
        elif provider_type == "department":
            compact_line = line.replace(" ", "")
            if "必修" in compact_line and len(line) <= 50:
                section = "required"
            elif "選修" in compact_line and len(line) <= 50:
                section = "elective"
        if any(x in line for x in COURSE_NAME_EXCLUDE):
            continue
        # Numbered course rows and rows ending in a credit number are the safest.
        numbered = re.match(r"^\s*(\d{1,3})[.)、．]\s*(.+)$", line)
        credit_match = re.search(r"(?:/\s*)?(\d+(?:\.\d+)?)\s*學分\b", line)
        end_credit = re.search(r"\s([0-6](?:\.\d+)?)\s*$", line)
        if not numbered and not credit_match and not end_credit:
            continue
        source = line
        name = candidate_name(numbered.group(2) if numbered else line)
        credits = number(credit_match.group(1)) if credit_match else (number(end_credit.group(1)) if end_credit else None)
        # If a row wraps and its next line is a bare credit, join it.
        if credits is None and i + 1 < len(lines) and re.fullmatch(r"[0-6](?:\.\d+)?", lines[i + 1]):
            credits = number(lines[i + 1])
            source += " | " + lines[i + 1]
        if len(name) < 2 or len(name) > 100 or is_summary_row(name) or any(x in name for x in COURSE_NAME_EXCLUDE):
            continue
        if re.fullmatch(r"[\d\s./-]+", name) or "學年度" in name:
            continue
        code_match = CODE_RE.search(line)
        req = section if section in {"required", "elective"} else "unknown"
        if provider_type == "honors":
            req = "required"
        category = section or ("honors" if provider_type == "honors" else "department")
        yield {
            "code": code_match.group(0) if code_match else None,
            "name": name,
            "credits": credits,
            "requirement": req,
            "category": category,
            "grade_year": None,
            "semester": semester_from(path.name),
            "notes": None if credits is not None else "原始 PDF 未在同一列提供學分",
            "provider_type": provider_type,
            "provider": provider,
            "confidence": "medium",
            "raw": source,
            "academic_year": current_year,
        }


def parse_honors_known(text: str, year: int) -> list[dict]:
    names = {
        "批判性思考：閱讀與思辨": 3, "批判性思考:閱讀與思辨": 3,
        "批判性思考：品德與幸福": 3, "青年領袖論壇": 2,
        "英文專修學習": 12, "跨文化、健康、與醫療": 1,
        "國際醫療專業人才培育": 2, "自然語言處理": 3,
        "人工智慧與深度學習": 3, "國際跨域工程人才培育": 2,
        "智慧感測實務應用": 2, "智慧感測實務": 2,
        "物聯網產業創新應用個案": 3, "國際管理人才培育": 2,
        "人工智慧講座": 1, "海外研讀": 1,
    }
    records = []
    for name, credits in names.items():
        if name in text:
            records.append({
                "code": None, "name": name, "credits": credits,
                "requirement": "required", "category": "honors_program",
                "grade_year": None, "semester": None,
                "notes": "榮譽學程手冊課程規劃", "provider_type": "honors",
                "provider": "榮譽學程", "confidence": "high",
                "raw": name, "academic_year": year,
            })
    return records


def parse_general_requirements(text: str, year: int, source_id: int, con: sqlite3.Connection) -> None:
    normalized = re.sub(r"\s+", " ", text)
    patterns = [
        ("全人", 1, "全人領域學分"), ("英文", 6, "英文領域學分"),
        ("核心", 9, "核心領域學分"), ("多元", 9, "多元課程學分"),
    ]
    for kind, credits, description in patterns:
        con.execute(
            "INSERT INTO general_requirements(academic_year, requirement_type, required_credits, description, source_document_id) VALUES(?,?,?,?,?)",
            (year, kind, credits, description, source_id),
        )
    notes = []
    for pattern in (r"核心課程至少[^。]{0,80}", r"多元課程至少[^。]{0,80}", r"運算思維[^。]{0,120}", r"英文畢業門檻[^。]{0,120}"):
        notes.extend(re.findall(pattern, normalized))
    for note in notes:
        con.execute(
            "INSERT INTO general_requirements(academic_year, requirement_type, threshold_value, description, source_document_id) VALUES(?,?,?,?,?)",
            (year, "rule", note, note, source_id),
        )


def upsert_course(con: sqlite3.Connection, record: dict) -> int:
    if record["code"]:
        row = con.execute(
            "SELECT id FROM courses WHERE course_code=? AND provider_name=? AND provider_unit_type=? ORDER BY id LIMIT 1",
            (record["code"], record["provider"], record["provider_type"]),
        ).fetchone()
    else:
        row = con.execute(
            "SELECT id FROM courses WHERE course_code IS NULL AND name=? AND provider_name=? AND provider_unit_type=? ORDER BY id LIMIT 1",
            (record["name"], record["provider"], record["provider_type"]),
        ).fetchone()
    if row:
        if record.get("credits") is not None:
            con.execute("UPDATE courses SET credits=COALESCE(credits, ?) WHERE id=?", (record["credits"], row[0]))
        return int(row[0])
    con.execute(
        "INSERT OR IGNORE INTO courses(course_code,name,credits,provider_unit_type,provider_name,category) VALUES(?,?,?,?,?,?)",
        (record["code"], record["name"], record["credits"], record["provider_type"], record["provider"], record["category"]),
    )
    return int(con.execute("SELECT last_insert_rowid()").fetchone()[0])


def insert_offering(con: sqlite3.Connection, record: dict, source_id: int, department_id: Optional[int], curriculum_id: Optional[int], applicable_year: Optional[int], academic_year: Optional[int], semester: Optional[str]) -> int:
    course_id = upsert_course(con, record)
    return con.execute(
        """INSERT OR IGNORE INTO course_offerings
        (course_id, department_id, curriculum_id, source_document_id, source_page, academic_year,
         applicable_entry_year, semester, grade_year, credits, requirement, category,
         instructor, notes, raw_text, extraction_confidence)
        VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)""",
        (course_id, department_id, curriculum_id, source_id, record.get("page"), academic_year,
         applicable_year, semester or record.get("semester"), record.get("grade_year"),
         record.get("credits"), record.get("requirement"), record.get("category"), record.get("instructor"),
         record.get("notes"), record.get("raw"), record.get("confidence", "high")),
    ).rowcount


def insert_visual_curricula(con: sqlite3.Connection, data: dict, source_id: int,
                            department: dict, source_year: Optional[int],
                            related_source_ids: dict[str, int]) -> None:
    department_id = department["id"]
    for curriculum in data["curricula"]:
        year = curriculum.get("applicable_entry_year", source_year)
        if not year or (source_year and year != source_year):
            raise ValueError(f"入學年度與目視轉錄來源不一致：{data['source']}")
        curriculum_id = con.execute(
            """INSERT INTO curricula
            (department_id, program_name, applicable_entry_year, source_document_id,
             graduation_credits, required_credits, elective_credits, general_education_credits, notes)
            VALUES (?,?,?,?,?,?,?,?,?)""",
            (department_id, curriculum["program_name"], year, source_id,
             curriculum["graduation_credits"], curriculum["required_credits"],
             curriculum["elective_credits"], curriculum["general_education_credits"],
             curriculum.get("notes")),
        ).lastrowid
        for rule in curriculum["requirements"]:
            rule_source = related_source_ids[rule["source_sha256"]] if "source_sha256" in rule else source_id
            con.execute(
                """INSERT INTO program_requirements
                (department_id, curriculum_id, applicable_entry_year, requirement_type, required_credits,
                 threshold_value, description, source_document_id, source_page)
                VALUES (?,?,?,?,?,?,?,?,?)""",
                (department_id, curriculum_id, year, rule["kind"], rule.get("credits"),
                 rule.get("threshold_value"), rule["description"], rule_source, rule["page"]),
            )
        for item in curriculum["courses"]:
            if not item["name"]:
                continue
            record = {
                **item,
                "code": item.get("code"),
                "provider": item.get("provider") or department["name"],
                "provider_type": "department",
                "confidence": "visual_review",
                "raw": item.get("raw") or item["name"],
            }
            if not insert_offering(con, record, source_id, department_id, curriculum_id, year, None, None):
                raise ValueError(f"目視轉錄有重複課程列：{data.get('source', data.get('sha256'))}，{record['raw']}")

    for issue in data.get("issues", []):
        con.execute(
            "INSERT INTO extraction_issues(source_document_id,severity,issue) VALUES(?,?,?)",
            (source_id, "warning", issue),
        )


def parse_program_requirements(con: sqlite3.Connection, department_id: int, source_id: int, text: str, year: Optional[int]) -> None:
    compact = re.sub(r"\s+", "", text)
    department = con.execute("SELECT name FROM departments WHERE id=?", (department_id,)).fetchone()[0]
    checks = [
        ("graduation_credits", r"(?:畢業學分[：:]?|修滿)(\d+(?:\.\d+)?)學分", "畢業總學分"),
        ("required_credits", r"(?:[①【]|(?<!\d)1[.、．]|[（(]1[）)])(?:系定?|專業)?必修(?:學分)?[：:]?(\d+(?:\.\d+)?)學分", "系必修學分"),
        ("elective_credits", r"(?:[②、]|(?<!\d)2[.、．]|[（(]2[）)])(?:系定?)?選修(?:學分)?[：:]?(\d+(?:\.\d+)?)學分", "系選修學分"),
        ("general_education_credits", r"(?:通識(?:課程|學分)?|英文領域、核心、多元課程)(?:共)?(\d+(?:\.\d+)?)學分", "通識學分"),
    ]
    values = {}
    for key, pattern, description in checks:
        match = re.search(pattern, compact)
        if match:
            values[key] = (float(match.group(1)), description)
    # The two older ME sheets list the 1-credit AI course separately from the
    # remaining 28 general-education credits.
    if (department == "機械工程學系" and year in (112, 113)
            and "AI領域課程1學分" in compact and "英文領域、核心、多元課程28學分" in compact):
        values["general_education_credits"] = (29, "通識學分（AI 領域 1 學分及其餘通識 28 學分）")
    for key, (credits, description) in values.items():
        con.execute(
            "INSERT INTO program_requirements(department_id, applicable_entry_year, requirement_type, required_credits, description, source_document_id) VALUES(?,?,?,?,?,?)",
            (department_id, year, key, credits, description, source_id),
        )
    threshold_patterns = [
        ("english", r"英文(?:畢業)?門檻[^。]{0,180}"),
        ("other", r"畢業門檻[^。]{0,180}"),
    ]
    for kind, pattern in threshold_patterns:
        match = re.search(pattern, compact)
        if match:
            con.execute(
                "INSERT INTO program_requirements(department_id, applicable_entry_year, requirement_type, threshold_value, description, source_document_id) VALUES(?,?,?,?,?,?)",
                (department_id, year, kind, match.group(0), match.group(0), source_id),
            )


def create_views(con: sqlite3.Connection) -> None:
    con.execute("DROP VIEW IF EXISTS all_courses")
    con.execute("""CREATE VIEW all_courses AS
      SELECT c.id AS course_id, c.course_code, c.name AS course_name,
             CASE WHEN o.extraction_confidence='visual_review' THEN o.credits
                  ELSE COALESCE(o.credits, c.credits) END AS credits,
             c.credits AS course_definition_credits,
             c.provider_unit_type, c.provider_name, o.academic_year,
             o.applicable_entry_year, o.semester, o.grade_year, o.requirement,
             o.category, d.name AS department_name, o.notes, o.source_document_id,
             CASE WHEN o.extraction_confidence='visual_review' THEN o.credits
                  ELSE COALESCE(o.credits, c.credits) END AS offering_credits,
             cr.graduation_credits, cr.required_credits, cr.elective_credits,
             cr.general_education_credits,
             (SELECT group_concat(pr.requirement_type || '=' ||
                COALESCE(pr.threshold_value, pr.description), '；')
                FROM program_requirements pr
                WHERE pr.department_id=o.department_id
                  AND (pr.curriculum_id IS NULL OR pr.curriculum_id=o.curriculum_id)
                  AND (pr.applicable_entry_year=o.applicable_entry_year
                       OR pr.applicable_entry_year IS NULL)) AS graduation_thresholds,
             o.source_page, cr.program_name, o.extraction_confidence, s.path AS source_path
      FROM courses c JOIN course_offerings o ON o.course_id=c.id
      LEFT JOIN departments d ON d.id=o.department_id
      LEFT JOIN curricula cr ON cr.id=o.curriculum_id
      JOIN source_documents s ON s.id=o.source_document_id""")
    for row in con.execute("SELECT id, slug FROM departments"):
        view = f"department_courses_{row[1]}"
        con.execute(f'DROP VIEW IF EXISTS "{view}"')
        con.execute(f'''CREATE VIEW "{view}" AS
          SELECT ac.* FROM all_courses ac WHERE ac.department_name =
          (SELECT name FROM departments WHERE id={int(row[0])})''')


def build(root: Path, output: Path) -> dict:
    with TemporaryDirectory(prefix=".cgu-build-", dir=output.parent) as temporary_dir:
        staging = Path(temporary_dir) / output.name
        with closing(sqlite3.connect(staging)) as con:
            stats = populate_database(con, root)
            if con.execute("PRAGMA integrity_check").fetchone() != ("ok",):
                raise ValueError("SQLite 完整性檢查失敗")
            if con.execute("PRAGMA foreign_key_check").fetchone():
                raise ValueError("SQLite 外鍵檢查失敗")
        staging.replace(output)
    return stats


def populate_database(con: sqlite3.Connection, root: Path) -> dict:
    con.executescript(SCHEMA)
    manual_data_by_sha = {}
    for manual_path in sorted((DATABASE_DIR / "manual_curricula").glob("*.json")):
        manual = json.loads(manual_path.read_text(encoding="utf-8"))
        sha = manual["sha256"]
        if sha in manual_data_by_sha:
            raise ValueError(f"目視轉錄的來源 SHA-256 重複：{manual_path}")
        manual_data_by_sha[sha] = manual
    departments = discover_departments(root)
    dept_by_dir = {}
    for item in departments:
        con.execute("INSERT INTO departments(college,name,slug,source_dir) VALUES(?,?,?,?)", (item["college"], item["name"], slug(item["name"]), item["source_dir"]))
        item["id"] = con.execute("SELECT last_insert_rowid()").fetchone()[0]
        dept_by_dir[item["source_dir"]] = item
    con.commit()

    files = sorted(p for p in root.rglob("*") if p.is_file() and not p.name.startswith("."))
    source_ids_by_sha = {}
    texts = {}
    for path in files:
        rel = str(path.relative_to(root))
        kind = infer_kind(path)
        data = path.read_bytes()
        sha = hashlib.sha256(data).hexdigest()
        if sha in manual_data_by_sha:
            text, status, error = "", "visual_review", None
        else:
            text, status, error = extract_source(path)
        parent = dept_by_dir.get(str(path.parent))
        ay = year_from(rel) if kind in {"general_course_schedule", "honors_manual"} else None
        applicable = year_from(path.name) if kind == "department_curriculum" else None
        sem = semester_from(path.name) if kind == "general_course_schedule" else None
        con.execute("""INSERT INTO source_documents
          (path,file_name,document_kind,department_id,applicable_entry_year,academic_year,semester,sha256,byte_size,extracted_text,extraction_status,extraction_error)
          VALUES(?,?,?,?,?,?,?,?,?,?,?,?)""", (rel, path.name, kind, parent["id"] if parent else None, applicable, ay, sem, sha, len(data), text, status, error))
        sid = con.execute("SELECT last_insert_rowid()").fetchone()[0]
        source_ids_by_sha.setdefault(sha, sid)
        texts[rel] = (text, parent, applicable, ay, sem, sid, kind, sha)
        if status in {"no_text", "low_text", "error"} and path.suffix.lower() == ".pdf":
            issue = "PDF 無可用文字層，需 OCR 或人工補錄" if status == "no_text" else "PDF 文字量偏少，需人工檢查" if status == "low_text" else error or "PDF 讀取失敗"
            con.execute("INSERT INTO extraction_issues(source_document_id,severity,issue) VALUES(?,?,?)", (sid, "warning", issue))
    con.commit()

    stats = {"sources": len(files), "courses": 0, "offerings": 0, "issues": 0}
    alternate_editions = {
        variant
        for sha, manual in manual_data_by_sha.items() if sha in source_ids_by_sha
        for variant in manual.get("alternate_edition_sha256", [])
    }
    for rel, (text, dept, applicable, ay, sem, sid, kind, sha) in texts.items():
        if sha in manual_data_by_sha:
            if sid == source_ids_by_sha[sha]:
                if not dept or kind != "department_curriculum":
                    raise ValueError(f"目視轉錄來源未對應系所課程表：{rel}")
                insert_visual_curricula(con, manual_data_by_sha[sha], sid, dept, applicable, source_ids_by_sha)
            continue
        if sha in alternate_editions:
            continue
        path = root / rel
        records = []
        curriculum_id = None
        if kind == "department_curriculum" and dept:
            # Create a curriculum row even when the PDF is scanned or only
            # contains a short program description and therefore yields no
            # course rows.  Its source and extraction issue remain queryable.
            con.execute(
                "INSERT OR IGNORE INTO curricula(department_id,applicable_entry_year,source_document_id,notes) VALUES(?,?,?,?)",
                (dept["id"], applicable, sid, "由系所課程規劃文件建立"),
            )
            curriculum_id = con.execute(
                "SELECT id FROM curricula WHERE department_id=? AND applicable_entry_year IS ? AND source_document_id=?",
                (dept["id"], applicable, sid),
            ).fetchone()[0]
            if text:
                parse_program_requirements(con, dept["id"], sid, text, applicable)
        elif kind == "pdf" and dept and text and re.search(r"英文畢業門檻|畢業門檻", path.name):
            parse_program_requirements(con, dept["id"], sid, text, applicable)
        parsed_general_rules = []
        if path.suffix.lower() == ".csv":
            records = list(csv_course_records(path, dept))
        elif kind == "department_curriculum" and path.suffix.lower() == ".pdf" and text and parse_department:
            # Prefer geometry-aware extraction for the bordered curriculum
            # grids.  Fall back to the text-line parser for PDFs whose table
            # has no usable ruling lines.
            records = list(parse_department(path))
            if records:
                # A geometry row already carries the department provider. Keep
                # the entry-year and provenance from the surrounding source.
                for record in records:
                    record["academic_year"] = applicable
            else:
                records = list(pdf_course_records(text, kind, path, dept))
        elif kind == "general_course_schedule" and text and parse_general:
            parsed_courses, parsed_general_rules = parse_general(path)
            records = []
            for item in parsed_courses:
                records.append({
                    "code": item.get("code"),
                    "name": item["name"],
                    "credits": item.get("credits"),
                    "requirement": item.get("requirement") or "unknown",
                    "category": item.get("category") or "general",
                    "grade_year": item.get("grade_year"),
                    "semester": item.get("semester") or sem,
                    "notes": item.get("notes"),
                    "provider_type": "general_center",
                    "provider": "通識中心",
                    "confidence": "high",
                    "raw": item.get("raw") or item["name"],
                    "academic_year": ay,
                })
        elif kind in {"department_curriculum", "general_course_schedule"} and text:
            records = list(pdf_course_records(text, kind, path, dept))
        elif kind == "honors_manual" and ay and parse_honors:
            # The honour handbooks use a multi-column table layout.  The
            # explicit parser keeps only the course table rows and its annual
            # threshold rules, instead of treating narrative paragraphs as
            # courses.
            for item in parse_honors(path)[0]:
                records.append({
                    "code": None,
                    "name": item["name"],
                    "credits": item["credits"],
                    "requirement": item.get("requirement") or "unknown",
                    "category": item["category"],
                    "grade_year": item.get("grade_year"),
                    "semester": item.get("semester"),
                    "notes": item.get("notes"),
                    "provider_type": "honors",
                    "provider": item.get("provider") or "榮譽學程",
                    "confidence": "high",
                    "raw": item.get("raw") or item["name"],
                    "academic_year": ay,
                })
        for record in records:
            # Generic PDF heuristics are used only for formal course documents.
            insert_offering(con, record, sid, dept["id"] if dept else None, curriculum_id, applicable, ay, sem)
        if kind == "general_course_schedule" and ay:
            if parsed_general_rules:
                for rule in parsed_general_rules:
                    con.execute(
                        "INSERT INTO general_requirements(academic_year,requirement_type,required_credits,threshold_value,description,source_document_id) VALUES(?,?,?,?,?,?)",
                        (ay, rule.get("kind", "rule"), rule.get("credits"), rule.get("threshold_value"), rule.get("description", ""), sid),
                    )
            else:
                parse_general_requirements(text, ay, sid, con)
        if kind == "honors_manual" and ay:
            con.execute("INSERT OR IGNORE INTO honors_programs(academic_year,program_name,source_document_id,notes) VALUES(?,?,?,?)", (ay, "跨域人才培育計畫榮譽學程", sid, "課程屬外加學分，不列入每學期25學分上限"))
            hid = con.execute("SELECT id FROM honors_programs WHERE academic_year=?", (ay,)).fetchone()[0]
            con.execute("DELETE FROM honors_requirements WHERE honors_program_id=?", (hid,))
            thresholds = parse_honors(path)[1] if parse_honors else []
            for item in thresholds:
                con.execute(
                    "INSERT INTO honors_requirements(honors_program_id,requirement_type,required_credits,threshold_value,description) VALUES(?,?,?,?,?)",
                    (hid, item["kind"], item.get("credits"), item.get("threshold_value"), item["description"]),
                )
        con.commit()

    # Reconcile curricula with the parsed program requirement totals.
    for (cid,) in con.execute("""SELECT c.id FROM curricula c JOIN source_documents s
        ON s.id=c.source_document_id WHERE s.extraction_status <> 'visual_review'""").fetchall():
        values = {r[0]: r[1] for r in con.execute("SELECT requirement_type, required_credits FROM program_requirements WHERE source_document_id=(SELECT source_document_id FROM curricula WHERE id=?)", (cid,))}
        con.execute("UPDATE curricula SET graduation_credits=?,required_credits=?,elective_credits=?,general_education_credits=? WHERE id=?", (values.get("graduation_credits"), values.get("required_credits"), values.get("elective_credits"), values.get("general_education_credits"), cid))
    create_views(con)
    stats["courses"] = con.execute("SELECT COUNT(*) FROM courses").fetchone()[0]
    stats["offerings"] = con.execute("SELECT COUNT(*) FROM course_offerings").fetchone()[0]
    stats["issues"] = con.execute("SELECT COUNT(*) FROM extraction_issues").fetchone()[0]
    con.commit()
    con.execute("VACUUM")
    return stats


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-dir", type=Path, default=Path("CGU_112起課程資料"))
    parser.add_argument("--output", type=Path, default=Path("cgu_courses.db"))
    args = parser.parse_args()
    if not args.source_dir.exists():
        parser.error(f"找不到資料目錄：{args.source_dir}")
    stats = build(args.source_dir, args.output)
    print(json.dumps(stats, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
