"""Parse Chang Gung University general-education course schedules.

The general-education schedules are table PDFs published once per semester.  This
module uses pdfplumber to preserve table geometry, including merged cells
and rows that continue on the next page.
"""
from __future__ import annotations

import re
from pathlib import Path
from typing import Any, Iterable, Optional

YEAR_RE = re.compile(r"(?<!\d)(11[2-9]|12\d)(?!\d)")
SEM_RE = re.compile(r"(?<!\d)(11[2-9]|12\d)\s*[-_]?\s*([12])")
CREDIT_RE = re.compile(r"(?<!\d)(\d+(?:\.\d+)?)\s*學分")
INDEX_RE = re.compile(r"^\s*(\d{1,3})\s*[.)、．]?\s*(.*)$", re.S)

_CATEGORY_PATTERNS: tuple[tuple[str, str], ...] = (
    ("跨域學習與實踐", "cross_domain"),
    ("人文藝術", "humanities_arts"),
    ("社會科學", "social_sciences"),
    ("自然科學", "natural_sciences"),
    ("運算思維", "computing"),
    ("藝術與人文思維", "core_arts_humanities"),
    ("公民與社會探究", "core_civic_social"),
)
_COMPUTING_REQUIREMENTS = {"人工智慧概論": 1.0, "程式語言及其醫學應用": 2.0, "健康應用之程式語言": 2.0}


def _clean(value: Any) -> str:
    return re.sub(r"\s+", " ", str(value or "")).strip()


def _year_semester(path: Path) -> tuple[int, Optional[str]]:
    match = YEAR_RE.search(path.name)
    if not match:
        match = YEAR_RE.search(str(path))
    if not match:
        raise ValueError(f"無法從通識課表路徑判斷學年度：{path}")
    year = int(match.group(1))
    sm = SEM_RE.search(path.name)
    return year, sm.group(2) if sm else None


def _applicable_from(text: str, year: int) -> int:
    match = re.search(r"適用\s*(11[2-9]|12\d)\s*學年度", text)
    return int(match.group(1)) if match else year


def _category(text: str) -> Optional[str]:
    compact = _clean(text).replace(" ", "")
    for marker, value in _CATEGORY_PATTERNS:
        if re.fullmatch(fr"{marker}(?:領域)?(?:[(（][^()（）]*[)）])*", compact):
            return value
    return None


def _category_label(value: str) -> str:
    return {
        "core_arts_humanities": "core_arts_humanities",
        "core_civic_social": "core_civic_social",
        "humanities_arts": "multi_humanities_arts",
        "social_sciences": "multi_social_sciences",
        "natural_sciences": "multi_natural_sciences",
        "computing": "multi_computing",
        "cross_domain": "cross_domain",
    }.get(value, value)


def _row_text(row: Iterable[Any]) -> str:
    return " | ".join(_clean(value) for value in row if _clean(value))


def _first_numbered_cell(cells: list[str]) -> tuple[Optional[int], Optional[int], str]:
    """Return (index, cell-position, inline-name) for a numbered row."""
    for position, cell in enumerate(cells):
        if not cell or _category(cell):
            continue
        match = INDEX_RE.match(cell)
        if not match:
            return None, None, ""
        # Headers such as "1 學分" are not course numbers.
        remainder = _clean(match.group(2))
        if remainder.startswith(("-", "－")):
            return None, None, ""
        return int(match.group(1)), position, remainder
    return None, None, ""


def _is_header(text: str) -> bool:
    compact = text.replace(" ", "")
    return any(marker in compact for marker in ("課程名稱", "課程負責教師", "課程分類", "領域/課程名稱"))


