-- 醫學影像暨放射科學系 112 入學必選修科目表（source_documents.id = 951）。
-- 正課、實驗的科目代號及名稱以長庚 iCGU 公開開課目錄 112-1 至 114-2 核對。
-- 套用方式：sqlite3 cgu_courses.db < scripts/rules/radiology-112-required.sql
BEGIN;

CREATE TEMP TABLE radiology_112_required (
  code TEXT PRIMARY KEY, name TEXT NOT NULL, credits REAL NOT NULL,
  grade_year TEXT NOT NULL, semester TEXT NOT NULL
);

INSERT INTO radiology_112_required VALUES
  ('RS104A', '普通物理學(1)', 2, '1', '上'),
  ('RS105A', '普通物理學實驗(1)', 1, '1', '上'),
  ('RS104C', '普通物理學(2)', 2, '1', '下'),
  ('RS105C', '普通物理學實驗(2)', 1, '1', '下'),
  ('RS102A', '普通化學(1)', 2, '1', '上'),
  ('RS103A', '普通化學實驗(1)', 1, '1', '上'),
  ('RS102C', '普通化學(2)', 2, '1', '下'),
  ('RS103C', '普通化學實驗(2)', 1, '1', '下'),
  ('RS100A', '普通生物學(1)', 2, '1', '上'),
  ('RS101A', '普通生物學實驗(1)', 1, '1', '上'),
  ('RS100C', '普通生物學(2)', 2, '1', '下'),
  ('RS101C', '普通生物學實驗(2)', 1, '1', '下'),
  ('RS215A', '放射物理(1)', 2, '2', '上'),
  ('RS217A', '放射物理實驗(1)', 1, '2', '上'),
  ('RS215B', '放射物理(2)', 2, '2', '下'),
  ('RS217B', '放射物理實驗(2)', 1, '2', '下'),
  ('RS2300', '應用數學(1)', 3, '2', '上'),
  ('RS2110', '輻射安全', 2, '2', '下'),
  ('RS2000', '解剖學', 2, '2', '下'),
  ('RS2003', '解剖學實驗', 1, '2', '下'),
  ('RS3002', '放射診斷原理與技術學(1)', 2, '3', '上'),
  ('RS3003', '放射診斷原理與技術學(2)', 2, '3', '下'),
  ('RS3005', '放射診斷原理與技術學實驗', 1, '3', '下'),
  ('RS3008', '核子醫學原理與技術學(1)', 2, '3', '上'),
  ('RS3009', '核子醫學原理與技術學(2)', 2, '3', '下'),
  ('RS3013', '核子醫學原理與技術學實驗', 1, '3', '下');

DELETE FROM course_offerings
WHERE source_document_id = 951 AND department_id = 20 AND applicable_entry_year = 112 AND requirement = 'required'
  AND course_id IN (
    SELECT id FROM courses
    WHERE name IN (
      '普通物理學(1)(2)(含實驗(1)(2))', '普通化學(1)(2)(含實驗(1)(2))', '普通生物學(1)(2) (含實驗(1)(2))',
      '放射物理學(1)(2)(含實驗(1)(2))', '應用數學(I)', '輻射安全學', '解剖學(含實驗)',
      '放射診斷原理與技術學(1)(含實驗)', '放射診斷原理與技術學(2)(含實驗)',
      '核子醫學原理與技術學(1)(含實驗)', '核子醫學原理與技術學(2)(含實驗)'
    )
  );

INSERT OR IGNORE INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT code, name, credits, 'department', '醫學影像暨放射科學系', '必修'
FROM radiology_112_required;

INSERT OR IGNORE INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, applicable_entry_year, semester,
  grade_year, credits, requirement, category, raw_text
)
SELECT c.id, curriculum.department_id, curriculum.id, curriculum.source_document_id,
       curriculum.applicable_entry_year, r.semester, r.grade_year, r.credits, 'required', '必修', r.code || ' ' || r.name
FROM radiology_112_required r
JOIN courses c ON c.course_code = r.code AND c.name = r.name
  AND c.provider_unit_type = 'department' AND c.provider_name = '醫學影像暨放射科學系'
JOIN curricula curriculum ON curriculum.department_id = 20
  AND curriculum.applicable_entry_year = 112 AND curriculum.source_document_id = 951;

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  threshold_value, unit, description, source_document_id
)
SELECT 20, 112, 'external_elective_max', 4, '4', '學分', '他系選修至多採認 4 學分', 951
WHERE NOT EXISTS (
  SELECT 1 FROM program_requirements WHERE department_id = 20 AND applicable_entry_year = 112 AND requirement_type = 'external_elective_max'
);

DROP TABLE radiology_112_required;
COMMIT;
