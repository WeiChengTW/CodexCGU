#!/usr/bin/env python3
"""Build the browser overlay's rules from CGU SQLite or a phpMyAdmin JSON export."""

from __future__ import annotations

import argparse
import json
import math
import re
import sqlite3
from contextlib import closing
from pathlib import Path
from tempfile import NamedTemporaryFile


DIRECTORY = Path(__file__).resolve().parent
DEFAULT_DB = DIRECTORY.parent / "cgu_courses.db"
DEFAULT_OUTPUT = DIRECTORY / "data" / "rules.json"
SCHEMA = DIRECTORY.parent / "database" / "schema.sql"
RULE_TABLES = (
    "departments", "source_documents", "curricula", "courses", "course_offerings",
    "program_requirements", "general_requirements", "honors_programs", "honors_requirements",
)

GENERAL_LABELS = {
    "whole_person": "全人領域",
    "english": "英文領域",
    "core": "核心課程",
    "core_arts_credits": "核心課程：藝術與人文思維",
    "core_civic_credits": "核心課程：公民與社會探究",
    "core_chinese_requirement": "核心課程華語要求",
    "core_minimum": "核心課程最低門檻",
    "core_semester_limit": "核心課程修課學期上限",
    "multi": "多元選修課程",
    "multi_minimum": "多元選修最低門檻",
    "multi_semester_limit": "多元選修修課學期上限",
    "cross_domain_first_year": "跨域學習與實踐大一要求",
    "computing_required_ai": "運算思維／人工智慧要求",
    "computing_required_health": "運算思維／健康要求",
    "computing_required_medical": "運算思維／醫學要求",
    "honors_core_substitution": "榮譽學程核心抵免",
    "honors_english_substitution": "榮譽學程英文抵免",
    "honors_multi_substitution": "榮譽學程多元抵免",
}

PROGRAM_FIELDS = {
    "graduation_credits": "total",
    "required_credits": "required",
    "elective_credits": "elective",
    "general_education_credits": "general",
}
SUPPORTED_ENTRY_YEARS = (112, 113, 114, 115)
CHEMICAL_CURRICULUM_SOURCES = {
    112: "工程學院/化工與材料工程學系/112大學部.pdf_097101d94c51.pdf",
    113: "工程學院/化工與材料工程學系/113大學部.pdf_4baab4da433f.pdf",
    114: "工程學院/化工與材料工程學系/114大學部.pdf_783be841a40e.pdf",
    115: "工程學院/化工與材料工程學系/115大學部.pdf_2482a8272471.pdf",
}
COMPUTER_SCIENCE_CURRICULUM_SOURCES = {
    112: "工程學院/資訊工程學系/112資工系_必選修科目表_1140414系課委會_(修正通過)_1140424.pdf",
    113: "工程學院/資訊工程學系/113資工系_必選修科目表_1140414系課委會_(修正通過)_1140424.pdf",
    114: "工程學院/資訊工程學系/114資工系_必選修科目表_1140414系課委會_(修正通過)_1140424_New.pdf",
    115: "工程學院/資訊工程學系/115資工系大學部_必選修科目表_1150416系課委會_(通過).pdf",
}
STUDY_PROGRAM_CATEGORIES = {
    "先進製程設計學程必修": (1, "先進製程設計學程"),
    "先進製程設計學程必選": (1, "先進製程設計學程"),
    "電子智慧學程": (5, "電子智慧學程"),
    "智慧通訊與IoT系統應用技術學程": (6, "智慧通訊與IoT系統應用技術學程"),
    "生技產業專業學程": (17, "生技產業專業學程"),
    "臨床試驗專業學程": (17, "臨床試驗專業學程"),
    "生醫研究專業學程": (17, "生醫研究專業學程"),
    "全英生資專業學程": (17, "全英生資專業學程"),
}
STUDY_PROGRAM_EXPLICIT_GATES = {
    (1, 112, "先進製程設計學程"): {
        "eligibility": "申請後可選修學程課程，以抵免灰格內系定必修。",
        "requiredCredits": 12,
        "choiceCredits": 5,
        "incompleteTreatment": '未完成時「工廠操作實務」可抵「程序設計」，其他課程學分列為「綠色製程」領域專業選修。',
    },
    (1, 113, "先進製程設計學程"): {
        "eligibility": "申請後可選修學程課程，以抵免灰格內系定必修。",
        "requiredCredits": 12,
        "choiceCredits": 5,
        "incompleteTreatment": '未完成時「工廠操作實務」可抵「程序設計」，其他課程學分列為「綠色製程」領域專業選修。',
    },
    (1, 114, "先進製程設計學程"): {
        "eligibility": "申請後可選修學程課程，以抵免灰格內系定必修。",
        "requiredCredits": 12,
        "choiceCredits": 5,
        "incompleteTreatment": '未完成時「工廠操作實務」可抵「程序設計」，其他課程學分列為「綠色製程」領域專業選修。',
    },
    (17, 112, "生醫系專業學程"): {"eligibility": "畢業前至少完成一個生醫系專業學程。", "choices": ["生醫研究專業學程", "生技產業專業學程", "臨床試驗專業學程", "全英生物資訊專業學程", "基礎臨床試驗學程(暑期制)"]},
    (17, 113, "生醫系專業學程"): {"eligibility": "畢業前至少完成一個生醫系專業學程。", "choices": ["生醫研究專業學程", "生技產業專業學程", "臨床試驗專業學程", "全英生物資訊專業學程", "基礎臨床試驗學程(暑期制)"]},
    (17, 114, "生醫系專業學程"): {"eligibility": "畢業前至少完成一個生醫系專業學程。", "choices": ["生醫研究專業學程", "生技產業專業學程", "臨床試驗專業學程", "全英生物資訊專業學程"]},
    (17, 115, "生醫系專業學程"): {"eligibility": "畢業前至少完成一個生醫系專業學程。", "choices": ["生醫研究專業學程", "生技產業專業學程", "臨床試驗專業學程", "全英生物資訊專業學程"]},
}

