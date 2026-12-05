-- 資訊管理學系 112–115 入學必選修科目表（source_documents 555、558、561、563）。
-- 套用方式：sqlite3 cgu_courses.db < scripts/rules/im-general-waiver.sql
BEGIN;

-- 管院共構必修 12 學分 + 系必修 49 學分。
UPDATE curricula
SET required_credits = 61,
    elective_credits = CASE WHEN applicable_entry_year <= 113 THEN 39 ELSE 43 END
WHERE department_id = 11 AND source_document_id IN (555, 558, 561, 563);

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  threshold_value, unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'general_course_waiver', 1,
       '人工智慧語言與產業應用→人工智慧概論', '學分',
       '管院共構必修「人工智慧語言與產業應用」抵通識多元選修運算思維領域「人工智慧概論」1學分', s.id
FROM source_documents s
WHERE s.department_id = 11 AND s.id IN (555, 558, 561, 563)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'general_course_waiver'
      AND p.threshold_value = '人工智慧語言與產業應用→人工智慧概論'
  );

COMMIT;
