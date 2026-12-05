"""Read course rows from bordered department curriculum PDFs."""

from __future__ import annotations

import re
import unicodedata
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable

try:
    import pdfplumber
except ImportError:  # The importer can still inventory the source.
    pdfplumber = None


_NAME_HEADER = re.compile(r"(?:科目|課程)名稱|(?:course|subject)(?:title|name)", re.I)
_SUMMARY = re.compile(r"畢業學分|畢業門檻|^(?:必修學分|選修學分|通識學分|系定學分|小計|合計|總計|備註|註[:：])")
_SUMMARY_NAME = re.compile(r"^(?:\(?以下|\(?合計|\(?小計|備註|註[:：]|其他規定|[一二三四五六七八九十]+、)")
_CREDIT = re.compile(r"(?P<mark>[◎＊★●*#]?)\s*(?P<number>\d+(?:\.\d+)?)(?P<extra>\s*(?:\(\d+(?:\.\d+)?\)|\[\d+(?:\.\d+)?\]))?")
_NUMBERED_NAME = re.compile(r"^(?P<stem>.+?)\s*(?P<parts>\([1-9]\)(?:\s*(?:[&、及與]\s*)?\([1-9]\))+)(?P<suffix>(?:\s*\([^()]*[^()\d][^()]*\))?)(?P<mark>[＊*#]?)$")
_CJK = re.compile(r"[\u3400-\u9fff]")
_YEAR = {name: number for number, name in enumerate("一二三四五六七八", 1)}
_TERM = {"上": "上", "下": "下", "暑": "暑", "暑期": "暑", "1": "上", "2": "下", "3": "暑", "一": "上", "二": "下", "三": "暑"}


@dataclass(frozen=True)
class YearColumns:
    name: int
    end: int
    year: int
    terms: tuple[tuple[int, str], ...]


def _clean(value: object) -> str:
    return re.sub(r"\s+", " ", str(value or "")).strip()


def _compact(value: object) -> str:
    return unicodedata.normalize("NFKC", _clean(value)).replace(" ", "")


def _credit(value: object) -> float | None:
    match = _CREDIT.fullmatch(unicodedata.normalize("NFKC", _clean(value)))
    return float(match["number"]) if match else None


def _column_layout(header: list, term_row: list) -> list[YearColumns]:
    names = [i for i, value in enumerate(header) if _NAME_HEADER.search(_compact(value))]
    if len(names) == 1 and len(_NAME_HEADER.findall(_compact(header[names[0]]))) > 1:
        # Some sheets collapse the complete year header into a single cell.
        # The cell immediately to the left of each 上 column is the course name.
        names = [i - 1 for i, value in enumerate(term_row) if i > 0 and _compact(value) == "上"]
    if not names:
        return []
    layout = []
    for offset, name in enumerate(names):
        end = names[offset + 1] if offset + 1 < len(names) else len(header)
        year = next(
            (_YEAR[label[0]] for cell in header[name + 1:end]
             if (label := _compact(cell)) and label[0] in _YEAR and set(label) == {label[0]}),
            offset + 1,
        )
        terms = tuple(
            (i, _TERM[label]) for i in range(name + 1, min(end, len(term_row)))
            if (label := _compact(term_row[i])) in _TERM
        )
        layout.append(YearColumns(name, end, year, terms))
    return layout if any(group.terms for group in layout) else []


def _name_and_notes(value: str) -> tuple[str, str | None]:
    name = _clean(value).replace("(cid:9)", "").strip()
    # Combine a wrapped Chinese name and retain a bilingual title with the row.
    name = re.sub(r"(?<=[\u3400-\u9fff])\s+(?=[\u3400-\u9fff])", "", name)
    bilingual = re.fullmatch(r"(.*[\u3400-\u9fff][^A-Za-z]*?)\s+([A-Z][A-Za-z].*)", name)
    notes = None
    if bilingual:
        name, notes = bilingual[1], bilingual[2]
    marker = re.search(r"(?:^[＊*#]+|[＊*#]+$|\s*\[註\d+\]$)", name)
    if marker:
        notes = "；".join(filter(None, (notes, f"科目標記：{marker[0].strip()}")))
        name = (name[:marker.start()] + name[marker.end():]).strip()
    return name, notes


def _usable_name(name: str) -> bool:
    compact = _compact(name)
    return bool(
        name and len(name) <= 160 and not (len(name) > 70 and name.count(" ") > 4) and "(cid:" not in name
        and not _SUMMARY.search(compact) and not _SUMMARY_NAME.search(compact) and not _NAME_HEADER.search(compact)
        and (_CJK.search(name) or re.search(r"[A-Za-z]{2,}", name))
        and not re.fullmatch(r"(?:系定|系訂|系|專業)?(?:必修|選修|必選修)(?:科目)?", compact)
    )