HONORS_REQUIREMENT_LABELS = {
    "credit_limit_exemption": "學分上限豁免",
    "advanced_professional": "進階專業課程",
    "scholarship_duration": "獎學金期間",
    "course_completion": "課程完成期限",
    "certificate": "證書資格",
    "gold_continuation": "金質獎續獎門檻",
    "silver_continuation": "銀質獎續獎門檻",
}
HONORS_GENERAL_TARGETS = {
    "honors_core_substitution": "core",
    "honors_multi_substitution": "multi",
    "honors_english_substitution": "english",
}
HONORS_SUBSTITUTION_NOTE = re.compile(
    r"(?:抵修|抵免|抵)\s*通識\s*(核心|多元|英文)[^。；，、]*?(\d+(?:\.\d+)?)\s*學分"
)
HONORS_SUBSTITUTION_TARGET = {"核心": "core", "多元": "multi", "英文": "english"}


def unique_value(values):
    """Return a known threshold only when its sources agree."""
    present = {value for value in values if value is not None}
    return next(iter(present)) if len(present) == 1 else None


def supplementary_curriculum_rules(year: int | None, sources: set[str]) -> list[dict]:
    """Manual checks transcribed from the matching cohort's curriculum PDF."""
    early_cohort = year in (112, 113)
    chemical_source = CHEMICAL_CURRICULUM_SOURCES.get(year)
    computer_science_source = COMPUTER_SCIENCE_CURRICULUM_SOURCES.get(year)
    if chemical_source in sources:
        source = chemical_source
        minimum = 13 if early_cohort else 18
        outside_limit = 4 if early_cohort else 3
        if early_cohort:
            distribution = "專業選修須包含「綠色製程」、「材料科技」、「生化科技」中的任二領域。"
        else:
            metallurgy = "碩士班課程「物理冶金」" if year == 115 else "「物理冶金」"
            distribution = (
                "依就讀組別確認。化學工程組至少選修「綠色製程」及「生化科技」領域課程 5 門，"
                "其中須修「單元操作與輸送現象(3)」。材料工程組至少選修「材料科技」領域課程 5 門，"
                f"其中須修{metallurgy}。"
            )
        outside = (
            f"他系選修至多認列 {outside_limit} 學分，包含學院共構選修。"
            "體育及全民國防教育軍事訓練選修課程不列入。"
        )
    elif computer_science_source in sources:
        source = computer_science_source
        minimum = 30
        outside_limit = 6 if early_cohort else 9
        distribution = (
            "須在「資訊系統設計」、「資訊應用技術」、「計算機網路技術」、「人工智慧」四領域中選二，"
            "每個選定領域至少修滿 12 學分。跨領域課程只擇一領域認列。"
        )
        outside = (
            f"他系選修及學院共構課程合計至多認列 {outside_limit} 學分。"
            "通識、體育選修及全民國防教育軍事訓練課程不列入。"
        )
        if not early_cohort:
            outside += (
                "人工智慧學系開設的大三以上課程可認列為資工系「人工智慧」領域選修，"
                "最多 12 學分，另計於上述 9 學分上限之外。"
            )
    else:
        return []

    checks = [
        ("department_elective_minimum", "系選修最低學分", minimum, f"系選修至少修滿 {minimum} 學分。"),
        ("major_field_distribution", "專業選修領域", None, distribution),
        ("other_department_elective_limit", "他系選修採認上限", outside_limit, outside),
        ("physical_education", "體育必修", 0, "大一、大二須完成體育必修，課程為 0 學分。"),
    ]
    if early_cohort:
        checks.append(("deep_cultivation", "深耕學園必修", 0, "須完成深耕學園必修，課程為 0 學分。"))
    return [
        {
            "key": key,
            "label": label,
            "credits": credits,
            "threshold": None,
            "unit": "學分" if credits is not None else None,
            "description": description,
            "source": source,
        }
        for key, label, credits, description in checks
    ]


