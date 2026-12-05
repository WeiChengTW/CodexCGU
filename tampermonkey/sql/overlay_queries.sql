-- Read-only queries used by the catalog.cgu.edu.tw booking overlay.
-- Parameters use SQLite's named-parameter syntax.  These statements can be
-- copied into a local SQLite inspection tool. The browser runs the queries
-- in sqlite_rules.js against the database loaded from GitHub Raw.

-- Course catalogue for a department and entry cohort.
SELECT c.course_code AS code,
       c.name,
       o.department_id AS department_id,
       o.applicable_entry_year AS entry_year,
       o.category,
       o.requirement,
       COALESCE(o.credits, c.credits) AS credits,
       o.academic_year,
       o.semester,
       cr.program_name,
       c.provider_unit_type,
       c.provider_name,
       o.notes,
       o.source_document_id
FROM courses AS c
JOIN course_offerings AS o ON o.course_id = c.id
LEFT JOIN curricula AS cr ON cr.id = o.curriculum_id
WHERE (:department_id IS NULL OR o.department_id = :department_id)
  AND (:entry_year IS NULL OR o.applicable_entry_year = :entry_year)
ORDER BY c.name, c.course_code, o.academic_year, o.semester;

-- Graduation-credit totals for a department and entry cohort.
SELECT department_id,
       program_name,
       applicable_entry_year AS entry_year,
       graduation_credits AS total_credits,
       required_credits,
       elective_credits,
       general_education_credits,
       thresholds_json,
       source_document_id
FROM curricula
WHERE department_id = :department_id
  AND (:entry_year IS NULL OR applicable_entry_year = :entry_year)
ORDER BY applicable_entry_year, program_name, source_document_id;

-- Department-specific graduation rules and thresholds.
SELECT department_id,
       curriculum_id,
       applicable_entry_year AS entry_year,
       requirement_type AS key,
       required_credits AS credits,
       threshold_value AS threshold,
       unit,
       description,
       source_document_id
FROM program_requirements
WHERE department_id = :department_id
  AND (:entry_year IS NULL OR applicable_entry_year = :entry_year)
ORDER BY applicable_entry_year, requirement_type, id;

-- General-education rules for the selected academic year.
SELECT academic_year AS entry_year,
       requirement_type AS key,
       required_credits AS credits,
       threshold_value AS threshold,
       description,
       source_document_id
FROM general_requirements
WHERE academic_year = :academic_year
ORDER BY requirement_type, id;

-- Source paths for a displayed rule or course record.
SELECT id,
       path,
       file_name,
       document_kind,
       extraction_status
FROM source_documents
WHERE id = :source_document_id;

-- Source-backed required department courses for one exact cohort.
SELECT c.course_code AS code,
       c.name,
       COALESCE(o.credits, c.credits) AS credits,
       o.category,
       o.grade_year,
       o.semester,
       o.notes,
       o.source_document_id
FROM course_offerings AS o
JOIN courses AS c ON c.id = o.course_id
WHERE c.provider_unit_type = 'department'
  AND o.requirement = 'required'
  AND o.department_id = :department_id
  AND o.applicable_entry_year = :entry_year
ORDER BY c.name, c.course_code, o.category, o.id;

-- Cohort-specific honours-program gates and substitution text.
SELECT h.academic_year AS entry_year,
       h.program_name,
       r.requirement_type AS key,
       r.required_credits AS credits,
       r.threshold_value AS threshold,
       r.description,
       h.source_document_id
FROM honors_programs AS h
JOIN honors_requirements AS r ON r.honors_program_id = h.id
WHERE h.academic_year = :entry_year
ORDER BY r.id;

-- Honours courses with explicit replacement/credit notes.
SELECT h.academic_year AS entry_year,
       c.name,
       COALESCE(o.credits, c.credits) AS course_credits,
       o.requirement,
       o.category,
       o.notes,
       o.source_document_id
FROM honors_programs AS h
JOIN course_offerings AS o ON o.academic_year = h.academic_year
                          AND o.source_document_id = h.source_document_id
JOIN courses AS c ON c.id = o.course_id
WHERE c.provider_unit_type = 'honors'
  AND h.academic_year = :entry_year
  AND (o.notes LIKE '%抵修%' OR o.notes LIKE '%抵免%' OR o.notes LIKE '%抵通識%')
ORDER BY o.id;

-- Optional department study-program course rows.  The category is the
-- source's cohort-specific programme label and must stay attached to the
-- course.  The query does not add course credits into graduation totals.
SELECT o.department_id,
       o.applicable_entry_year AS entry_year,
       o.category AS study_program,
       c.course_code AS code,
       c.name,
       COALESCE(o.credits, c.credits) AS credits,
       o.requirement,
       o.grade_year,
       o.semester,
       o.notes,
       o.source_document_id
FROM course_offerings AS o
JOIN courses AS c ON c.id = o.course_id
WHERE o.department_id = :department_id
  AND o.applicable_entry_year = :entry_year
  AND o.category IN (
      '先進製程設計學程必修', '先進製程設計學程必選', '電子智慧學程',
      '智慧通訊與IoT系統應用技術學程', '生技產業專業學程',
      '臨床試驗專業學程', '生醫研究專業學程', '全英生資專業學程'
  )
ORDER BY o.category, c.name, c.course_code, o.id;
