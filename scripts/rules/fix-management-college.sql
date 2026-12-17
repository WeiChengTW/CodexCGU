-- 管理學院（工商 8、工設 9、數金 10、資管 11、醫管 12）112–115 入學必選修規則補齊與修正（冪等）。
-- 來源：CodexCGU 原始簡章 PDF（source_documents 421-424, 485-487, 512/514/516/518, 555/558/561/563, 659-662）。
-- 注意：工設 112 (481) 與 113 (483) 為掃描圖片無文字層、工設 115 無科目表 PDF，皆保留不臆測。

BEGIN;

-- =========================================================================
-- 1. 工商管理學系 (department_id = 8, doc 421-424)
--    補齊 112-115 體育必修(0學分)、112-113 深耕學園(0學分)，並修正「管共院構」錯字。
-- =========================================================================
UPDATE course_offerings
SET category = '管院共構 必修'
WHERE department_id = 8 AND category = '管共院構 必修';

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'physical_education', 0,
       '學分', '大一、大二須完成體育必修，課程為 0 學分。', s.id
FROM source_documents s
WHERE s.department_id = 8 AND s.id IN (421, 422, 423, 424)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'physical_education'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'deep_cultivation', 0,
       '學分', '須完成深耕學園必修，課程為 0 學分。', s.id
FROM source_documents s
WHERE s.department_id = 8 AND s.id IN (421, 422)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'deep_cultivation'
  );

-- =========================================================================
-- 2. 工業設計學系 (department_id = 9, 114 doc 485 中文版為主)
--    原 114 中文版備註：必修 63 + 管院共構必修 3 (= 66) + 選修 38 + 通識 25 - AI抵免 1 = 128；
--    系選修至少 18、他系至多承認 20（通識至多 4）、大三主軸必修四選二（上/下各二選一）、體育 0 學分。
--    清除 114 重複英文版 (486) 與歷年抵修清單 (482, 484, 487) 混入課表之 unknown 雜訊。
-- =========================================================================
DELETE FROM course_offerings
WHERE department_id = 9 AND source_document_id IN (482, 484, 486, 487);

DELETE FROM curricula
WHERE department_id = 9 AND source_document_id = 486;

UPDATE curricula
SET required_credits = 66,
    elective_credits = 38
WHERE department_id = 9 AND source_document_id = 485;

UPDATE program_requirements
SET required_credits = 66
WHERE department_id = 9 AND source_document_id = 485 AND requirement_type = 'required_credits';

UPDATE course_offerings
SET category = '主軸必修(36) 二選一'
WHERE department_id = 9 AND source_document_id = 485
  AND category = '主軸必修(36)' AND grade_year = '3';

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'elective_credits', 38,
       '學分', '系選修學分', s.id
FROM source_documents s
WHERE s.department_id = 9 AND s.id = 485
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'elective_credits'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  threshold_value, unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'general_course_waiver', 1,
       '人工智慧語言與產業應用→人工智慧概論', '學分',
       '管院共構必修「人工智慧語言與產業應用」逕為抵免多元-運算思維領域「人工智慧概論」1學分', s.id
FROM source_documents s
WHERE s.department_id = 9 AND s.id = 485
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'general_course_waiver'
      AND p.threshold_value = '人工智慧語言與產業應用→人工智慧概論'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'own_elective_min', 18,
       '學分', '系選修至少 18 學分，選修課程得跨年級選課。', s.id
FROM source_documents s
WHERE s.department_id = 9 AND s.id = 485
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'own_elective_min'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'external_elective_max', 20,
       '學分', '選修他系課程至多承認 20 學分（通識課程至多承認 4 學分；體育選修及全民國防教育軍事訓練選修課程不予列入）。', s.id
FROM source_documents s
WHERE s.department_id = 9 AND s.id = 485
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'external_elective_max'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'physical_education', 0,
       '學分', '大一、大二須完成體育必修，課程為 0 學分。', s.id
FROM source_documents s
WHERE s.department_id = 9 AND s.id = 485
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'physical_education'
  );

-- =========================================================================
-- 3. 數位金融科技學系 (department_id = 10, doc 512, 514, 516, 518)
--    依 112-115 原 PDF 備註補齊：general_course_waiver(1)、own_elective_min(20)、
--    external_elective_max(12/12/16/16)、physical_education(0)、112-113 deep_cultivation(0)。
-- =========================================================================
INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  threshold_value, unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'general_course_waiver', 1,
       '人工智慧語言與產業應用→人工智慧概論', '學分',
       '管院共構必修「人工智慧語言與產業應用」逕為抵免多元-運算思維領域「人工智慧概論」1學分', s.id
FROM source_documents s
WHERE s.department_id = 10 AND s.id IN (512, 514, 516, 518)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'general_course_waiver'
      AND p.threshold_value = '人工智慧語言與產業應用→人工智慧概論'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'own_elective_min', 20,
       '學分', '系選修至少 20 學分；管院共構選修課程「平台策略」得認列為系選修學分。', s.id
FROM source_documents s
WHERE s.department_id = 10 AND s.id IN (512, 514, 516, 518)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'own_elective_min'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'external_elective_max',
       CASE WHEN s.applicable_entry_year <= 113 THEN 12 ELSE 16 END,
       '學分', '選修他系課程採認上限（通識課程、體育及全民國防教育軍事訓練選修課程不予列入）。', s.id