def build_programs(con: sqlite3.Connection) -> list[dict]:
    curricula = con.execute("""
        SELECT c.*, s.path AS source
        FROM curricula AS c
        LEFT JOIN source_documents AS s ON s.id = c.source_document_id
        ORDER BY c.department_id, c.applicable_entry_year, c.program_name, c.id
    """)
    requirements = con.execute("""
        SELECT p.*, s.path AS source
        FROM program_requirements AS p
        LEFT JOIN source_documents AS s ON s.id = p.source_document_id
        ORDER BY p.department_id, p.applicable_entry_year, p.requirement_type, p.id
    """)
    programmes = {}
    source_programmes = {}
    by_curriculum = {}
    for row in curricula:
        cohort = (row["department_id"], row["applicable_entry_year"])
        key = (*cohort, row["program_name"])
        programme = programmes.setdefault(key, {"curricula": [], "rules": []})
        programme["curricula"].append(row)
        by_curriculum[row["id"]] = key
        source_programmes.setdefault((*cohort, row["source_document_id"]), set()).add(key)
    for row in requirements:
        cohort = (row["department_id"], row["applicable_entry_year"])
        curriculum_id = row["curriculum_id"] if "curriculum_id" in row.keys() else None
        curriculum_key = by_curriculum.get(curriculum_id)
        if curriculum_key and curriculum_key[:2] == cohort:
            keys = [curriculum_key]
        else:
            keys = source_programmes.get((*cohort, row["source_document_id"]))
        if not keys:
            # A rule linked to no named programme retains the schema's default label.
            keys = [(*cohort, "大學部")]
        for key in keys:
            programmes.setdefault(key, {"curricula": [], "rules": []})["rules"].append(row)

    required_courses = build_required_courses(con)
    existing_cohorts = {(department, year) for department, year, _ in programmes}
    department_rows = con.execute("SELECT id FROM departments ORDER BY id")
    for department in department_rows:
        for year in SUPPORTED_ENTRY_YEARS:
            cohort = (department["id"], year)
            if cohort not in existing_cohorts:
                programmes[(*cohort, "大學部")] = {"curricula": [], "rules": []}
    payload = []
    for (department, year, name), records in programmes.items():
        credits = {}
        for sqlite_field, public_field in PROGRAM_FIELDS.items():
            values = [row[sqlite_field] for row in records["curricula"]]
            values.extend(
                rule["required_credits"] for rule in records["rules"]
                if rule["requirement_type"] == sqlite_field
            )
            credits[public_field] = unique_value(values)
        sources = {
            row["source"] for row in records["curricula"] + records["rules"]
            if row["source"] is not None
        }
        # The 113 化材 sheet lists 1 AI credit and 28 English/core/multi
        # credits on separate lines. The SQLite fallback captures only 28.
        split_ge_source = "工程學院/化工與材料工程學系/113大學部.pdf_4baab4da433f.pdf"
        if year == 113 and split_ge_source in sources and credits["general"] == 28:
            credits["general"] = 29
        rules = {}
        for row in records["rules"]:
            fields = (
                row["requirement_type"], row["required_credits"], row["threshold_value"],
                row["unit"], row["description"], row["source"],
            )
            rules[fields] = dict(zip(("key", "credits", "threshold", "unit", "description", "source"), fields))
        payload.append({
            "departmentId": department,
            "entryYear": year,
            "programName": name,
            "requirements": credits,
            "sources": sorted(sources),
            "rules": list(rules.values()) + supplementary_curriculum_rules(year, sources),
            "requiredCourses": required_courses.get((department, year, name), []),
            "coverage": "source_backed" if records["curricula"] or records["rules"] else "missing",
        })
    return sorted(payload, key=lambda item: (item["departmentId"], item["entryYear"] or 0, item["programName"]))


