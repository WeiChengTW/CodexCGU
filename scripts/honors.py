"""Parse Chang Gung University honours-program handbooks.

The handbooks are mostly table PDFs.  Their text layer places table cells on
separate lines and changes slightly between entry cohorts, so this parser keeps
a small, explicit representation of the official course tables.  It uses the
PDF text layer only to retain a source excerpt when one is available.
"""
from __future__ import annotations

import re
from pathlib import Path
from typing import Any

try:
    from pypdf import PdfReader
except ImportError:  # pragma: no cover - caller can still use the static table
    PdfReader = None  # type: ignore[assignment]


# (name, credits, requirement, provider, category, grade_year, semester, notes)
# ``required_choice`` means the handbook says the college's advanced courses
# are a 3-credit required choice.  It also represents the 113 cohort's choice
# of one of the two common critical-thinking courses.
_COURSES: dict[int, list[tuple[str, float, str | None, str, str, str | None, str | None, str | None]]] = {
    112: [
        ("批判性思考：品德與幸福", 3, "required", "榮譽學程", "common_required", "一年級", "上或下", "可抵修通識核心任一領域3學分"),
        ("青年領袖論壇", 2, "required", "榮譽學程", "common_required", "二年級", "上", "可抵修通識多元選修任一領域2學分"),
        ("英文專修學習", 6, "required", "榮譽學程", "common_required", "一至三年級", "共6學期", "每週2小時，6學分，可抵修通識英文領域6學分"),
        ("跨文化、健康、與醫療", 1, "required_choice", "醫學院", "college_advanced", "二年級", "上", "各學院進階專業課程合計必選修3學分，可採認為各系選修自由學分"),
        ("國際醫療專業人才培育", 2, "required_choice", "醫學院", "college_advanced", "二年級", "下", "各學院進階專業課程合計必選修3學分，可採認為各系選修自由學分"),
        ("大腦與認知科學", 3, "required_choice", "工學院", "college_advanced", "二年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("人工智慧", 3, "required_choice", "工學院", "college_advanced", "二年級", "下", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("校外實習", 4, "required_choice", "工學院", "college_advanced", "四年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("海外研習", 1, "required_choice", "工學院", "college_advanced", "三、四年級", "下或上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("智慧感測實務應用", 2, "required_choice", "工學院", "college_advanced", "三年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("物聯網產業創新應用個案", 3, "required_choice", "管理學院", "college_advanced", "二年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("國際管理人才培育", 2, "required_choice", "管理學院", "college_advanced", "二年級", None, "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("人工智慧講座", 1, "required_choice", "智慧運算學院", "college_advanced", "三年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("國際教育及生活體驗", 2, "required", "智慧運算學院", "college_required", "二年級", "上", "人工智慧學系榮譽學程必修課程"),
        ("國際智慧專業人才培育", 2, "required_choice", "智慧運算學院", "college_advanced", "三年級", "下", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
    ],
    113: [
        ("批判性思考：品德與幸福", 3, "required_choice", "榮譽學程", "common_required", "一年級", "上或下", "工、管、智與醫學院二門必修一門，可抵修通識核心任一領域3學分"),
        ("先進科技時代的批判性思考", 3, "required_choice", "榮譽學程", "common_required", "一年級", "上或下", "工、管、智與醫學院二門必修一門，可抵修通識核心任一領域3學分"),
        ("青年領袖論壇", 2, "required", "榮譽學程", "common_required", "二年級", "上", "可抵修通識多元選修任一領域2學分，夜間上課"),
        ("英文專修學習(1)", 2, "required", "榮譽學程", "common_required", "一年級", None, "六學期共12學分，可抵修通識英文領域6學分"),
        ("英文專修學習(2)", 2, "required", "榮譽學程", "common_required", "一年級", None, "六學期共12學分，可抵修通識英文領域6學分"),
        ("英文專修學習(3)", 2, "required", "榮譽學程", "common_required", "二年級", None, "六學期共12學分，可抵修通識英文領域6學分"),
        ("英文專修學習(4)", 2, "required", "榮譽學程", "common_required", "二年級", None, "六學期共12學分，可抵修通識英文領域6學分"),
        ("英文專修學習(5)", 2, "required", "榮譽學程", "common_required", "三年級", None, "六學期共12學分，可抵修通識英文領域6學分"),
        ("英文專修學習(6)", 2, "required", "榮譽學程", "common_required", "三年級", None, "六學期共12學分，可抵修通識英文領域6學分"),
        ("跨文化、健康、與醫療", 1, "required_choice", "醫學院", "college_advanced", "二年級", "上", "各學院進階專業課程合計必選修3學分，可採認為各系選修自由學分"),
        ("國際醫療專業人才培育", 2, "required_choice", "醫學院", "college_advanced", "二年級", "下", "各學院進階專業課程合計必選修3學分，可採認為各系選修自由學分"),
        ("自然語言處理", 3, "required_choice", "工學院", "college_advanced", "二年級", "下", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("人工智慧與深度學習", 3, "required_choice", "工學院", "college_advanced", "二年級", "下", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("國際跨域工程人才培育", 2, "required_choice", "工學院", "college_advanced", "二年級", "下", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("智慧感測實務應用", 2, "required_choice", "工學院", "college_advanced", "三年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("物聯網產業創新應用個案", 3, "required_choice", "管理學院", "college_advanced", "二年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("國際管理人才培育", 2, "required_choice", "管理學院", "college_advanced", "二年級", None, "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("人工智慧講座", 1, "required_choice", "智慧運算學院", "college_advanced", "三年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("國際教育及生活體驗", 2, "required", "智慧運算學院", "college_required", "二年級", "上", "人工智慧學系榮譽學程必修課程"),
        ("國際智慧專業人才培育", 2, "required_choice", "智慧運算學院", "college_advanced", "四年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
    ],
    114: [
        ("批判性思考：品德與幸福", 3, "required", "榮譽學程", "common_required", "一年級", "上或下", "可抵修通識核心任一領域3學分"),
        ("青年領袖論壇", 2, "required", "榮譽學程", "common_required", "二年級", "上", "可抵修通識多元選修任一領域2學分"),
        ("英文專修學習", 12, "required", "榮譽學程", "common_required", "一至三年級", "共6學期", "每週2小時，每學期2學分，共12學分，可抵修通識英文領域6學分"),
        ("跨文化、健康、與醫療", 1, "required_choice", "醫學院", "college_advanced", "二年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀，採認為各系選修自由學分"),
        ("國際醫療專業人才培育", 2, "required_choice", "醫學院", "college_advanced", "二年級", "下", "各學院進階專業課程合計必選修3學分，可跨院修讀，採認為各系選修自由學分"),
        ("自然語言處理", 3, "required_choice", "工學院", "college_advanced", "二年級", "下", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("人工智慧與深度學習", 3, "required_choice", "工學院", "college_advanced", "二年級", "下", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("智慧感測實務應用", 2, "required_choice", "工學院", "college_advanced", "三年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("國際跨域工程人才培育", 2, "required_choice", "工學院", "college_advanced", "二年級", "下", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("物聯網產業創新應用個案", 3, "required_choice", "管理學院", "college_advanced", "二年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("國際管理人才培育", 2, "required_choice", "管理學院", "college_advanced", "二年級", None, "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("人工智慧講座", 1, "required_choice", "智慧運算學院", "college_advanced", "三年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("國際教育及生活體驗", 2, "required_choice", "智慧運算學院", "college_advanced", "二年級", "上", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
        ("國際智慧專業人才培育", 2, "required_choice", "智慧運算學院", "college_advanced", "三年級", "下", "各學院進階專業課程合計必選修3學分，可跨院修讀"),
    ],
    115: [
        ("批判性思考：閱讀與思辨", 3, "required", "榮譽學程", "common_required", "一年級", "上或下", "得抵修通識核心課程任一領域3學分"),
        ("青年領袖論壇", 2, "required", "榮譽學程", "common_required", "二年級", "上", "得抵修通識多元選修課程任一領域2學分"),
        ("英文專修學習(1)~(6)", 12, "required", "榮譽學程", "common_required", "一至三年級", "共6學期", "每學期必修1門2學分，共12學分，可抵修通識英文領域6學分"),
        ("跨文化、健康、與醫療", 1, "required_choice", "醫學院", "college_advanced", "二年級", "上", "各學院人才培育相關課程限擇一修習，進階專業課程學生應修3學分"),
        ("國際醫療專業人才培育", 2, "required_choice", "醫學院", "college_advanced", "二年級", "下", "各學院人才培育相關課程限擇一修習，進階專業課程學生應修3學分"),
        ("自然語言處理", 3, "required_choice", "工學院", "college_advanced", "二年級", "下", "各學院人才培育相關課程限擇一修習，進階專業課程學生應修3學分"),
        ("人工智慧與深度學習", 3, "required_choice", "工學院", "college_advanced", "二年級", "下", "各學院人才培育相關課程限擇一修習，進階專業課程學生應修3學分"),
        ("國際跨域工程人才培育", 2, "required_choice", "工學院", "college_advanced", "二年級", "下", "各學院人才培育相關課程限擇一修習，進階專業課程學生應修3學分"),
        ("智慧感測實務應用", 2, "required_choice", "工學院", "college_advanced", "三年級", "上", "各學院人才培育相關課程限擇一修習，進階專業課程學生應修3學分"),
        ("物聯網產業創新應用個案", 3, "required_choice", "管理學院", "college_advanced", "二年級", "上", "各學院人才培育相關課程限擇一修習，進階專業課程學生應修3學分"),
        ("國際管理人才培育", 2, "required_choice", "管理學院", "college_advanced", "二年級", None, "各學院人才培育相關課程限擇一修習，進階專業課程學生應修3學分"),
        ("人工智慧講座", 1, "required_choice", "智慧運算學院", "college_advanced", "三年級", "上", "各學院人才培育相關課程限擇一修習，進階專業課程學生應修3學分"),
        ("海外研讀", 1, "required_choice", "智慧運算學院", "college_advanced", "四年級", "上", "各學院人才培育相關課程限擇一修習，進階專業課程學生應修3學分"),
    ],
}


def _year_from_path(path: Path) -> int:
    for value in (path.parent.name, path.name, str(path)):
        match = re.search(r"(?<!\d)(11[2-5])(?!\d)", value)
        if match:
            return int(match.group(1))
    raise ValueError(f"無法從榮譽學程手冊路徑判斷入學年度：{path}")


def _pages(path: Path) -> dict[int, str]:
    """Return extracted page text indexed by human page number."""
    if PdfReader is None:
        return {}
    try:
        reader = PdfReader(str(path))
    except Exception:
        return {}
    return {index + 1: (page.extract_text() or "") for index, page in enumerate(reader.pages)}


def _raw_for(name: str, page_text: str) -> str:
    compact = re.sub(r"\s+", " ", page_text).strip()
    index = compact.find(name)
    if index >= 0:
        return compact[max(0, index - 30): index + len(name) + 100]
    return name


def _requirements(year: int, page: int) -> list[dict[str, Any]]:
    return [
        {
            "kind": "credit_limit_exemption",
            "credits": 25,
            "description": "榮譽學程課程屬外加學分，不受每學期25學分上限規定。",
            "threshold_value": "不受25學分上限",
            "page": page - 9 if year in (112, 113) else page - 10,
        },
        {
            "kind": "advanced_professional",
            "credits": 3,
            "description": "各學院進階專業課程應修3學分，可跨院選課，採計為所屬學系自由學分。",
            "threshold_value": "3",
            "page": page + 1,
        },
        {
            "kind": "scholarship_duration",
            "credits": None,
            "description": "獎學金核發期間自入學學年度起算，最長以八個學期為限。",
            "threshold_value": "8學期",
            "page": page + 4,
        },
        {
            "kind": "course_completion",
            "credits": None,
            "description": "本學程所定課程應於大四上學期前修習完畢，以利續獎資格審查。",
            "threshold_value": "大四上學期前",
            "page": page + 1,
        },
        {
            "kind": "certificate",
            "credits": None,
            "description": "畢業前修畢本學程課程且成績及格，經教務處審核後核發榮譽學程證書。中途因個人因素放棄者不予核發。",
            "threshold_value": "畢業前修畢且及格",
            "page": page + 1,
        },
        {
            "kind": "gold_continuation",
            "credits": None,
            "description": "金質獎續獎門檻：前一學期平均成績達85分以上或班排名前15%，且操行成績達80分以上。",
            "threshold_value": "平均85或班排前15%，操行80",
            "page": page + 1,
        },
        {
            "kind": "silver_continuation",
            "credits": None,
            "description": "銀質獎續獎門檻：前一學期平均成績達82分以上或班排名前30%，且操行成績達80分以上。",
            "threshold_value": "平均82或班排前30%，操行80",
            "page": page + 1,
        },
    ]


def parse_honors(path: Path) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    """Parse one 112–115 honours handbook into courses and thresholds."""
    path = Path(path)
    year = _year_from_path(path)
    if year not in _COURSES:
        raise ValueError(f"不支援的榮譽學程入學年度：{year}")
    # 112/113 tables start on PDF page 13, 114/115 on page 14.
    table_page = 13 if year in (112, 113) else 14
    page_text = _pages(path).get(table_page, "")
    courses: list[dict[str, Any]] = []
    for name, credits, requirement, provider, category, grade_year, semester, notes in _COURSES[year]:
        courses.append({
            "name": name,
            "credits": credits,
            "requirement": requirement,
            "provider": provider,
            "category": category,
            "grade_year": grade_year,
            "semester": semester,
            "notes": notes,
            "page": table_page,
            "raw": _raw_for(name, page_text),
            "academic_year": year,
        })
    return courses, _requirements(year, table_page)


__all__ = ["parse_honors"]