def _course_row(
    cells: list[str],
    category: str,
    default_credits: Optional[float],
    page: int,
    raw: str,
    academic_year: int,
    semester: Optional[str],
) -> Optional[dict[str, Any]]:
    number, number_pos, inline_name = _first_numbered_cell(cells)
    if number is None or number_pos is None:
        return None

    name = inline_name
    name_pos = number_pos
    if not name:
        # Merged cells place the name in the next non-empty visual column.
        for pos in range(number_pos + 1, len(cells)):
            if cells[pos] and not re.fullmatch(r"[/\\-]+", cells[pos]):
                name = cells[pos]
                name_pos = pos
                break
    if not name:
        return None
    name = _clean(name).strip(" |/")
    if len(name) < 2 or len(name) > 180 or _category(name) or _is_header(name):
        return None
    if re.fullmatch(r"[\d\s./-]+", name):
        return None

    remaining = [cells[pos] for pos in range(name_pos + 1, len(cells)) if cells[pos]]
    # Some PDFs put a trailing note before the instructor due to merged cells.
    # Keep the first plausible person/role as instructor and preserve everything.
    instructor: Optional[str] = None
    notes: list[str] = []
    for value in remaining:
        if value in {"/", "-", "—"}:
            continue
        if instructor is None and not CREDIT_RE.search(value) and not any(
            marker in value for marker in ("人數上限", "不得選修", "兼任教師", "英語授課", "學分", "限大")
        ):
            instructor = value
        else:
            notes.append(value)
    note_text = " | ".join(notes).strip(" |") or None
    explicit_credit = None
    for value in remaining:
        match = CREDIT_RE.search(value)
        if match:
            explicit_credit = float(match.group(1))
            break
    credits = explicit_credit if explicit_credit is not None else default_credits
    # The 112-1 schedule labels some rows as micro-credit courses without
    # stating their individual credit values.
    if explicit_credit is None and "微學分" in (note_text or ""):
        credits = None

    requirement = "required_choice" if category.startswith("core_") else "elective"
    grade_year = None
    if category == "computing" and name in _COMPUTING_REQUIREMENTS:
        requirement = "required"
        grade_year = "大一"
        credits = _COMPUTING_REQUIREMENTS[name]
    elif "必修" in (note_text or ""):
        requirement = "required"

    return {
        "name": name,
        "credits": credits,
        "requirement": requirement,
        "category": _category_label(category),
        "grade_year": grade_year,
        "semester": semester,
        "instructor": instructor,
        "notes": note_text,
        "page": page,
        "raw": raw,
        "academic_year": academic_year,
    }


def _credits_for_section(page_text: str, section: str) -> Optional[float]:
    match = re.search(fr"{section}[^。\n]{{0,40}}?每\s*[一ㄧ1]\s*課程[^。\n]{{0,20}}?(\d+(?:\.\d+)?)\s*學分", page_text)
    return float(match.group(1)) if match else None


def _rule(kind: str, credits: Optional[float], description: str, threshold: Optional[str], page: int, start: int) -> dict[str, Any]:
    return {
        "kind": kind,
        "credits": credits,
        "description": description,
        "threshold_value": threshold,
        "applicable_from": start,
        "applicable_to": None,
        "page": page,
    }


def _architecture_rules(page_text: str, tables: list[list[list[str]]], year: int, page: int) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    start = _applicable_from(page_text, year)
    rules: list[dict[str, Any]] = []
    courses: list[dict[str, Any]] = []
    # The first table is the formal architecture and gives authoritative block
    # credits.  Parsing the table avoids accidental numbers in prose notes.
    seen_blocks: set[str] = set()
    for table in tables:
        for raw_row in table:
            cells = [_clean(value) for value in raw_row]
            joined = " ".join(cell for cell in cells if cell)
            if not joined:
                continue
            block: Optional[tuple[str, str]] = None
            compact = joined.replace(" ", "")
            if "全人" in compact:
                block = ("whole_person", "全人領域")
            elif "英文" in compact and not "英文畢業" in compact:
                block = ("english", "英文領域")
            elif "核心" in compact:
                block = ("core", "核心課程")
            elif "多元" in compact:
                block = ("multi", "多元選修課程")
            # Core-domain cells can be continuation rows with no block label.
            # Capture their explicit six-credit totals before skipping them.
            for value in cells:
                submatch = re.search(r"(藝術與人文思維|公民與社會探究)\s*[（(]\s*(\d+(?:\.\d+)?)\s*學分", value)
                if submatch:
                    subkind = "core_arts_credits" if "藝術" in submatch.group(1) else "core_civic_credits"
                    subcredits = float(submatch.group(2))
                    rules.append(_rule(subkind, subcredits, f"通識核心領域：{submatch.group(1)}", str(subcredits), page, start))
            if not block or block[0] in seen_blocks:
                continue
            # ``學分數`` is a dedicated second column in the table.  Prefer
            # that standalone value over nested domain labels such as
            # 「藝術與人文思維（6學分）」.
            credits = None
            for value in cells:
                if re.fullmatch(r"\d+(?:\.\d+)?", value):
                    credits = float(value)
                    break
            if credits is None:
                credit_match = CREDIT_RE.search(joined)
                credits = float(credit_match.group(1)) if credit_match else None
            rules.append(_rule(block[0], credits, f"通識課程架構：{block[1]}", str(credits) if credits is not None else None, page, start))
            seen_blocks.add(block[0])

    # Architecture rows list English/all-person courses without individual
    # credits.  Keep them as courses with a null credit and explicit context,
    # rather than copying the aggregate block total onto every course.
    for table in tables:
        for raw_row in table:
            cells = [_clean(value) for value in raw_row]
            joined = " ".join(cell for cell in cells if cell)
            compact = joined.replace(" ", "")
            if "深耕學園-公共參與及自我提升" in compact:
                courses.append({
                    "name": "深耕學園-公共參與及自我提升", "credits": 1.0,
                    "requirement": "required", "category": "whole_person",
                    "grade_year": None, "semester": None, "instructor": None,
                    "notes": "通識課程架構列示全人領域課程", "page": page,
                    "raw": _row_text(cells), "academic_year": year,
                })
            if "基礎英文" in compact or "英文閱讀與寫作" in compact:
                # Split the two base-English alternatives and the reading course
                # into independent rows, but leave credits unknown because the
                # source only states the six-credit block total.
                for name in ("基礎英文（A）", "基礎英文（B）", "英文閱讀與寫作"):
                    if name.replace("（", "").replace("）", "")[:4] in compact or (name == "英文閱讀與寫作" and "英文閱讀與寫作" in compact):
                        courses.append({
                            "name": name, "credits": None, "requirement": "required",
                            "category": "english", "grade_year": cells[-1] or None,
                            "semester": None, "instructor": None,
                            "notes": "英文領域合計6學分，課程架構未列單科學分",
                            "page": page, "raw": _row_text(cells), "academic_year": year,
                        })
    return courses, rules