def build_required_courses(con: sqlite3.Connection) -> dict[tuple[int, int, str], list[dict]]:
    """Return source-backed required department courses by exact cohort.

    The source category is retained verbatim because labels such as a major
    track or a four-choice group describe gates that cannot safely be reduced
    to a single required-course list.
    """
    query = """
        SELECT o.department_id, o.applicable_entry_year,
               COALESCE(cr.program_name, '大學部') AS program_name,
               c.course_code, c.name, COALESCE(o.credits, c.credits) AS credits,
               o.category, o.grade_year, o.semester, o.notes, s.path AS source
        FROM course_offerings AS o
        JOIN courses AS c ON c.id = o.course_id
        LEFT JOIN curricula AS cr ON cr.id = o.curriculum_id
        LEFT JOIN source_documents AS s ON s.id = o.source_document_id
        WHERE c.provider_unit_type = 'department'
          AND o.requirement = 'required'
          AND o.department_id IS NOT NULL
          AND o.applicable_entry_year IS NOT NULL
        ORDER BY o.department_id, o.applicable_entry_year,
                 c.name, c.course_code, o.category, o.id
    """
    groups: dict[tuple[int, int, str], dict[tuple, dict]] = {}
    for row in con.execute(query):
        cohort = (row["department_id"], row["applicable_entry_year"], row["program_name"])
        key = (
            row["course_code"], row["name"], row["credits"], row["category"],
            row["grade_year"], row["semester"], row["notes"],
        )
        item = groups.setdefault(cohort, {}).get(key)
        if item is None:
            item = {
                "code": row["course_code"],
                "name": row["name"],
                "credits": row["credits"],
                "category": row["category"],
                "requirement": "required",
                "gradeYear": row["grade_year"],
                "semester": row["semester"],
                "notes": row["notes"],
                "sources": [],
            }
            groups[cohort][key] = item
        if row["source"] and row["source"] not in item["sources"]:
            item["sources"].append(row["source"])
    return {
        cohort: sorted(records.values(), key=lambda item: (item["name"], item["code"] or "", item["category"] or ""))
        for cohort, records in groups.items()
    }


def build_general(con: sqlite3.Connection) -> list[dict]:
    query = """
        SELECT g.academic_year, g.requirement_type, g.required_credits,
               g.threshold_value, g.description, s.path AS source
        FROM general_requirements AS g
        LEFT JOIN source_documents AS s ON s.id = g.source_document_id
        ORDER BY g.academic_year, g.requirement_type, g.id
    """
    by_year = {}
    for row in con.execute(query):
        rules = by_year.setdefault(row["academic_year"], {})
        rules.setdefault(row["requirement_type"], []).append(row)

    payload = []
    for year, rules in by_year.items():
        year_sources = set()
        requirements = []
        substitutions = []
        for key, sources in rules.items():
            descriptions = {}
            rule_sources = set()
            for row in sources:
                description = row["description"]
                descriptions.setdefault("".join(description.split()), description)
                if row["source"]:
                    rule_sources.add(row["source"])
            year_sources.update(rule_sources)
            requirement = {
                "key": key,
                "label": GENERAL_LABELS.get(key, key),
                "credits": unique_value(row["required_credits"] for row in sources),
                "threshold": unique_value(row["threshold_value"] for row in sources),
                "description": "\n".join(descriptions.values()),
                "sources": sorted(rule_sources),
            }
            requirements.append(requirement)
            if key in HONORS_GENERAL_TARGETS:
                substitutions.append({
                    "key": key,
                    "target": HONORS_GENERAL_TARGETS[key],
                    "credits": requirement["credits"],
                    "eligibilityText": requirement["description"],
                    "sources": requirement["sources"],
                })
        payload.append({
            "entryYear": year,
            "requirements": requirements,
            "substitutions": substitutions,
            "sources": sorted(year_sources),
        })
    return payload