FROM source_documents s
WHERE s.department_id = 10 AND s.id IN (512, 514, 516, 518)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'external_elective_max'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'physical_education', 0,
       '學分', '大一、大二須完成體育必修，課程為 0 學分。', s.id
FROM source_documents s
WHERE s.department_id = 10 AND s.id IN (512, 514, 516, 518)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'physical_education'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'deep_cultivation', 0,
       '學分', '須完成深耕學園必修，課程為 0 學分。', s.id
FROM source_documents s
WHERE s.department_id = 10 AND s.id IN (512, 514)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'deep_cultivation'
  );

-- =========================================================================
-- 4. 資訊管理學系 (department_id = 11, doc 555, 558, 561, 563)
--    依 112-115 原 PDF 備註補齊：own_elective_min(27/27/31/31)、external_elective_max(12)、
--    physical_education(0)、112-113 deep_cultivation(0)。
-- =========================================================================
INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'own_elective_min',
       CASE WHEN s.applicable_entry_year <= 113 THEN 27 ELSE 31 END,
       '學分', '系選修最低學分門檻（資管所開設之選修課程得列入本系選修學分）。', s.id
FROM source_documents s
WHERE s.department_id = 11 AND s.id IN (555, 558, 561, 563)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'own_elective_min'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'external_elective_max', 12,
       '學分', '另選修他系課程至多承認 12 學分（通識課程、體育及全民國防教育軍事訓練選修課程不予列入）。', s.id
FROM source_documents s
WHERE s.department_id = 11 AND s.id IN (555, 558, 561, 563)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'external_elective_max'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'physical_education', 0,
       '學分', '大一、大二須完成體育必修，課程為 0 學分。', s.id
FROM source_documents s
WHERE s.department_id = 11 AND s.id IN (555, 558, 561, 563)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'physical_education'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'deep_cultivation', 0,
       '學分', '須完成深耕學園必修，課程為 0 學分。', s.id
FROM source_documents s
WHERE s.department_id = 11 AND s.id IN (555, 558)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'deep_cultivation'
  );

-- =========================================================================
-- 5. 醫務管理學系 (department_id = 12, doc 659-662)
--    112-113：系必修 63 + 管院共構 12 = 75，選修 25（系選修至少 18、他系至多 7），通識 29 - AI抵免 1 = 28；總計 128。
--    114-115：系必修 55 + 管院共構 12 = 67，選修 37（系選修至少 26、他系至多 11），通識 25 - AI抵免 1 = 24；總計 128。
--    補齊體育(0)、112-113 深耕學園(0)。
-- =========================================================================
UPDATE curricula
SET required_credits = CASE WHEN applicable_entry_year <= 113 THEN 75 ELSE 67 END,
    elective_credits = CASE WHEN applicable_entry_year <= 113 THEN 25 ELSE 37 END
WHERE department_id = 12 AND source_document_id IN (659, 660, 661, 662);

UPDATE program_requirements
SET required_credits = CASE WHEN applicable_entry_year <= 113 THEN 75 ELSE 67 END
WHERE department_id = 12 AND source_document_id IN (659, 660, 661, 662)
  AND requirement_type = 'required_credits';

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'elective_credits',
       CASE WHEN s.applicable_entry_year <= 113 THEN 25 ELSE 37 END,
       '學分', '選修學分', s.id
FROM source_documents s
WHERE s.department_id = 12 AND s.id IN (659, 660, 661, 662)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'elective_credits'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  threshold_value, unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'general_course_waiver', 1,
       '人工智慧語言與產業應用→人工智慧概論', '學分',
       '管院共構必修「人工智慧語言與產業應用」逕為抵免多元-運算思維領域「人工智慧概論」1學分', s.id
FROM source_documents s
WHERE s.department_id = 12 AND s.id IN (659, 660, 661, 662)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'general_course_waiver'
      AND p.threshold_value = '人工智慧語言與產業應用→人工智慧概論'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'own_elective_min',
       CASE WHEN s.applicable_entry_year <= 113 THEN 18 ELSE 26 END,
       '學分', '系選修最低學分（含系管理四選二課程至少 6 學分）。', s.id
FROM source_documents s
WHERE s.department_id = 12 AND s.id IN (659, 660, 661, 662)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'own_elective_min'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'external_elective_max',
       CASE WHEN s.applicable_entry_year <= 113 THEN 7 ELSE 11 END,
       '學分', '選修他系至多承認學分（通識課程至多承認 4 學分；體育選修及全民國防教育軍事訓練選修課程不予列入）。', s.id
FROM source_documents s
WHERE s.department_id = 12 AND s.id IN (659, 660, 661, 662)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'external_elective_max'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'physical_education', 0,
       '學分', '大一、大二須完成體育必修，課程為 0 學分。', s.id
FROM source_documents s
WHERE s.department_id = 12 AND s.id IN (659, 660, 661, 662)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'physical_education'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits,
  unit, description, source_document_id
)
SELECT s.department_id, s.applicable_entry_year, 'deep_cultivation', 0,
       '學分', '須完成深耕學園必修，課程為 0 學分。', s.id
FROM source_documents s
WHERE s.department_id = 12 AND s.id IN (659, 660)
  AND NOT EXISTS (
    SELECT 1 FROM program_requirements p
    WHERE p.department_id = s.department_id
      AND p.applicable_entry_year = s.applicable_entry_year
      AND p.requirement_type = 'deep_cultivation'
  );

COMMIT;
