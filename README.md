# 長庚大學選課資料庫

此專案把 `CGU_112起課程資料/` 中的系所課程、通識課表與榮譽學程手冊整理成 SQLite 資料庫 `cgu_courses.db`。

## 產出內容

- `departments` 保存 23 個系所與學院。
- `curricula` 保存各系 112–115 入學年度課程規劃與畢業學分欄位。
- `courses` 保存課程名稱、課號、學分、開課單位類型與開課單位。
- `course_offerings` 保存學年、適用入學年、學期、年級、必修／選修、課程分類、備註與來源檔案。
- `program_requirements` 保存各系畢業學分、英文門檻與其他門檻原文。
- `general_requirements` 保存通識中心各年度的全人、英文、核心、多元學分規定與修課規則。
- `honors_programs`、`honors_requirements` 保存 112–115 榮譽學程課程規定、進階專業 3 學分、證書與金銀質續獎門檻。
- `source_documents` 保存原始檔案的 SHA-256、可用文字快照與解析狀態。
- `department_courses_<系所 slug>` 是各系獨立查詢 view，`all_courses` 是全部課程總覽。

## 建立資料庫

先安裝 PDF 文字抽取套件。

```bash
python3 -m pip install -r requirements.txt
python3 scripts/build_database.py \
  --source-dir CGU_112起課程資料 \
  --output cgu_courses.db
```

`pdfplumber` 會優先依表格幾何欄位解析課程，`pypdf` 作為文字層 fallback。對沒有文字層或文字量不足的 PDF，匯入器會保留原始來源並寫入 `extraction_issues`。這些檔案的課程欄位可能需要 OCR 或人工複核。`course_offerings.requirement = 'unknown'` 代表來源表格未能可靠判定必修或選修，不等同於選修。

電子工程學系 112–113、電機工程學系 112–115 的正式必選修表由子代理直接目視轉錄。重建時，匯入器依原始 PDF 的 SHA-256 載入 `database/manual_curricula/`，並在課程與門檻保留 `source_page`。電子系常規與暑期學制共用課表，各自的門檻由 `program_requirements.curriculum_id` 連到對應學制。電機系 115 學年度以中文版課表收錄課程，並保留兩版各自的畢業學分與來源頁碼。

## 常用查詢

```sql
SELECT * FROM all_courses ORDER BY department_name, applicable_entry_year, course_name;
SELECT * FROM department_courses_資訊管理學系 WHERE applicable_entry_year = 115;
SELECT * FROM general_requirements ORDER BY academic_year, requirement_type;
SELECT * FROM courses WHERE provider_unit_type = 'honors';
SELECT * FROM honors_requirements ORDER BY honors_program_id, id;
SELECT course_name, credits, requirement, source_path, source_page
FROM department_courses_電子工程學系 WHERE applicable_entry_year = 113;
SELECT path, extraction_status, extraction_error
FROM source_documents WHERE extraction_status NOT IN ('ok', 'visual_review');
```

匯入器以 `database/schema.sql` 重建資料庫。完整性與外鍵檢查通過後才會更新輸出檔。
