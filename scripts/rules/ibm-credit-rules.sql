-- 工商管理學系 112–115 入學必選修科目表（source_documents 421–424）。
-- 套用方式：sqlite3 cgu_courses.db < scripts/rules/ibm-credit-rules.sql
BEGIN;

UPDATE curricula
SET required_credits = CASE applicable_entry_year WHEN 112 THEN 52 WHEN 115 THEN 45 ELSE 49 END,
    elective_credits = CASE applicable_entry_year WHEN 112 THEN 48 WHEN 113 THEN 51 WHEN 114 THEN 55 ELSE 59 END
WHERE department_id = 8 AND source_document_id IN (421, 422, 423, 424);

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  threshold_value, unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'general_course_waiver', 1,
       '人工智慧語言與產業應用→人工智慧概論', '學分',
       '管院共構必修「人工智慧語言與產業應用」抵通識多元選修運算思維領域「人工智慧概論」1學分', s.id
FROM source_documents s
WHERE s.department_id = 8 AND s.id IN (421, 422, 423, 424)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'general_course_waiver'
      AND p.threshold_value = '人工智慧語言與產業應用→人工智慧概論'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'external_elective_max',
       CASE WHEN s.applicable_entry_year = 112 THEN 24 ELSE 27 END,
       '學分', '他系選修採認上限，不含通識、體育及全民國防教育軍事訓練選修', s.id
FROM source_documents s
WHERE s.department_id = 8 AND s.id IN (421, 422, 423, 424)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'external_elective_max'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'own_elective_min',
       CASE s.applicable_entry_year WHEN 114 THEN 28 WHEN 115 THEN 32 ELSE 24 END,
       '學分', '本系大學部選修學分最低門檻，管院開設的「平台策略」亦可採計', s.id
FROM source_documents s
WHERE s.department_id = 8 AND s.id IN (421, 422, 423, 424)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'own_elective_min'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'internship_manual_check',
       CASE WHEN s.applicable_entry_year = 112
         THEN '112 入學若不修企業實習，須修創新創業實務講座 2 學分及策略管理 3 學分替代，採認請向系辦確認。'
         ELSE '實習相關課程共 5 學分，管理專題研討 1 學分、企業實習 4 學分，請依科目表核對。'
       END, s.id
FROM source_documents s
WHERE s.department_id = 8 AND s.id IN (421, 422, 423, 424)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'internship_manual_check'
  );

-- 校方公開開課目錄。115-1：ID2106、ID2402；114-2：TM3303。
INSERT OR IGNORE INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
VALUES ('TM3303', '中醫文化講座', 2, 'department', '中醫學系(雙主修_單修)', '系定選修'),
       ('ID2106', '商業攝影', 3, 'department', '工業設計學系', '系定選修'),
       ('ID2402', '攝影學', 3, 'department', '工業設計學系', '系定選修');

WITH verified(code, name, year, semester, department_id, term_id) AS (
  VALUES ('TM3303', '中醫文化講座', 114, '2', 13, 70),
         ('ID2106', '商業攝影', 115, '1', 9, 72),
         ('ID2402', '攝影學', 115, '1', 9, 72)
)
INSERT OR IGNORE INTO source_documents (
  path, file_name, document_kind, department_id, academic_year, semester,
  sha256, byte_size, extraction_status
)
SELECT 'https://catalog.cgu.edu.tw/IsService/api/Course/GetCourseSections?termid=' || term_id || '&call_id=' || code,
       code || ' ' || name, 'public_course_catalog', department_id, year, semester, '', 0, 'verified'
FROM verified;

INSERT OR IGNORE INTO course_offerings (
  course_id, department_id, source_document_id, academic_year, semester, credits, requirement, category, raw_text
)
SELECT c.id, s.department_id, s.id, s.academic_year, s.semester, c.credits, 'elective', '系定選修', s.file_name
FROM source_documents s
JOIN courses c ON s.file_name = c.course_code || ' ' || c.name AND c.provider_unit_type = 'department'
WHERE s.document_kind = 'public_course_catalog' AND c.course_code IN ('TM3303', 'ID2106', 'ID2402');

COMMIT;