def build_honors(con: sqlite3.Connection) -> list[dict]:
    programmes = {}
    for row in con.execute("""
        SELECT h.id, h.academic_year, h.program_name, h.notes, s.path AS source
        FROM honors_programs AS h
        LEFT JOIN source_documents AS s ON s.id = h.source_document_id
        ORDER BY h.academic_year, h.id
    """):
        programmes[row["id"]] = {
            "entryYear": row["academic_year"],
            "programName": row["program_name"],
            "notes": row["notes"],
            "sources": [row["source"]] if row["source"] else [],
            "requirements": [],
            "courses": [],
            "substitutions": [],
        }
    for row in con.execute("""
        SELECT h.id AS program_id, r.requirement_type, r.required_credits,
               r.threshold_value, r.description, s.path AS source
        FROM honors_programs AS h
        JOIN honors_requirements AS r ON r.honors_program_id = h.id
        LEFT JOIN source_documents AS s ON s.id = h.source_document_id
        ORDER BY h.academic_year, r.id
    """):
        item = programmes.get(row["program_id"])
        if item is None:
            continue
        requirement = {
            "key": row["requirement_type"],
            "label": HONORS_REQUIREMENT_LABELS.get(row["requirement_type"], row["requirement_type"]),
            "credits": row["required_credits"],
            "threshold": row["threshold_value"],
            "description": row["description"],
            "source": row["source"],
        }
        if requirement not in item["requirements"]:
            item["requirements"].append(requirement)
        if row["source"]:
            item["sources"].append(row["source"])
    for row in con.execute("""
        SELECT h.id AS program_id, c.name, COALESCE(o.credits, c.credits) AS credits,
               o.requirement, o.category, c.provider_name, o.grade_year,
               o.semester, o.notes, s.path AS source
        FROM honors_programs AS h
        JOIN course_offerings AS o ON o.academic_year = h.academic_year
                                  AND o.source_document_id = h.source_document_id
        JOIN courses AS c ON c.id = o.course_id
        LEFT JOIN source_documents AS s ON s.id = o.source_document_id
        WHERE c.provider_unit_type = 'honors'
        ORDER BY h.academic_year, o.id
    """):
        item = programmes.get(row["program_id"])
        if item is None:
            continue
        item["courses"].append({
            "name": row["name"],
            "credits": row["credits"],
            "requirement": row["requirement"],
            "category": row["category"],
            "providerName": row["provider_name"],
            "gradeYear": row["grade_year"],
            "semester": row["semester"],
            "notes": row["notes"],
            "source": row["source"],
        })
        note = row["notes"] or ""
        match = HONORS_SUBSTITUTION_NOTE.search(note)
        if match:
            item["substitutions"].append({
                "courseName": row["name"],
                "target": HONORS_SUBSTITUTION_TARGET[match[1]],
                "credits": float(match[2]),
                "courseCredits": row["credits"],
                "eligibilityText": note,
                "source": row["source"],
            })
    for item in programmes.values():
        item["sources"] = sorted(set(item["sources"]))
    return list(programmes.values())


