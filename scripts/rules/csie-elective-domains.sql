-- 資工系 112–115 選修領域規則，整理自各年度「必選修科目表」備註（source_documents 中的 PDF 文字）。
-- 套用：sqlite3 cgu_courses.db < scripts/rules/csie-elective-domains.sql（可重複執行）
-- requirement_type 說明：
--   elective_domain              threshold_value = 領域名稱（course_offerings.category 含此名稱即屬該領域）
--   elective_domain_min_count    required_credits = 至少要達標的領域數
--   elective_domain_min_credits  required_credits = 每個達標領域至少學分
--   external_elective_max        required_credits = 他系選修（含學院共構）最多採認學分
BEGIN;

-- 112、113 年 PDF 直排文字把「人工智慧」切成兩行
UPDATE course_offerings SET category = '人工智慧'
WHERE department_id = 4 AND applicable_entry_year IN (112, 113) AND category IN ('人', '工智慧');

DELETE FROM program_requirements
WHERE department_id = 4 AND applicable_entry_year BETWEEN 112 AND 115
  AND requirement_type IN ('elective_domain', 'elective_domain_min_count', 'elective_domain_min_credits', 'external_elective_max');

WITH years(y, ext, doc) AS (
  SELECT 112, 6, (SELECT id FROM source_documents WHERE department_id = 4 AND applicable_entry_year = 112 AND extracted_text LIKE '%四大領域%' LIMIT 1) UNION ALL
  SELECT 113, 6, (SELECT id FROM source_documents WHERE department_id = 4 AND applicable_entry_year = 113 AND extracted_text LIKE '%四大領域%' LIMIT 1) UNION ALL
  SELECT 114, 9, (SELECT id FROM source_documents WHERE department_id = 4 AND applicable_entry_year = 114 AND extracted_text LIKE '%四大領域%' LIMIT 1) UNION ALL
  SELECT 115, 9, (SELECT id FROM source_documents WHERE department_id = 4 AND applicable_entry_year = 115 AND extracted_text LIKE '%四大領域%' LIMIT 1)
),
domains(name) AS (VALUES ('資訊系統設計'), ('資訊應用技術'), ('計算機網路技術'), ('人工智慧'))
INSERT INTO program_requirements (department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id)
SELECT 4, y, 'elective_domain', NULL, name, NULL, '系選修領域：' || name, doc FROM years, domains
UNION ALL SELECT 4, y, 'elective_domain_min_count', 2, '2', '領域', '系選修須包含二領域', doc FROM years
UNION ALL SELECT 4, y, 'elective_domain_min_credits', 12, '12', '學分', '每領域至少 12 學分，跨領域課程僅可擇一領域計算', doc FROM years
UNION ALL SELECT 4, y, 'external_elective_max', ext, CAST(ext AS TEXT), '學分', '他系選修（含學院共構課程）至多採認 ' || ext || ' 學分', doc FROM years;

COMMIT;