def _note_rules(page_text: str, year: int, page: int, applicable_from: Optional[int] = None) -> list[dict[str, Any]]:
    start = applicable_from if applicable_from is not None else _applicable_from(page_text, year)
    normalized = re.sub(r"\s+", " ", page_text).strip()
    rules: list[dict[str, Any]] = []
    patterns: tuple[tuple[str, str, Optional[float], Optional[str]], ...] = (
        (r"核心課程每學期[^。，]{0,45}?\d\s*門", "core_semester_limit", None, None),
        (r"多元課程每學期[^。，]{0,45}?\d\s*學分", "multi_semester_limit", 8, None),
        (r"核心課程至少必修[^。]{0,40}", "core_minimum", None, None),
        (r"核心課程「藝術與人文思維」領域[^。]{0,50}", "core_chinese_requirement", None, None),
        (r"多元課程至少必修[一二三四五\d]+領域", "multi_minimum", None, None),
        (r"「跨域學習與實踐」領域\s*[：:]\s*大一可選修", "cross_domain_first_year", None, "大一可選修"),
        (r"「人工智慧概論」[^。]{0,40}。\s*\([^)]*抵免\)", "computing_required_ai", 1, None),
        (r"「程式語言及其醫學應用」[^。]{0,100}", "computing_required_medical", 2, None),
        (r"「健康應用之程式語言」[^。]{0,100}", "computing_required_health", 2, None),
        (r"榮譽學程「批判性思考」[^。]{0,100}", "honors_core_substitution", 3, "可抵修核心3學分"),
        (r"榮譽學程「青年領袖論壇」[^。]{0,100}", "honors_multi_substitution", 2, "可抵修多元2學分"),
        (r"榮譽學程「英文專修學習」[^。]{0,100}", "honors_english_substitution", 6, "可抵修英文6學分"),
    )
    for pattern, kind, credits, threshold in patterns:
        for match in re.finditer(pattern, normalized):
            desc = _clean(match.group(0))
            threshold_value = threshold or desc
            rules.append(_rule(kind, credits, desc, threshold_value, page, start))
    # Deduplicate repeated matches produced by line wrapping.
    unique: dict[tuple[str, str], dict[str, Any]] = {}
    for item in rules:
        unique[(item["kind"], item["description"])] = item
    return list(unique.values())