def build_study_programs(con: sqlite3.Connection) -> list[dict]:
    """Export only explicitly named, cohort-backed department programmes.

    The category names and cohort are copied from curriculum source rows.  No
    programme total is invented when the source has only course rows.
    """
    parameters = tuple(STUDY_PROGRAM_CATEGORIES)
    category_parameters = ",".join("?" for _ in parameters)
    query = f"""
        SELECT o.department_id, o.applicable_entry_year, o.category,
               c.course_code, c.name, COALESCE(o.credits, c.credits) AS credits,
               o.requirement, o.grade_year, o.semester, o.notes,
               s.path AS source
        FROM course_offerings AS o
        JOIN courses AS c ON c.id = o.course_id
        LEFT JOIN source_documents AS s ON s.id = o.source_document_id
        WHERE o.applicable_entry_year IN (112, 113, 114, 115)
          AND o.category IN ({category_parameters})
        ORDER BY o.department_id, o.applicable_entry_year, o.category,
                 c.name, c.course_code, o.id
    """
    groups = {}
    for row in con.execute(query, parameters):
        department_id, name = STUDY_PROGRAM_CATEGORIES[row["category"]]
        key = (department_id, row["applicable_entry_year"], name)
        item = groups.setdefault(key, {
            "departmentId": department_id,
            "entryYear": row["applicable_entry_year"],
            "programName": name,
            "sourceCategories": [],
            "courses": [],
            "sources": [],
            "recommendation": {
                "signal": "exact_cohort_and_source_category",
                "eligible": True,
                "note": "來源列出此系所與入學年度的學程課程。是否能申請或完成學程仍須依系所公告確認。",
            },
            "creditTreatment": {
                "kind": "course_rows_only",
                "totalCredits": None,
                "note": "來源未提供可安全彙總的學程總學分，介面不得自行推導。",
            },
        })
        if row["category"] not in item["sourceCategories"]:
            item["sourceCategories"].append(row["category"])
        course = {
            "code": row["course_code"],
            "name": row["name"],
            "credits": row["credits"],
            "requirement": row["requirement"],
            "category": row["category"],
            "gradeYear": row["grade_year"],
            "semester": row["semester"],
            "notes": row["notes"],
            "source": row["source"],
        }
        if course not in item["courses"]:
            item["courses"].append(course)
        if row["source"]:
            item["sources"].append(row["source"])

    # The e-Wise source has a direct 15-credit gate.  Keep it as a typed gate
    # while leaving other programmes at course-row-only treatment.
    for item in groups.values():
        item["sources"] = sorted(set(item["sources"]))
        if item["programName"] == "電子智慧學程":
            gate = con.execute("""
                SELECT required_credits, threshold_value, description, s.path AS source
                FROM program_requirements AS p
                LEFT JOIN source_documents AS s ON s.id = p.source_document_id
                WHERE p.department_id = ? AND p.applicable_entry_year = ?
                  AND p.requirement_type IN ('e_wise_credits', 'summer_ewise')
                ORDER BY p.id LIMIT 1
            """, (item["departmentId"], item["entryYear"])).fetchone()
            if gate:
                item["creditTreatment"] = {
                    "kind": "explicit_gate",
                    "totalCredits": gate["required_credits"],
                    "threshold": gate["threshold_value"],
                    "note": gate["description"],
                    "source": gate["source"],
                }
                item["recommendation"].update({
                    "signal": "explicit_source_gate",
                    "track": "暑期學制",
                    "eligibility": "常規學制與暑期學制二擇一，電子智慧學程門檻只適用於暑期學制。",
                })
                if gate["source"]:
                    item["sources"].append(gate["source"])
                    item["sources"] = sorted(set(item["sources"]))
        explicit = STUDY_PROGRAM_EXPLICIT_GATES.get((item["departmentId"], item["entryYear"], item["programName"]))
        if explicit:
            item["recommendation"].update(explicit)
            item["recommendation"]["signal"] = "explicit_source_gate"
        if item["programName"] == "先進製程設計學程":
            suspension = "管理學院/工商管理學系/暑期跨領域學分學程_0bfa35131e36.tables.csv"
            if con.execute("SELECT 1 FROM source_documents WHERE path = ?", (suspension,)).fetchone():
                item["recommendation"].update({
                    "signal": "conflicting_sources",
                    "eligible": False,
                    "note": "入學年度科目表列有學程及抵免方式，暑期跨領域學程清單則列為 112 入學年起停辦。請向系辦確認目前適用方式。",
                })
                item["sources"].append(suspension)
    # The biomedical curriculum states an OR gate across named programmes.
    # Keep this as a cohort-level recommendation entry alongside the individual
    # course lists, without pretending that the alternatives are additive.
    for year in SUPPORTED_ENTRY_YEARS:
        source_rows = con.execute("""
            SELECT path FROM source_documents
            WHERE department_id = 17 AND applicable_entry_year = ?
              AND document_kind = 'department_curriculum'
              AND path LIKE '%.pdf%'
            ORDER BY path
        """, (year,)).fetchall()
        if not source_rows:
            continue
        explicit = STUDY_PROGRAM_EXPLICIT_GATES[(17, year, "生醫系專業學程")]
        groups[(17, year, "生醫系專業學程")] = {
            "departmentId": 17,
            "entryYear": year,
            "programName": "生醫系專業學程",
            "sourceCategories": [],
            "courses": [],
            "sources": [row["path"] for row in source_rows],
            "recommendation": {
                "signal": "explicit_source_gate",
                "eligible": True,
                **explicit,
                "note": "這是至少完成一個選項的 OR 門檻，不能把所有選項學分相加。雙主修例外與系辦審核依來源文字辦理。",
            },
            "creditTreatment": {
                "kind": "choice_gate",
                "totalCredits": None,
                "note": "來源要求至少完成一個列出的學程，未提供可安全合併的共同總學分。",
            },
        }
    return sorted(groups.values(), key=lambda item: (item["departmentId"], item["entryYear"], item["programName"]))


