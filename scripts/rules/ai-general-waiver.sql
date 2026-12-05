-- 人工智慧學系 112–115：必修「AI程式語言」逕為抵免通識多元-運算思維領域「人工智慧概論」1 學分
-- 來源：各年度「學系必選修科目表」備註（source_documents 354/356/358/359 的 PDF 文字）
-- 套用：sqlite3 cgu_courses.db < scripts/rules/ai-general-waiver.sql（可重複執行）
-- requirement_type = general_course_waiver
--   threshold_value  = 「修過的課→被抵免的通識課」
--   required_credits = 抵免學分；只抵通識要求，不加進畢業總學分（科目表：通識 29 抵免後 28，總學分 128 = 60+40+28）
BEGIN;
DELETE FROM program_requirements WHERE department_id = 7 AND requirement_type = 'general_course_waiver';
INSERT INTO program_requirements (department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id)
SELECT 7, applicable_entry_year, 'general_course_waiver', 1, 'AI程式語言→人工智慧概論', '學分',
  '必修「AI程式語言」逕為抵免多元-運算思維領域「人工智慧概論」1學分', id
FROM source_documents
WHERE department_id = 7 AND applicable_entry_year BETWEEN 112 AND 115 AND extracted_text LIKE '%逕為抵免多元%';
COMMIT;