def _parse_with_tables(path: Path) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    try:
        import pdfplumber
    except ImportError as exc:
        raise RuntimeError("解析通識課表需要 pdfplumber。請執行 python3 -m pip install pdfplumber") from exc

    year, semester = _year_semester(path)
    courses: list[dict[str, Any]] = []
    rules: list[dict[str, Any]] = []
    with pdfplumber.open(str(path)) as pdf:
        page_texts = [page.extract_text() or "" for page in pdf.pages]
        all_text = "\n".join(page_texts)
        core_credits = _credits_for_section(all_text, "核心課程") or 3.0
        multi_credits = _credits_for_section(all_text, "多元選修課程") or 2.0
        architecture_tables = [page.extract_tables() for page in pdf.pages[:1]]
        first_text = page_texts[0] if page_texts else ""
        applicable_start = _applicable_from(first_text, year)
        first_courses, first_rules = _architecture_rules(first_text, architecture_tables[0] if architecture_tables else [], year, 1)
        courses.extend(first_courses)
        rules.extend(first_rules)
        rules.extend(_note_rules(first_text, year, 1, applicable_start))

        current_category: Optional[str] = None
        previous: Optional[dict[str, Any]] = None
        for page_no, page in enumerate(pdf.pages[1:], 2):
            tables = page.extract_tables() or []
            # A heading applies to the table rows following it.  It is also
            # available in the text layer where table cells are vertically split.
            # Do not infer a page-wide section from the text layer.  A page
            # can begin with continuation rows from the previous section and
            # end with the next section heading.  Row-level headings below keep
            # the geometry-safe category transitions.
            for table in tables:
                for raw_row in table:
                    cells = [_clean(value) for value in raw_row]
                    nonempty = [cell for cell in cells if cell]
                    if not nonempty:
                        continue
                    discovered = _category(nonempty[0])
                    if discovered:
                        current_category = discovered
                        previous = None
                    if not current_category or _is_header(" ".join(nonempty)):
                        continue
                    if discovered and len(nonempty) == 1:
                        continue
                    default_credits = core_credits if current_category.startswith("core_") else multi_credits
                    record = _course_row(cells, current_category, default_credits, page_no, _row_text(cells), year, semester)
                    if record:
                        courses.append(record)
                        previous = record
                        continue
                    # Course names can be split into a second visual row.  Join
                    # only a short, single-cell continuation to avoid treating
                    # narrative notes as courses.
                    if previous and nonempty and len(nonempty) <= 3 and all(len(x) <= 100 for x in nonempty) and not _category(nonempty[0]) and not _is_header(nonempty[0]) and not CREDIT_RE.search(nonempty[0]):
                        previous["raw"] = _clean(previous["raw"] + " | " + " | ".join(nonempty))
                        continuation = nonempty[0]
                        # A row containing a split course name may also carry
                        # its note in a later cell.  Attach the first cell to
                        # the name, and retain the remaining cells as notes.
                        if any(marker in continuation for marker in ("不得選修", "人數上限", "學位學程", "授課", "教師", "學分", "上課", "限大")):
                            previous["notes"] = _clean(" | ".join(filter(None, [previous.get("notes"), " | ".join(nonempty)])))
                        else:
                            previous["name"] = _clean(previous["name"] + " " + continuation)
                            if len(nonempty) > 1:
                                previous["notes"] = _clean(" | ".join(filter(None, [previous.get("notes"), " | ".join(nonempty[1:])])))
    return courses, rules


def _dedupe_courses(courses: list[dict[str, Any]]) -> list[dict[str, Any]]:
    # Keep same-name courses taught in multiple sections when their notes or
    # instructor differ.  Exact duplicates come from repeated table fragments.
    seen: set[tuple[Any, ...]] = set()
    result: list[dict[str, Any]] = []
    for course in courses:
        key = (course.get("name"), course.get("category"), course.get("page"), course.get("raw"))
        if key in seen:
            continue
        seen.add(key)
        result.append(course)
    return result


def _dedupe_rules(rules: list[dict[str, Any]]) -> list[dict[str, Any]]:
    seen: set[tuple[Any, ...]] = set()
    result: list[dict[str, Any]] = []
    for rule in rules:
        key = (rule.get("kind"), rule.get("description"), rule.get("page"))
        if key in seen:
            continue
        seen.add(key)
        result.append(rule)
    return result


def parse_general(path: str | Path) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    """Parse one semester's general-education schedule.

    Each course dictionary contains ``name``, ``credits``, ``requirement``,
    ``category``, ``grade_year``, ``semester``, ``instructor``, ``notes``,
    ``page`` and ``raw``.  Rules contain ``kind``, ``credits``, ``description``,
    ``threshold_value``, ``applicable_from``, ``applicable_to`` and ``page``.
    """
    path = Path(path)
    courses, rules = _parse_with_tables(path)
    return _dedupe_courses(courses), _dedupe_rules(rules)


__all__ = ["parse_general"]