def load_phpmyadmin_json(con: sqlite3.Connection, path: Path) -> None:
    """Load public curriculum tables from a phpMyAdmin JSON export in memory."""
    with path.open(encoding="utf-8-sig") as file:
        snapshot = json.load(file)
    if not isinstance(snapshot, list) or not all(isinstance(item, dict) for item in snapshot):
        raise ValueError("phpMyAdmin JSON 必須是由資料庫、資料表等紀錄組成的陣列")
    databases = [item.get("name") for item in snapshot if item.get("type") == "database"]
    if len(databases) != 1 or not isinstance(databases[0], str) or not databases[0].strip():
        raise ValueError("請匯出一個 phpMyAdmin 資料庫的課程資料")

    tables = {}
    for item in snapshot:
        table = item.get("name")
        if item.get("type") != "table" or table not in RULE_TABLES:
            continue
        if table in tables or item.get("database") != databases[0] or not isinstance(item.get("data"), list):
            raise ValueError(f"phpMyAdmin JSON 的 {table} 資料表重複、缺少資料或不屬於選定資料庫")
        tables[table] = item["data"]
    missing = [table for table in RULE_TABLES if table not in tables]
    if missing:
        raise ValueError(f"phpMyAdmin JSON 缺少課程規則資料表：{', '.join(missing)}")
    for table in ("departments", "source_documents", "curricula", "courses", "course_offerings", "general_requirements"):
        if not tables[table]:
            raise ValueError(f"phpMyAdmin JSON 的 {table} 資料表沒有課程規則資料")

    con.executescript(SCHEMA.read_text(encoding="utf-8"))
    con.execute("BEGIN")
    con.execute("PRAGMA defer_foreign_keys = ON")
    for table in RULE_TABLES:
        columns = list(con.execute("SELECT name, type, pk FROM pragma_table_info(?) ORDER BY cid", (table,)))
        fields = ", ".join(f'"{column["name"]}"' for column in columns)
        placeholders = ", ".join("?" for _ in columns)
        con.executemany(
            f'INSERT INTO "{table}" ({fields}) VALUES ({placeholders})',
            (phpmyadmin_row(table, index, row, columns) for index, row in enumerate(tables[table], 1)),
        )
    orphan = con.execute("PRAGMA foreign_key_check").fetchone()
    if orphan:
        raise ValueError(f'phpMyAdmin JSON 有無法對應的外鍵：{orphan["table"]} ID {orphan["rowid"]}')
    for table in ("program_requirements", "course_offerings"):
        misplaced = con.execute(f"""
            SELECT r.id FROM {table} AS r
            JOIN curricula AS c ON c.id = r.curriculum_id
            WHERE r.department_id IS NOT c.department_id
               OR r.applicable_entry_year IS NOT c.applicable_entry_year
            LIMIT 1
        """).fetchone()
        if misplaced:
            raise ValueError(f'phpMyAdmin JSON 的系所或入學年度和課程規劃不一致：{table} ID {misplaced["id"]}')
    con.commit()