def _course_variants(name: str, credits: list[tuple[str, float | None, str]]) -> list[tuple[str, float | None, str | None, str | None]]:
    combined = _NUMBERED_NAME.fullmatch(unicodedata.normalize("NFKC", name))
    if combined and len(credits) > 1 and all(credit is not None for _, credit, _ in credits):
        parts = re.findall(r"\([1-9]\)", combined["parts"])
        if len(parts) == len(credits):
            return [
                (f"{combined['stem']}{part}{combined['suffix']}", value, term or None,
                 f"原始學分：{raw}" if raw != f"{value:g}" else None)
                for part, (term, value, raw) in zip(parts, credits)
            ]
    if len(credits) == 1:
        term, value, raw = credits[0]
        return [(name, value, term or None, None if value is not None and raw == f"{value:g}" else f"原始學分：{raw}")]
    if not credits:
        return [(name, None, None, None)]
    # Without explicit part numbers, a multi-term cell may describe alternate
    # offerings or modules. Retain every value without assuming a total.
    terms = "、".join(dict.fromkeys(term for term, _, _ in credits if term)) or None
    numeric = [value for _, value, _ in credits]
    value = numeric[0] if numeric[0] is not None and len(set(numeric)) == 1 else None
    notes = "各欄學分：" + "；".join(f"{term or '欄'} {raw}" for term, _, raw in credits)
    return [(name, value, terms, notes)]


def _row_records(
    row: list, group: YearColumns, requirement: str, category: str, provider: str, page: int,
) -> Iterable[dict]:
    original = str(row[group.name] or "")
    if not original.strip():
        return
    names = [line.strip() for line in original.splitlines() if line.strip()]
    if len(names) > 2:
        # Stacked course lists need position-based alignment. An entire list
        # would be a bogus course name, so leave it to the specialised parser.
        return
    name, name_notes = _name_and_notes(original)
    if not _usable_name(name):
        return
    occupied = []
    starts = [column for column, _ in group.terms]
    for index, (column, term) in enumerate(group.terms):
        end = starts[index + 1] if index + 1 < len(starts) else group.end
        for raw_value in row[column:end]:
            raw = _clean(raw_value)
            if raw and raw not in {"-", "–", "—", "/"}:
                occupied.append((term, _credit(raw), raw))
    if not occupied:
        # Cells with no declared credits sometimes carry category labels or
        # narrative. A real course with a zero-credit marker is retained above.
        return
    raw = " | ".join(_clean(cell) for cell in row)
    for title, credits, semester, credit_notes in _course_variants(name, occupied):
        notes = "；".join(filter(None, (name_notes, credit_notes))) or None
        yield {
            "name": title, "code": None, "credits": credits,
            "requirement": requirement, "category": category,
            "grade_year": str(group.year), "semester": semester,
            "provider": provider, "provider_type": "department", "notes": notes,
            "page": page, "raw": raw, "confidence": "high" if credits is not None else "medium",
        }


def _table_rows(table: list[list], page: int, provider: str, previous_layout: list[YearColumns]) -> tuple[list[dict], list[YearColumns]]:
    layout = previous_layout if previous_layout and len(table[0]) == previous_layout[-1].end else []
    requirement, category = "unknown", "department"
    rows = []
    skip = False
    for index, row in enumerate(table):
        if skip:
            skip = False
            continue
        if index + 1 < len(table) and any(_NAME_HEADER.search(_compact(value)) for value in row):
            header = _column_layout(row, table[index + 1])
            if header:
                layout, skip = header, True
                continue
        if not layout:
            continue
        labels = " ".join(filter(None, (_compact(value) for value in row[:layout[0].name])))
        if _SUMMARY.search(_compact(labels)):
            continue
        if labels:
            label = labels.replace(" ", "")
            required = "必修" in label or ("必" in label and "修" in label and "選" not in label)
            elective = "選修" in label or ("選" in label and "修" in label and "必" not in label)
            if "必選" in label and "必選修" not in label:
                requirement = "required_choice"
            elif required != elective:
                requirement = "required" if required else "elective"
            elif "共構" in label and not required:
                requirement = "unknown"
            category = labels
        for group in layout:
            if group.name < len(row):
                rows.extend(_row_records(row, group, requirement, category, provider, page))
    return rows, layout


def parse_department(path: str | Path) -> list[dict]:
    """Return course records with PDF page, term, credits and source row."""
    if pdfplumber is None:
        return []
    path = Path(path)
    rows = []
    layout: list[YearColumns] = []
    try:
        with pdfplumber.open(path) as document:
            for page_number, page in enumerate(document.pages, start=1):
                for table in page.extract_tables():
                    if table:
                        parsed, layout = _table_rows(table, page_number, path.parent.name, layout)
                        rows.extend(parsed)
    except (OSError, ValueError):
        return rows
    unique = {}
    for row in rows:
        key = tuple(row[key] for key in ("name", "grade_year", "semester", "credits", "requirement", "category"))
        unique.setdefault(key, row)
    return list(unique.values())