def phpmyadmin_row(table: str, index: int, row: dict, columns: list[sqlite3.Row]) -> list:
    if not isinstance(row, dict):
        raise ValueError(f"phpMyAdmin JSON 的 {table} 第 {index} 筆資料須為物件")
    values = []
    for column in columns:
        name = column["name"]
        if name not in row:
            raise ValueError(f"phpMyAdmin JSON 的 {table} 第 {index} 筆資料缺少欄位 {name}")
        value = row[name]
        if value is None and not column["pk"]:
            values.append(None)
            continue
        try:
            if column["type"] == "INTEGER" and type(value) in (str, int) and re.fullmatch(r"[+-]?[0-9]+", str(value)):
                values.append(int(value))
            elif column["type"] == "REAL" and type(value) in (str, int, float) and math.isfinite(number := float(value)):
                values.append(number)
            elif column["type"] == "TEXT" and isinstance(value, str):
                values.append(value)
            else:
                raise ValueError
        except (ValueError, OverflowError) as error:
            raise ValueError(f"phpMyAdmin JSON 的 {table} 第 {index} 筆資料欄位 {name} 格式無效") from error
    return values


def export(db_path: Path, output_path: Path, *, mysql_json: bool = False) -> None:
    db_path = db_path.resolve(strict=True)
    output_path = output_path.resolve()
    if db_path == output_path:
        raise ValueError("規則輸出路徑必須與來源資料路徑不同")
    database = ":memory:" if mysql_json else f"{db_path.as_uri()}?mode=ro"
    with closing(sqlite3.connect(database, uri=True)) as con:
        con.row_factory = sqlite3.Row
        if mysql_json:
            load_phpmyadmin_json(con, db_path)
        con.execute("PRAGMA query_only = ON")
        con.execute("BEGIN")
        payload = {
            "version": 1,
            "source": {"kind": "phpmyadmin_json" if mysql_json else "local_sqlite"},
            "departments": [dict(row) for row in con.execute("SELECT id, name, college FROM departments ORDER BY id")],
            "programs": build_programs(con),
            "general": build_general(con),
            "honors": build_honors(con),
            "studyPrograms": build_study_programs(con),
            "courses": [dict(row) for row in con.execute("""
                SELECT DISTINCT c.course_code AS code, c.name,
                       o.department_id AS departmentId, o.applicable_entry_year AS entryYear,
                       o.category, o.requirement, COALESCE(o.credits, c.credits) AS credits,
                       o.academic_year AS academicYear, o.semester,
                       CASE WHEN c.provider_unit_type = 'department' THEN cr.program_name END AS programName,
                       c.provider_unit_type AS providerType, c.provider_name AS providerName,
                       CASE WHEN c.provider_unit_type = 'general_center' THEN o.notes END AS notes,
                       CASE WHEN c.provider_unit_type = 'general_center' THEN o.instructor END AS instructor,
                       CASE WHEN c.provider_unit_type = 'general_center' THEN s.path END AS source
                FROM courses AS c
                JOIN course_offerings AS o ON o.course_id = c.id
                LEFT JOIN curricula AS cr ON cr.id = o.curriculum_id
                LEFT JOIN source_documents AS s ON s.id = o.source_document_id
                ORDER BY c.name, code, departmentId, entryYear, academicYear, o.semester,
                         o.category, o.requirement, credits, providerType, providerName, programName
            """)],
        }
    output_path.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(mode="w", encoding="utf-8", dir=output_path.parent, delete=False) as output:
        temporary_path = Path(output.name)
        try:
            json.dump(payload, output, ensure_ascii=False, separators=(",", ":"), allow_nan=False)
            output.write("\n")
            output.close()
            temporary_path.chmod(0o644)
            temporary_path.replace(output_path)
        finally:
            temporary_path.unlink(missing_ok=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    inputs = parser.add_mutually_exclusive_group()
    inputs.add_argument("--db", type=Path, default=DEFAULT_DB, help="SQLite database path")
    inputs.add_argument("--mysql-json", type=Path, help="Local phpMyAdmin JSON export of the public curriculum tables")
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT, help="JSON output path")
    arguments = parser.parse_args()
    try:
        export(arguments.mysql_json or arguments.db, arguments.output, mysql_json=arguments.mysql_json is not None)
    except (OSError, ValueError, OverflowError, sqlite3.Error) as error:
        parser.exit(2, f"{error}\n")
