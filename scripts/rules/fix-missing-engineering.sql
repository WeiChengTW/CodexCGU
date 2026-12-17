-- Wave 6: Engineering College & AI 115 missing/scanned curriculum & rule fixes
-- Sources (visually verified at 250-500 DPI PNG):
--   - 機械(2) Y115: https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/6f6b35db-e4bd-4207-a99a-06a66927cdf3?subjectId=78881
--   - 電子(5) Y112: doc_id=210 (3-page scanned PDF), Y113: doc_id=211 (3-page scanned PDF)
--   - 電子(5) Y115: https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/1276e9f0-d138-4d6f-b77b-2a895c12652d?subjectId=78881
--   - 電子(5) Y114: C:\Users\chang\Downloads\電子系(修正).pdf (113學年度第4次教務會議通過, 2025.04.30)
--   - 電機(6) Y112 (doc_id=326), Y113 (doc_id=327), Y114 (doc_id=328), Y115 (doc_id=329 + English conflict confirmed in freshman PDF)
--   - AI(7) Y115: doc_id=359 + freshman official PDF (external_elective_max=10, own_elective_min=33, science 3-choose-1 & missing electives)
-- Idempotent: safe to run multiple times.

BEGIN;

-- =====================================================================
-- 1. 電子工程學系 (department_id = 5)
-- =====================================================================

-- 1.1 清理 null-year 空殼 curricula (doc 256, 257) 與 doc 283 錯割的 3 筆課程雜訊
DELETE FROM curricula WHERE department_id = 5 AND source_document_id IN (256, 257);
DELETE FROM course_offerings WHERE department_id = 5 AND source_document_id = 283;
DELETE FROM courses WHERE id IN (348, 349, 350) AND provider_name = '電子工程學系' AND NOT EXISTS (SELECT 1 FROM course_offerings WHERE course_id = courses.id);

-- 1.2 標記 112 (doc 210)、113 (doc 211) 為 vision_verified，並登錄官網 115 PDF
UPDATE source_documents SET extraction_status = 'vision_verified', extraction_error = NULL WHERE department_id = 5 AND id IN (210, 211);
INSERT OR IGNORE INTO source_documents (
  path, file_name, document_kind, department_id, applicable_entry_year,
  academic_year, semester, sha256, byte_size, extracted_text, extraction_status, extraction_error
) VALUES (
  'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/1276e9f0-d138-4d6f-b77b-2a895c12652d?subjectId=78881',
  '115學年度電子工程學系大學部必選修科目表.pdf',
  'department_curriculum', 5, 115, NULL, NULL,
  '3ef111cfbc26cb0a6e87b86b4687bb939e75dead34b827864c070db9af2255e1',
  483925, NULL, 'vision_verified', NULL
), (
  '工程學院/電子工程學系/電子系(修正).pdf',
  '電子系(修正).pdf',
  'department_curriculum', 5, 114, NULL, NULL,
  'fa388a28a497daa49e0147412189a09d4298e03389867489c749a935b74ee0d8',
  512186, NULL, 'vision_verified', NULL
);

-- 1.3 建立 / 更新 112 (doc 210), 113 (doc 211), 114 (補交修正版PDF), 115 (官網 doc) curricula
UPDATE curricula
SET graduation_credits = 129.0, required_credits = 69.0, elective_credits = 31.0, general_education_credits = 29.0,
    notes = '112學年度視覺判讀補齊（常規學制）：必修69、選修31（系選修至少24含四大領域選二各9學分及1門選修實驗課、他系至多7）、通識29；另有暑期學制選項'
WHERE department_id = 5 AND applicable_entry_year = 112 AND source_document_id = 210;

UPDATE curricula
SET graduation_credits = 129.0, required_credits = 69.0, elective_credits = 31.0, general_education_credits = 29.0,
    notes = '113學年度視覺判讀補齊（常規學制）：必修69、選修31（系選修至少24含四大領域選二各9學分及1門選修實驗課、他系至多7）、通識29；另有暑期學制選項'
WHERE department_id = 5 AND applicable_entry_year = 113 AND source_document_id = 211;

INSERT INTO curricula (
  department_id, program_name, applicable_entry_year, source_document_id,
  graduation_credits, required_credits, elective_credits, general_education_credits, thresholds_json, notes
)
SELECT 5, '大學部', 114, s.id, 129.0, 69.0, 35.0, 25.0, '{}',
       '114學年度正式必選修科目表（113學年第4次教務會議通過）視覺判讀補齊：必修69、選修35（系選修至少24含四大領域選二各9學分及1門選修實驗課、他系至多11）、通識25'
FROM source_documents s
WHERE s.department_id = 5 AND s.applicable_entry_year = 114
  AND s.path = '工程學院/電子工程學系/電子系(修正).pdf'
  AND NOT EXISTS (
    SELECT 1 FROM curricula c WHERE c.department_id = 5 AND c.program_name = '大學部' AND c.applicable_entry_year = 114 AND c.source_document_id = s.id
  );

INSERT INTO curricula (
  department_id, program_name, applicable_entry_year, source_document_id,
  graduation_credits, required_credits, elective_credits, general_education_credits, thresholds_json, notes
)
SELECT 5, '大學部', 115, s.id, 129.0, 69.0, 35.0, 25.0, '{}',
       '115學年度官網PDF視覺判讀補齊：必修69、選修35（系選修至少24含四大領域選二各9學分及1門選修實驗課、他系至多11）、通識25'
FROM source_documents s
WHERE s.department_id = 5 AND s.applicable_entry_year = 115
  AND s.path = 'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/1276e9f0-d138-4d6f-b77b-2a895c12652d?subjectId=78881'
  AND NOT EXISTS (
    SELECT 1 FROM curricula c WHERE c.department_id = 5 AND c.program_name = '大學部' AND c.applicable_entry_year = 115 AND c.source_document_id = s.id
  );

-- 1.4 補齊電子工程學系 courses
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微積分(1)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微積分(1)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微積分(2)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微積分(2)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學(1)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學(1)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學(2)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學(2)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學實驗(1)', 1.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學實驗(1)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學實驗(2)', 1.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學實驗(2)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通化學', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通化學' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通化學實驗', 1.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通化學實驗' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '計算機概論', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '計算機概論' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '邏輯設計', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '邏輯設計' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電路學(1)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電路學(1)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '工程數學(線性代數)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '工程數學(線性代數)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '程式設計', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '程式設計' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電路學(2)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電路學(2)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子學(1)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子學(1)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子學(2)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子學(2)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子電路實驗(1)', 1.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子電路實驗(1)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子電路實驗(2)', 1.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子電路實驗(2)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '工程數學(微分方程)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '工程數學(微分方程)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '近代物理', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '近代物理' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子工程概論', 1.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子工程概論' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '半導體元件物理導論', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '半導體元件物理導論' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電磁學(1)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電磁學(1)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電磁學(2)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電磁學(2)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子學(3)', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子學(3)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '超大型積體電路設計導論', 3.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '超大型積體電路設計導論' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子電路實驗(3)', 1.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子電路實驗(3)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '專題研究(1)', 1.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '專題研究(1)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '專題研究(2)', 1.0, 'department', '電子工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '專題研究(2)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '英語口說與報告(1)', 2.0, 'department', '電子工程學系', '選修 院共構課程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '英語口說與報告(1)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '英語口說與報告(2)', 2.0, 'department', '電子工程學系', '選修 院共構課程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '英語口說與報告(2)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子學(1)演練(1)', 1.0, 'department', '電子工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子學(1)演練(1)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '海外研習', 1.0, 'department', '電子工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '海外研習' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '校外實習', 4.0, 'department', '電子工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '校外實習' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '企業實習(1)', 6.0, 'department', '電子工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '企業實習(1)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '企業實習(2)', 6.0, 'department', '電子工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '企業實習(2)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '創意生醫感測電子實驗', 3.0, 'department', '電子工程學系', '電子智慧學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '創意生醫感測電子實驗' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, 'FPGA實作', 3.0, 'department', '電子工程學系', '電子智慧學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = 'FPGA實作' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '印刷電路板之系統整合設計暨實作', 3.0, 'department', '電子工程學系', '電子智慧學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '印刷電路板之系統整合設計暨實作' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '嵌入式系統設計與實作', 4.0, 'department', '電子工程學系', '電子智慧學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '嵌入式系統設計與實作' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '類比積體電路實作', 3.0, 'department', '電子工程學系', '電子智慧學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '類比積體電路實作' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '跨領域實務專題', 3.0, 'department', '電子工程學系', '電子智慧學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '跨領域實務專題' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '訊號與系統', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '訊號與系統' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '向量分析與複變函數', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '向量分析與複變函數' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '通訊原理', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '通訊原理' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數值方法', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數值方法' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '通訊電子學', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '通訊電子學' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '通訊設計實驗', 1.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '通訊設計實驗' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位通訊', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位通訊' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '工程數學(機率與統計)', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '工程數學(機率與統計)' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電波工程實驗', 1.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電波工程實驗' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '通訊積體電路設計', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '通訊積體電路設計' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '被動微波電路設計', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '被動微波電路設計' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '元件量測與可靠性', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '元件量測與可靠性' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電波工程', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電波工程' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '光纖通訊', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '光纖通訊' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '高頻電路設計', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '高頻電路設計' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微波濾波器設計', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微波濾波器設計' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '醫療電子臨床導入', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '醫療電子臨床導入' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '生醫植入晶片系統專題', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '生醫植入晶片系統專題' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '天線', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '天線' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位通信積體電路設計', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位通信積體電路設計' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位積體電路設計', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位積體電路設計' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '資料結構', 3.0, 'department', '電子工程學系', '人工智慧與晶片系統領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '資料結構' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位系統設計', 3.0, 'department', '電子工程學系', '人工智慧與晶片系統領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位系統設計' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位系統設計實驗', 1.0, 'department', '電子工程學系', '人工智慧與晶片系統領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位系統設計實驗' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '計算機組織', 3.0, 'department', '電子工程學系', '人工智慧與晶片系統領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '計算機組織' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微處理機', 3.0, 'department', '電子工程學系', '人工智慧與晶片系統領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微處理機' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位訊號處理', 3.0, 'department', '電子工程學系', '人工智慧與晶片系統領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位訊號處理' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '積體電路設計實驗', 1.0, 'department', '電子工程學系', '人工智慧與晶片系統領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '積體電路設計實驗' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微處理機實驗', 1.0, 'department', '電子工程學系', '人工智慧與晶片系統領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微處理機實驗' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '類比積體電路', 3.0, 'department', '電子工程學系', '人工智慧與晶片系統領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '類比積體電路' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '生醫電子學', 3.0, 'department', '電子工程學系', '人工智慧與晶片系統領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '生醫電子學' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, 'DIP設計概論', 3.0, 'department', '電子工程學系', '人工智慧與晶片系統領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = 'DIP設計概論' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '材料科學導論', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '材料科學導論' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '固態物理導論', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '固態物理導論' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '材料結構與特性', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '材料結構與特性' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '光電材料', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '光電材料' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '半導體實驗', 1.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '半導體實驗' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '半導體製程', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '半導體製程' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '半導體元件設計', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '半導體元件設計' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電路板基礎工程', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電路板基礎工程' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '量子物理', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '量子物理' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '材料分析', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '材料分析' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '奈米材料與元件', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '奈米材料與元件' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '非揮發性記憶體元件與製程', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '非揮發性記憶體元件與製程' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '液晶顯示器薄膜製程技術', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '液晶顯示器薄膜製程技術' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微機電元件與系統', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微機電元件與系統' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '太陽能晶片與系統專題', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '太陽能晶片與系統專題' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '半導體製造科技', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '半導體製造科技' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '半導體元件製造與發展實務', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '半導體元件製造與發展實務' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '半導體元件物理及特性', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '半導體元件物理及特性' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '專案實習', 4.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '專案實習' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '光電實驗', 1.0, 'department', '電子工程學系', '綠能照明領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '光電實驗' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '光學', 3.0, 'department', '電子工程學系', '綠能照明領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '光學' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '基礎群論', 3.0, 'department', '電子工程學系', '綠能照明領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '基礎群論' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '雷射物理', 3.0, 'department', '電子工程學系', '綠能照明領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '雷射物理' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微波積體電路設計', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微波積體電路設計' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '新進半導體設備', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '新進半導體設備' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '半導體量測', 3.0, 'department', '電子工程學系', '奈米材料製程領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '半導體量測' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '先進半導體設備', 3.0, 'department', '電子工程學系', '高頻通訊電子領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '先進半導體設備' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '幾何光學', 3.0, 'department', '電子工程學系', '綠能照明領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '幾何光學' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '光電工程概論', 3.0, 'department', '電子工程學系', '綠能照明領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '光電工程概論' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '干涉光學', 3.0, 'department', '電子工程學系', '綠能照明領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '干涉光學' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '顯示器原理與應用', 3.0, 'department', '電子工程學系', '綠能照明領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '顯示器原理與應用' AND provider_name = '電子工程學系' AND provider_unit_type = 'department'
);

-- 1.5 補齊電子 112 (doc 210)、113 (doc 211)、114 (修正版PDF)、115 (官網 doc) course_offerings
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通化學 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通化學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通化學 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通化學實驗 | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通化學實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通化學實驗 | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 計算機概論 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 計算機概論 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 邏輯設計 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '邏輯設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 邏輯設計 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(1) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(1) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(線性代數) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(線性代數)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(線性代數) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 程式設計 | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 程式設計 | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(2) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(2) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(1) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(1) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(2) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(2) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(1) | 1.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(1) | 1.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(2) | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(2) | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(微分方程)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 近代物理 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '近代物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 近代物理 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子工程概論 | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子工程概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子工程概論 | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 半導體元件物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 半導體元件物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電磁學(1) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電磁學(1) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電磁學(2) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電磁學(2) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(3) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(3) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 超大型積體電路設計導論 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '超大型積體電路設計導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 超大型積體電路設計導論 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(3) | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(3) | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 專題研究(1) | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 專題研究(1) | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 專題研究(2) | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 專題研究(2) | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 2.0, 'elective', '選修 院共構課程', NULL, '選修 院共構課程 | 英語口說與報告(1) | 2.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 院共構課程 | 英語口說與報告(1) | 2.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 2.0, 'elective', '選修 院共構課程', NULL, '選修 院共構課程 | 英語口說與報告(2) | 2.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 院共構課程 | 英語口說與報告(2) | 2.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '2', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 電子學(1)演練(1) | 1.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(1)演練(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 電子學(1)演練(1) | 1.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 4.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 校外實習 | 4.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '校外實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 校外實習 | 4.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 6.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 企業實習(1) | 6.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '企業實習(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 企業實習(1) | 6.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 6.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 企業實習(2) | 6.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '企業實習(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 企業實習(2) | 6.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '1', 3.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | 創意生醫感測電子實驗 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '創意生醫感測電子實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | 創意生醫感測電子實驗 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '1', 3.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | FPGA實作 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = 'FPGA實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | FPGA實作 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '2', 3.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板之系統整合設計暨實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '3', 4.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | 嵌入式系統設計與實作 | 4.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統設計與實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | 嵌入式系統設計與實作 | 4.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '3', 3.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | 類比積體電路實作 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | 類比積體電路實作 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '3', 3.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | 跨領域實務專題 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '跨領域實務專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | 跨領域實務專題 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 訊號與系統 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '訊號與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 訊號與系統 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板之系統整合設計暨實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊原理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊原理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊原理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊電子學 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊電子學 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊設計實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊設計實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數位通訊 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位通訊 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 電波工程實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 電波工程實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 類比積體電路實作 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 類比積體電路實作 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 被動微波電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '被動微波電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 被動微波電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 電波工程 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 電波工程 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 光纖通訊 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光纖通訊'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 光纖通訊 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 高頻電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '高頻電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 高頻電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 微波濾波器設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微波濾波器設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 微波濾波器設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 醫療電子臨床導入 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 醫療電子臨床導入 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 生醫植入晶片系統專題 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '生醫植入晶片系統專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 生醫植入晶片系統專題 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 天線 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '天線'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 天線 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數位通信積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通信積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位通信積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數位積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '1', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '創意生醫感測電子實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '1', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | FPGA實作 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = 'FPGA實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | FPGA實作 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 資料結構 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '資料結構'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 資料結構 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位系統設計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位系統設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位系統設計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位系統設計實驗 | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位系統設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位系統設計實驗 | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 計算機組織 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機組織'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 計算機組織 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 訊號與系統 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '訊號與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 訊號與系統 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板之系統整合設計暨實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 微處理機 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 微處理機 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 通訊原理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊原理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 通訊原理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位訊號處理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位訊號處理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 積體電路設計實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '積體電路設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 積體電路設計實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 微處理機實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 微處理機實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 電波工程實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 電波工程實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '3', 4.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 嵌入式系統設計與實作 | 4.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統設計與實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 嵌入式系統設計與實作 | 4.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 類比積體電路實作 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 類比積體電路實作 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 類比積體電路 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 類比積體電路 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 通訊積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 通訊積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 生醫電子學 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '生醫電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 生醫電子學 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | DIP設計概論 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = 'DIP設計概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | DIP設計概論 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 醫療電子臨床導入 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 醫療電子臨床導入 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位通信積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通信積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位通信積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '暑', '1', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '創意生醫感測電子實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 材料科學導論 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料科學導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料科學導論 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 固態物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '固態物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 固態物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 材料結構與特性 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料結構與特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料結構與特性 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 光電材料 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電材料'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 光電材料 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 1.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體製程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體製程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體元件設計 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件設計 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 電路板基礎工程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路板基礎工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 電路板基礎工程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 量子物理 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '量子物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 量子物理 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 材料分析 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料分析'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料分析 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 奈米材料與元件 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '奈米材料與元件'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 奈米材料與元件 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 非揮發性記憶體元件與製程 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '非揮發性記憶體元件與製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 非揮發性記憶體元件與製程 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 液晶顯示器薄膜製程技術 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '液晶顯示器薄膜製程技術'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 液晶顯示器薄膜製程技術 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 醫療電子臨床導入 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 醫療電子臨床導入 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 微機電元件與系統 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微機電元件與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 微機電元件與系統 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 太陽能晶片與系統專題 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '太陽能晶片與系統專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 太陽能晶片與系統專題 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體製造科技 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製造科技'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體製造科技 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體元件製造與發展實務 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件製造與發展實務'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件製造與發展實務 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體元件物理及特性 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理及特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件物理及特性 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 4.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 專案實習 | 4.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專案實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 專案實習 | 4.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 材料科學導論 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料科學導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料科學導論 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 固態物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '固態物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 固態物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 材料結構與特性 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料結構與特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料結構與特性 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 光電材料 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電材料'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光電材料 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體製程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體製程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '3', 1.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體實驗 | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體實驗 | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 電路板基礎工程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路板基礎工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 電路板基礎工程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 1.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 光電實驗 | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光電實驗 | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 量子物理 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '量子物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 量子物理 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 光學 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光學 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 基礎群論 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '基礎群論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 基礎群論 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 材料分析 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料分析'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料分析 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 雷射物理 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '雷射物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 雷射物理 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 醫療電子臨床導入 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 醫療電子臨床導入 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 太陽能晶片與系統專題 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '太陽能晶片與系統專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 太陽能晶片與系統專題 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體製造科技 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製造科技'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體製造科技 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體元件製造與發展實務 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件製造與發展實務'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體元件製造與發展實務 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體元件物理及特性 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理及特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體元件物理及特性 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 112, '下', '4', 4.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 專案實習 | 4.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 210
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專案實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 專案實習 | 4.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通化學 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通化學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通化學 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通化學實驗 | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通化學實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通化學實驗 | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 計算機概論 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 計算機概論 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 邏輯設計 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '邏輯設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 邏輯設計 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(1) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(1) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(線性代數) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(線性代數)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(線性代數) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 程式設計 | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 程式設計 | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(2) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(2) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(1) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(1) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(2) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(2) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(1) | 1.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(1) | 1.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(2) | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(2) | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(微分方程)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 近代物理 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '近代物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 近代物理 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子工程概論 | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子工程概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子工程概論 | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 半導體元件物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 半導體元件物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電磁學(1) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電磁學(1) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電磁學(2) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電磁學(2) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(3) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(3) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 超大型積體電路設計導論 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '超大型積體電路設計導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 超大型積體電路設計導論 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(3) | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(3) | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 專題研究(1) | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 專題研究(1) | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 專題研究(2) | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 專題研究(2) | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 2.0, 'elective', '選修 院共構課程', NULL, '選修 院共構課程 | 英語口說與報告(1) | 2.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 院共構課程 | 英語口說與報告(1) | 2.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 2.0, 'elective', '選修 院共構課程', NULL, '選修 院共構課程 | 英語口說與報告(2) | 2.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 院共構課程 | 英語口說與報告(2) | 2.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '2', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 電子學(1)演練(1) | 1.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(1)演練(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 電子學(1)演練(1) | 1.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 4.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 校外實習 | 4.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '校外實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 校外實習 | 4.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 6.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 企業實習(1) | 6.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '企業實習(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 企業實習(1) | 6.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 6.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 企業實習(2) | 6.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '企業實習(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 企業實習(2) | 6.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '1', 3.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | 創意生醫感測電子實驗 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '創意生醫感測電子實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | 創意生醫感測電子實驗 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '1', 3.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | FPGA實作 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = 'FPGA實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | FPGA實作 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '2', 3.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板之系統整合設計暨實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '3', 4.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | 嵌入式系統設計與實作 | 4.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統設計與實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | 嵌入式系統設計與實作 | 4.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '3', 3.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | 類比積體電路實作 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | 類比積體電路實作 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '3', 3.0, 'elective', '電子智慧學程', NULL, '電子智慧學程 | 跨領域實務專題 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '跨領域實務專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電子智慧學程 | 跨領域實務專題 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 訊號與系統 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '訊號與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 訊號與系統 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板之系統整合設計暨實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊原理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊原理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊原理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊電子學 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊電子學 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊設計實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊設計實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數位通訊 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位通訊 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 電波工程實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 電波工程實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 類比積體電路實作 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 類比積體電路實作 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 被動微波電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '被動微波電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 被動微波電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 電波工程 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 電波工程 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 光纖通訊 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光纖通訊'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 光纖通訊 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 高頻電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '高頻電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 高頻電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 微波濾波器設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微波濾波器設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 微波濾波器設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 醫療電子臨床導入 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 醫療電子臨床導入 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 生醫植入晶片系統專題 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '生醫植入晶片系統專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 生醫植入晶片系統專題 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 天線 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '天線'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 天線 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數位通信積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通信積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位通信積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數位積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '1', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '創意生醫感測電子實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '1', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | FPGA實作 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = 'FPGA實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | FPGA實作 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 資料結構 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '資料結構'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 資料結構 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位系統設計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位系統設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位系統設計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位系統設計實驗 | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位系統設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位系統設計實驗 | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 計算機組織 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機組織'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 計算機組織 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 訊號與系統 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '訊號與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 訊號與系統 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板之系統整合設計暨實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 微處理機 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 微處理機 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 通訊原理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊原理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 通訊原理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位訊號處理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位訊號處理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 積體電路設計實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '積體電路設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 積體電路設計實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 微處理機實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 微處理機實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 電波工程實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 電波工程實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '3', 4.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 嵌入式系統設計與實作 | 4.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統設計與實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 嵌入式系統設計與實作 | 4.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 類比積體電路實作 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 類比積體電路實作 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 類比積體電路 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 類比積體電路 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 通訊積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 通訊積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 生醫電子學 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '生醫電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 生醫電子學 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | DIP設計概論 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = 'DIP設計概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | DIP設計概論 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 醫療電子臨床導入 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 醫療電子臨床導入 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位通信積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通信積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位通信積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '暑', '1', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '創意生醫感測電子實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 材料科學導論 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料科學導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料科學導論 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 固態物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '固態物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 固態物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 材料結構與特性 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料結構與特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料結構與特性 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 光電材料 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電材料'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 光電材料 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 1.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體製程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體製程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體元件設計 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件設計 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 電路板基礎工程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路板基礎工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 電路板基礎工程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 量子物理 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '量子物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 量子物理 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 材料分析 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料分析'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料分析 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 奈米材料與元件 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '奈米材料與元件'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 奈米材料與元件 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 非揮發性記憶體元件與製程 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '非揮發性記憶體元件與製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 非揮發性記憶體元件與製程 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 液晶顯示器薄膜製程技術 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '液晶顯示器薄膜製程技術'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 液晶顯示器薄膜製程技術 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 醫療電子臨床導入 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 醫療電子臨床導入 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 微機電元件與系統 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微機電元件與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 微機電元件與系統 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 太陽能晶片與系統專題 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '太陽能晶片與系統專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 太陽能晶片與系統專題 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體製造科技 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製造科技'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體製造科技 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體元件製造與發展實務 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件製造與發展實務'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件製造與發展實務 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體元件物理及特性 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理及特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件物理及特性 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 4.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 專案實習 | 4.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專案實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 專案實習 | 4.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 材料科學導論 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料科學導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料科學導論 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 固態物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '固態物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 固態物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 材料結構與特性 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料結構與特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料結構與特性 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 光電材料 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電材料'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光電材料 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體製程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體製程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '3', 1.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體實驗 | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體實驗 | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 電路板基礎工程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路板基礎工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 電路板基礎工程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 1.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 光電實驗 | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光電實驗 | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 量子物理 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '量子物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 量子物理 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 光學 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光學 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 基礎群論 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '基礎群論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 基礎群論 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 材料分析 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料分析'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料分析 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 雷射物理 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '雷射物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 雷射物理 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 醫療電子臨床導入 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 醫療電子臨床導入 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 太陽能晶片與系統專題 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '太陽能晶片與系統專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 太陽能晶片與系統專題 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體製造科技 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製造科技'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體製造科技 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體元件製造與發展實務 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件製造與發展實務'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體元件製造與發展實務 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體元件物理及特性 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理及特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體元件物理及特性 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 113, '下', '4', 4.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 專案實習 | 4.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 211
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專案實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 專案實習 | 4.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通化學 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通化學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通化學 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通化學實驗 | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通化學實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通化學實驗 | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 計算機概論 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 計算機概論 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 邏輯設計 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '邏輯設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 邏輯設計 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(1) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(1) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(線性代數) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(線性代數)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(線性代數) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 程式設計 | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 程式設計 | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(2) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(2) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(1) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(1) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(2) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(2) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(1) | 1.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(1) | 1.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(2) | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(2) | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(微分方程)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 近代物理 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '近代物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 近代物理 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子工程概論 | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子工程概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子工程概論 | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 半導體元件物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 半導體元件物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電磁學(1) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電磁學(1) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電磁學(2) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電磁學(2) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(3) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(3) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 超大型積體電路設計導論 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '超大型積體電路設計導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 超大型積體電路設計導論 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(3) | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(3) | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 專題研究(1) | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 專題研究(1) | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 專題研究(2) | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 專題研究(2) | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 2.0, 'elective', '選修 院共構課程', NULL, '選修 院共構課程 | 英語口說與報告(1) | 2.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 院共構課程 | 英語口說與報告(1) | 2.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 2.0, 'elective', '選修 院共構課程', NULL, '選修 院共構課程 | 英語口說與報告(2) | 2.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 院共構課程 | 英語口說與報告(2) | 2.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '2', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 電子學(1)演練(1) | 1.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(1)演練(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 電子學(1)演練(1) | 1.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 4.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 校外實習 | 4.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '校外實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 校外實習 | 4.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 6.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 企業實習(1) | 6.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '企業實習(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 企業實習(1) | 6.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 6.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 企業實習(2) | 6.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '企業實習(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 企業實習(2) | 6.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 訊號與系統 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '訊號與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 訊號與系統 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '暑', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板之系統整合設計暨實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊原理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊原理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊原理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊電子學 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊電子學 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊設計實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊設計實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數位通訊 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位通訊 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 電波工程實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 電波工程實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '暑', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 類比積體電路實作 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 類比積體電路實作 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 被動微波電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '被動微波電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 被動微波電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 生醫植入晶片系統專題 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '生醫植入晶片系統專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 生醫植入晶片系統專題 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 微波積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微波積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 微波積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 新進半導體設備 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '新進半導體設備'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 新進半導體設備 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 電波工程 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 電波工程 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 光纖通訊 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光纖通訊'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 光纖通訊 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 高頻電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '高頻電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 高頻電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 微波濾波器設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微波濾波器設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 微波濾波器設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 醫療電子臨床導入 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 醫療電子臨床導入 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 天線 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '天線'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 天線 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數位通信積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通信積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位通信積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數位積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '暑', '1', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '創意生醫感測電子實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '暑', '1', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | FPGA實作 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = 'FPGA實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | FPGA實作 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 資料結構 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '資料結構'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 資料結構 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位系統設計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位系統設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位系統設計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位系統設計實驗 | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位系統設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位系統設計實驗 | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 計算機組織 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機組織'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 計算機組織 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 訊號與系統 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '訊號與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 訊號與系統 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '暑', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板之系統整合設計暨實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 微處理機 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 微處理機 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 通訊原理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊原理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 通訊原理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位訊號處理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位訊號處理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 積體電路設計實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '積體電路設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 積體電路設計實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 微處理機實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 微處理機實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 電波工程實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 電波工程實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '暑', '3', 4.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 嵌入式系統設計與實作 | 4.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統設計與實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 嵌入式系統設計與實作 | 4.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '暑', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 類比積體電路實作 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 類比積體電路實作 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 類比積體電路 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 類比積體電路 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 通訊積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 通訊積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 新進半導體設備 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '新進半導體設備'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 新進半導體設備 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 生醫電子學 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '生醫電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 生醫電子學 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | DIP設計概論 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = 'DIP設計概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | DIP設計概論 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 醫療電子臨床導入 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 醫療電子臨床導入 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位通信積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通信積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位通信積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位積體電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位積體電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '暑', '1', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '創意生醫感測電子實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 材料科學導論 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料科學導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料科學導論 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 固態物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '固態物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 固態物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 材料結構與特性 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料結構與特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料結構與特性 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 光電材料 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電材料'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 光電材料 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 1.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體製程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體製程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體元件設計 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件設計 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 電路板基礎工程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路板基礎工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 電路板基礎工程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 量子物理 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '量子物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 量子物理 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 奈米材料與元件 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '奈米材料與元件'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 奈米材料與元件 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 醫療電子臨床導入 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 醫療電子臨床導入 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體量測 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體量測'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體量測 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 新進半導體設備 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '新進半導體設備'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 新進半導體設備 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 非揮發性記憶體元件與製程 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '非揮發性記憶體元件與製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 非揮發性記憶體元件與製程 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 液晶顯示器薄膜製程技術 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '液晶顯示器薄膜製程技術'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 液晶顯示器薄膜製程技術 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 材料分析 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料分析'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料分析 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 微機電元件與系統 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微機電元件與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 微機電元件與系統 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 太陽能晶片與系統專題 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '太陽能晶片與系統專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 太陽能晶片與系統專題 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體製造科技 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製造科技'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體製造科技 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體元件製造與發展實務 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件製造與發展實務'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件製造與發展實務 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體元件物理及特性 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理及特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件物理及特性 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 4.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 專案實習 | 4.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專案實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 專案實習 | 4.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 材料科學導論 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料科學導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料科學導論 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 固態物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '固態物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 固態物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 材料結構與特性 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料結構與特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料結構與特性 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 光電材料 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電材料'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光電材料 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體製程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體製程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '3', 1.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體實驗 | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體實驗 | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 電路板基礎工程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路板基礎工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 電路板基礎工程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 1.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 光電實驗 | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光電實驗 | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 量子物理 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '量子物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 量子物理 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 光學 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光學 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 元件量測與可靠性 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 元件量測與可靠性 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 醫療電子臨床導入 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 醫療電子臨床導入 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 新進半導體設備 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '新進半導體設備'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 新進半導體設備 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 基礎群論 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '基礎群論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 基礎群論 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 材料分析 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料分析'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料分析 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 雷射物理 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '雷射物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 雷射物理 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 太陽能晶片與系統專題 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '太陽能晶片與系統專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 太陽能晶片與系統專題 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體製造科技 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製造科技'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體製造科技 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體元件製造與發展實務 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件製造與發展實務'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體元件製造與發展實務 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體元件物理及特性 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理及特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體元件物理及特性 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 114, '下', '4', 4.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 專案實習 | 4.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 114
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專案實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 專案實習 | 4.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通化學 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通化學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通化學 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通化學實驗 | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通化學實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通化學實驗 | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 計算機概論 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 計算機概論 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 邏輯設計 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '邏輯設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 邏輯設計 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(1) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(1) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(線性代數) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(線性代數)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(線性代數) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 程式設計 | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 程式設計 | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(2) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(2) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(1) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(1) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(2) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(2) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(1) | 1.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(1) | 1.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(2) | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(2) | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(微分方程)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 近代物理 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '近代物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 近代物理 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子工程概論 | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子工程概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子工程概論 | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 半導體元件物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 半導體元件物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電磁學(1) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電磁學(1) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電磁學(2) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電磁學(2) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(3) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(3) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 超大型積體電路設計導論 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '超大型積體電路設計導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 超大型積體電路設計導論 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子電路實驗(3) | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路實驗(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子電路實驗(3) | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 專題研究(1) | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 專題研究(1) | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '4', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 專題研究(2) | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 專題研究(2) | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '3', 2.0, 'elective', '選修 院共構課程', NULL, '選修 院共構課程 | 英語口說與報告(1) | 2.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 院共構課程 | 英語口說與報告(1) | 2.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 2.0, 'elective', '選修 院共構課程', NULL, '選修 院共構課程 | 英語口說與報告(2) | 2.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 院共構課程 | 英語口說與報告(2) | 2.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '2', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 電子學(1)演練(1) | 1.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(1)演練(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 電子學(1)演練(1) | 1.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '4', 4.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 校外實習 | 4.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '校外實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 校外實習 | 4.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '4', 6.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 企業實習(1) | 6.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '企業實習(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 企業實習(1) | 6.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '4', 6.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 企業實習(2) | 6.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '企業實習(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 企業實習(2) | 6.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 訊號與系統 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '訊號與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 訊號與系統 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '暑', '2', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板之系統整合設計暨實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊原理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊原理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊原理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊電子學 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊電子學 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊設計實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊設計實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 數位通訊 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位通訊 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 電波工程實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 電波工程實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '暑', '3', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 類比積體電路實作 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 類比積體電路實作 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 通訊積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 通訊積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 電波工程 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 電波工程 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 光纖通訊 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光纖通訊'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 光纖通訊 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '4', 3.0, 'elective', '高頻通訊電子領域', NULL, '高頻通訊電子領域 | 高頻電路設計 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '高頻電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 高頻電路設計 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '暑', '1', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '創意生醫感測電子實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '暑', '1', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | FPGA實作 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = 'FPGA實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | FPGA實作 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 資料結構 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '資料結構'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 資料結構 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位系統設計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位系統設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位系統設計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位系統設計實驗 | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位系統設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位系統設計實驗 | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 計算機組織 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機組織'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 計算機組織 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 訊號與系統 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '訊號與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 訊號與系統 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '暑', '2', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板之系統整合設計暨實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 印刷電路板之系統整合設計暨實作 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 微處理機 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 微處理機 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 通訊原理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊原理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 通訊原理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數位訊號處理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位訊號處理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 積體電路設計實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '積體電路設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 積體電路設計實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 微處理機實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 微處理機實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 電波工程實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電波工程實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 電波工程實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '暑', '3', 4.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 嵌入式系統設計與實作 | 4.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統設計與實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 嵌入式系統設計與實作 | 4.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '暑', '3', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 類比積體電路實作 | 3.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 類比積體電路實作 | 3.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 類比積體電路 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 類比積體電路 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | 通訊積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 通訊積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '4', 3.0, 'elective', '人工智慧與晶片系統領域', NULL, '人工智慧與晶片系統領域 | DIP設計概論 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = 'DIP設計概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | DIP設計概論 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '暑', '1', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '創意生醫感測電子實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 創意生醫感測電子實驗 | 3.0 | 1-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 材料科學導論 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料科學導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料科學導論 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 固態物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '固態物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 固態物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 材料結構與特性 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料結構與特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料結構與特性 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 光電材料 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電材料'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 光電材料 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體製程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體製程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 半導體元件設計 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件設計 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 電路板基礎工程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路板基礎工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 電路板基礎工程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '4', 3.0, 'elective', '奈米材料製程領域', NULL, '奈米材料製程領域 | 量子物理 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '量子物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 量子物理 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 材料科學導論 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料科學導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料科學導論 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 固態物理導論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '固態物理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 固態物理導論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 材料結構與特性 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料結構與特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料結構與特性 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 光電材料 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電材料'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光電材料 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 半導體製程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體製程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 工程數學(機率與統計) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(機率與統計)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 工程數學(機率與統計) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 電路板基礎工程 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路板基礎工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 電路板基礎工程 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 數值方法 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 數值方法 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 量子物理 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '量子物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 量子物理 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, '上', '4', 3.0, 'elective', '綠能照明領域', NULL, '綠能照明領域 | 光學 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光學 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '高頻通訊電子領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '高頻通訊電子領域 | 被動微波電路設計 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '被動微波電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 被動微波電路設計 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '高頻通訊電子領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '高頻通訊電子領域 | 元件量測與可靠性 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 元件量測與可靠性 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '高頻通訊電子領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '高頻通訊電子領域 | 先進半導體設備 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '先進半導體設備'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 先進半導體設備 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '高頻通訊電子領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '高頻通訊電子領域 | 醫療電子臨床導入 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 醫療電子臨床導入 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '高頻通訊電子領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '高頻通訊電子領域 | 天線 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '天線'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 天線 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '高頻通訊電子領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '高頻通訊電子領域 | 數位通信積體電路設計 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通信積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位通信積體電路設計 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '高頻通訊電子領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '高頻通訊電子領域 | 數位積體電路設計 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '高頻通訊電子領域 | 數位積體電路設計 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '人工智慧與晶片系統領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '人工智慧與晶片系統領域 | 元件量測與可靠性 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 元件量測與可靠性 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '人工智慧與晶片系統領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '人工智慧與晶片系統領域 | 先進半導體設備 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '先進半導體設備'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 先進半導體設備 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '人工智慧與晶片系統領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '人工智慧與晶片系統領域 | 醫療電子臨床導入 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 醫療電子臨床導入 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '人工智慧與晶片系統領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '人工智慧與晶片系統領域 | 數位通信積體電路設計 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通信積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位通信積體電路設計 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '人工智慧與晶片系統領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '人工智慧與晶片系統領域 | 數位積體電路設計 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 數位積體電路設計 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '人工智慧與晶片系統領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '人工智慧與晶片系統領域 | 生醫電子學 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '生醫電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '人工智慧與晶片系統領域 | 生醫電子學 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 半導體量測 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體量測'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體量測 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 奈米材料與元件 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '奈米材料與元件'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 奈米材料與元件 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 元件量測與可靠性 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 元件量測與可靠性 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 醫療電子臨床導入 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 醫療電子臨床導入 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 先進半導體設備 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '先進半導體設備'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 先進半導體設備 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 非揮發性記憶體元件與製程 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '非揮發性記憶體元件與製程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 非揮發性記憶體元件與製程 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 液晶顯示器薄膜製程技術 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '液晶顯示器薄膜製程技術'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 液晶顯示器薄膜製程技術 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 材料分析 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料分析'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 材料分析 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 微機電元件與系統 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '微機電元件與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 微機電元件與系統 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 半導體製造科技 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製造科技'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體製造科技 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 半導體元件製造與發展實務 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件製造與發展實務'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件製造與發展實務 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 半導體元件物理及特性 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理及特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 半導體元件物理及特性 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 4.0, 'elective', '奈米材料製程領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '奈米材料製程領域 | 專案實習 | 4.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專案實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '奈米材料製程領域 | 專案實習 | 4.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 1.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 光電實驗 | 1.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光電實驗 | 1.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 元件量測與可靠性 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '元件量測與可靠性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 元件量測與可靠性 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 醫療電子臨床導入 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫療電子臨床導入'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 醫療電子臨床導入 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 先進半導體設備 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '先進半導體設備'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 先進半導體設備 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 基礎群論 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '基礎群論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 基礎群論 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 材料分析 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料分析'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 材料分析 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 雷射物理 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '雷射物理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 雷射物理 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 半導體製造科技 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體製造科技'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體製造科技 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 半導體元件製造與發展實務 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件製造與發展實務'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體元件製造與發展實務 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 半導體元件物理及特性 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '半導體元件物理及特性'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 半導體元件物理及特性 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 4.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 專案實習 | 4.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '專案實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 專案實習 | 4.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 幾何光學 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '幾何光學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 幾何光學 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 光電工程概論 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電工程概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 光電工程概論 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 干涉光學 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '干涉光學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 干涉光學 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 5, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '綠能照明領域', '碩士班課程可認列為學士班專業領域選修（依115科目表備註三）', '綠能照明領域 | 顯示器原理與應用 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 5 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電子工程學系' AND c.provider_unit_type = 'department' AND c.name = '顯示器原理與應用'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '綠能照明領域 | 顯示器原理與應用 | 3.0'
  );

-- 1.6 補齊電子 112、113、114、115 program_requirements（含 112-115 一致之 lab_elective_minimum = 1）
DELETE FROM program_requirements
WHERE department_id = 5 AND applicable_entry_year IN (112, 113, 114, 115);

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id
)
SELECT 5, v.yr, v.rtype, v.rcr, v.tval, v.unit, v.descr, s.id
FROM (
  SELECT 112 AS yr, 'graduation_credits' AS rtype, 129.0 AS rcr, NULL AS tval, NULL AS unit, '畢業總學分（常規學制 129；暑期學制亦可選擇）' AS descr UNION ALL
  SELECT 112, 'required_credits', 69.0, NULL, NULL, '系必修學分' UNION ALL
  SELECT 112, 'elective_credits', 31.0, NULL, NULL, '系選修學分' UNION ALL
  SELECT 112, 'general_education_credits', 29.0, NULL, NULL, '通識學分（含英文、核心、多元課程）' UNION ALL
  SELECT 112, 'department_elective_minimum', 24.0, NULL, '學分', '系選修至少 24 學分（須包含四大專業領域四選二，每領域至少 9 學分，且須通過一門選修實驗課；電機系「計算機組織」「資料結構」可承認為四大專業領域選修）' UNION ALL
  SELECT 112, 'external_elective_max', 7.0, NULL, '學分', '選修他系課程至多承認 7 學分（含學院共構選修；通識、體育、軍訓不予列入）' UNION ALL
  SELECT 112, 'elective_domain', NULL, '高頻通訊電子領域', NULL, '系選修領域：高頻通訊電子領域' UNION ALL
  SELECT 112, 'elective_domain', NULL, '人工智慧與晶片系統領域', NULL, '系選修領域：人工智慧與晶片系統領域' UNION ALL
  SELECT 112, 'elective_domain', NULL, '奈米材料製程領域', NULL, '系選修領域：奈米材料製程領域' UNION ALL
  SELECT 112, 'elective_domain', NULL, '綠能照明領域', NULL, '系選修領域：綠能照明領域' UNION ALL
  SELECT 112, 'elective_domain_min_count', 2.0, '2', '領域', '四大領域中須選修二個專業領域（四選二）' UNION ALL
  SELECT 112, 'elective_domain_min_credits', 9.0, '9', '學分', '每個選定專業領域至少 9 學分，並應通過一門選修實驗課' UNION ALL
  SELECT 112, 'lab_elective_minimum', 1.0, NULL, '門', '應通過至少 1 門選修實驗課' UNION ALL
  SELECT 112, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。' UNION ALL
  SELECT 112, 'deep_cultivation', 0.0, NULL, '學分', '深耕學園必修 0 學分。' UNION ALL
  SELECT 112, 'english', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定' UNION ALL

  SELECT 113, 'graduation_credits', 129.0, NULL, NULL, '畢業總學分（常規學制 129；暑期學制亦可選擇）' UNION ALL
  SELECT 113, 'required_credits', 69.0, NULL, NULL, '系必修學分' UNION ALL
  SELECT 113, 'elective_credits', 31.0, NULL, NULL, '系選修學分' UNION ALL
  SELECT 113, 'general_education_credits', 29.0, NULL, NULL, '通識學分（含英文、核心、多元課程）' UNION ALL
  SELECT 113, 'department_elective_minimum', 24.0, NULL, '學分', '系選修至少 24 學分（須包含四大專業領域四選二，每領域至少 9 學分，且須通過一門選修實驗課；電機系「計算機組織」「資料結構」可承認為四大專業領域選修）' UNION ALL
  SELECT 113, 'external_elective_max', 7.0, NULL, '學分', '選修他系課程至多承認 7 學分（含學院共構選修；通識、體育、軍訓不予列入）' UNION ALL
  SELECT 113, 'elective_domain', NULL, '高頻通訊電子領域', NULL, '系選修領域：高頻通訊電子領域' UNION ALL
  SELECT 113, 'elective_domain', NULL, '人工智慧與晶片系統領域', NULL, '系選修領域：人工智慧與晶片系統領域' UNION ALL
  SELECT 113, 'elective_domain', NULL, '奈米材料製程領域', NULL, '系選修領域：奈米材料製程領域' UNION ALL
  SELECT 113, 'elective_domain', NULL, '綠能照明領域', NULL, '系選修領域：綠能照明領域' UNION ALL
  SELECT 113, 'elective_domain_min_count', 2.0, '2', '領域', '四大領域中須選修二個專業領域（四選二）' UNION ALL
  SELECT 113, 'elective_domain_min_credits', 9.0, '9', '學分', '每個選定專業領域至少 9 學分，並應通過一門選修實驗課' UNION ALL
  SELECT 113, 'lab_elective_minimum', 1.0, NULL, '門', '應通過至少 1 門選修實驗課' UNION ALL
  SELECT 113, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。' UNION ALL
  SELECT 113, 'deep_cultivation', 0.0, NULL, '學分', '深耕學園必修 0 學分。' UNION ALL
  SELECT 113, 'english', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定' UNION ALL

  SELECT 114, 'graduation_credits', 129.0, NULL, NULL, '畢業總學分' UNION ALL
  SELECT 114, 'required_credits', 69.0, NULL, NULL, '系必修學分' UNION ALL
  SELECT 114, 'elective_credits', 35.0, NULL, NULL, '系選修學分' UNION ALL
  SELECT 114, 'general_education_credits', 25.0, NULL, NULL, '通識學分（全人、英文、核心、多元課程共 25 學分）' UNION ALL
  SELECT 114, 'department_elective_minimum', 24.0, NULL, '學分', '系選修（含學士班及碩士班）至少 24 學分（須包含四大專業領域四選二，每領域至少 9 學分，且應通過一門選修實驗課；電機系「計算機組織」「資料結構」可承認為四大專業領域選修）' UNION ALL
  SELECT 114, 'external_elective_max', 11.0, NULL, '學分', '選修他系課程至多承認 11 學分（含學院共構選修；通識、體育、軍訓不予列入）' UNION ALL
  SELECT 114, 'elective_domain', NULL, '高頻通訊電子領域', NULL, '系選修領域：高頻通訊電子領域' UNION ALL
  SELECT 114, 'elective_domain', NULL, '人工智慧與晶片系統領域', NULL, '系選修領域：人工智慧與晶片系統領域' UNION ALL
  SELECT 114, 'elective_domain', NULL, '奈米材料製程領域', NULL, '系選修領域：奈米材料製程領域' UNION ALL
  SELECT 114, 'elective_domain', NULL, '綠能照明領域', NULL, '系選修領域：綠能照明領域' UNION ALL
  SELECT 114, 'elective_domain_min_count', 2.0, '2', '領域', '四大領域中須選修二個專業領域（四選二）' UNION ALL
  SELECT 114, 'elective_domain_min_credits', 9.0, '9', '學分', '每個選定專業領域至少 9 學分，並應通過一門選修實驗課' UNION ALL
  SELECT 114, 'lab_elective_minimum', 1.0, NULL, '門', '應通過至少 1 門選修實驗課' UNION ALL
  SELECT 114, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。' UNION ALL
  SELECT 114, 'english', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定' UNION ALL

  SELECT 115, 'graduation_credits', 129.0, NULL, NULL, '畢業總學分' UNION ALL
  SELECT 115, 'required_credits', 69.0, NULL, NULL, '系必修學分' UNION ALL
  SELECT 115, 'elective_credits', 35.0, NULL, NULL, '系選修學分' UNION ALL
  SELECT 115, 'general_education_credits', 25.0, NULL, NULL, '通識學分（全人、英文、核心、多元課程共 25 學分）' UNION ALL
  SELECT 115, 'department_elective_minimum', 24.0, NULL, '學分', '系選修（含學士班及碩士班）至少 24 學分（須包含四大專業領域四選二，每領域至少 9 學分，且應通過一門選修實驗課；電機系「計算機組織」「資料結構」可承認為四大專業領域選修）' UNION ALL
  SELECT 115, 'external_elective_max', 11.0, NULL, '學分', '選修他系課程至多承認 11 學分（含學院共構選修；通識、體育、軍訓不予列入）' UNION ALL
  SELECT 115, 'elective_domain', NULL, '高頻通訊電子領域', NULL, '系選修領域：高頻通訊電子領域' UNION ALL
  SELECT 115, 'elective_domain', NULL, '人工智慧與晶片系統領域', NULL, '系選修領域：人工智慧與晶片系統領域' UNION ALL
  SELECT 115, 'elective_domain', NULL, '奈米材料製程領域', NULL, '系選修領域：奈米材料製程領域' UNION ALL
  SELECT 115, 'elective_domain', NULL, '綠能照明領域', NULL, '系選修領域：綠能照明領域' UNION ALL
  SELECT 115, 'elective_domain_min_count', 2.0, '2', '領域', '四大領域中須選修二個專業領域（四選二）' UNION ALL
  SELECT 115, 'elective_domain_min_credits', 9.0, '9', '學分', '每個選定專業領域至少 9 學分，並應通過一門選修實驗課' UNION ALL
  SELECT 115, 'lab_elective_minimum', 1.0, NULL, '門', '應通過至少 1 門選修實驗課' UNION ALL
  SELECT 115, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。' UNION ALL
  SELECT 115, 'english', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定'
) v
JOIN source_documents s ON s.department_id = 5 AND s.applicable_entry_year = v.yr
  AND (
    (v.yr = 112 AND s.id = 210) OR
    (v.yr = 113 AND s.id = 211) OR
    (v.yr = 114 AND s.path = '工程學院/電子工程學系/電子系(修正).pdf') OR
    (v.yr = 115 AND s.path = 'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/1276e9f0-d138-4d6f-b77b-2a895c12652d?subjectId=78881')
  );

-- =====================================================================
-- 2. 電機工程學系 (department_id = 6) 112–114 補齊與 115 備註確認
-- =====================================================================

-- 2.1 清理 112 課程地圖空殼 curricula (27, 28) 並標記 doc 326, 327, 328 為 vision_verified
DELETE FROM curricula WHERE department_id = 6 AND source_document_id IN (318, 319) AND NOT EXISTS (SELECT 1 FROM course_offerings co WHERE co.curriculum_id = curricula.id);
UPDATE source_documents SET extraction_status = 'vision_verified', extraction_error = NULL WHERE department_id = 6 AND id IN (326, 327, 328);

-- 2.2 更新 112 (doc 326), 113 (doc 327), 114 (doc 328) curricula
UPDATE curricula
SET graduation_credits = 133.0, required_credits = 60.0, elective_credits = 44.0, general_education_credits = 29.0,
    notes = '112學年度視覺判讀補齊：最低133學分 = 必修60 + 選修44（系選修至少38、他系至多6）+ 通識29；含體育0、深耕學園0、選修4門+實驗課'
WHERE department_id = 6 AND applicable_entry_year = 112 AND source_document_id = 326;

UPDATE curricula
SET graduation_credits = 133.0, required_credits = 60.0, elective_credits = 44.0, general_education_credits = 29.0,
    notes = '113學年度視覺判讀補齊：最低133學分 = 必修60 + 選修44（系選修至少38、他系至多6）+ 通識29；含體育0、深耕學園0、選修4門+實驗課'
WHERE department_id = 6 AND applicable_entry_year = 113 AND source_document_id = 327;

UPDATE curricula
SET graduation_credits = 129.0, required_credits = 60.0, elective_credits = 44.0, general_education_credits = 25.0,
    notes = '114學年度視覺判讀補齊：最低129學分 = 必修60 + 選修44（系選修至少38、他系至多6）+ 通識25；含體育0、選修4門+實驗課'
WHERE department_id = 6 AND applicable_entry_year = 114 AND source_document_id = 328;

-- 2.3 複查官網最新 115 PDF：官網中文版確載「最低129學分（必修60+選修44+通識25=129）」，更正原 doc 329（舊版錯印 133）為 129
INSERT OR IGNORE INTO source_documents (
  path, file_name, document_kind, department_id, applicable_entry_year,
  academic_year, semester, sha256, byte_size, extracted_text, extraction_status, extraction_error
) VALUES (
  'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/14a72f36-2ca7-4d75-b72f-4ed2da047ef4?subjectId=78881',
  '115學年度電機工程學系大學部必選修科目表(官網114學年第5次教務會議通過版).pdf',
  'department_curriculum', 6, 115, NULL, NULL,
  '4af258762b74570d5726be67c0dab09d7b42a3bb127578da0ac268305f4780f8',
  421047, NULL, 'vision_verified', NULL
);
UPDATE curricula
SET graduation_credits = 129.0,
    notes = '已依新生網最新115教務會議通過中文版PDF複核：最低129學分 = 必修60 + 選修44 + 通識25（與英文版一致；原doc 329錯印133）'
WHERE department_id = 6 AND applicable_entry_year = 115 AND source_document_id = 329;
UPDATE program_requirements
SET required_credits = 129.0, description = '畢業總學分（已依新生網最新115中文版與英文版交叉確認為 129 學分）'
WHERE department_id = 6 AND applicable_entry_year = 115 AND requirement_type = 'graduation_credits';

-- 2.4 補齊電機工程學系 courses
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微積分(1)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微積分(1)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微積分(2)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微積分(2)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學(1)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學(1)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學(2)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學(2)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學實驗(1)', 1.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學實驗(1)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學實驗(2)', 1.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學實驗(2)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '計算機概論', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '計算機概論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '邏輯設計', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '邏輯設計' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '計算機程式', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '計算機程式' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '邏輯設計實驗', 1.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '邏輯設計實驗' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電機工程概論', 2.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電機工程概論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電路學(1)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電路學(1)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '工程數學(微分方程)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '工程數學(微分方程)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '工程數學(線性代數)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '工程數學(線性代數)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電路學(2)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電路學(2)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子學(1)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子學(1)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子學(2)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子學(2)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '訊號與系統', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '訊號與系統' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子學實驗(1)', 1.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子學實驗(1)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子學實驗(2)', 1.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子學實驗(2)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電磁學(1)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電磁學(1)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微處理機及實驗', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微處理機及實驗' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '實務專題(1)', 1.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '實務專題(1)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '實務專題(2)', 1.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '實務專題(2)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子學(3)', 3.0, 'department', '電機工程學系', '必修 專業'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子學(3)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '英語口說與報告(1)', 2.0, 'department', '電機工程學系', '選修 學院共構課程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '英語口說與報告(1)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '英語口說與報告(2)', 2.0, 'department', '電機工程學系', '選修 學院共構課程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '英語口說與報告(2)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '工程概論', 1.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '工程概論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '機率與統計', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '機率與統計' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '資料結構', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '資料結構' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '硬體描述語言', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '硬體描述語言' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '物件導向程式設計', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '物件導向程式設計' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '印刷電路板佈局', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '印刷電路板佈局' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '向量分析與複變函數', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '向量分析與複變函數' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '計算機組織', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '計算機組織' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '行動裝置程式設計', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '行動裝置程式設計' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數值方法', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數值方法' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '離散數學', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '離散數學' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '深度學習基礎概論', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '深度學習基礎概論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '處理器設計與實作', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '處理器設計與實作' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '物聯網導論', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '物聯網導論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電磁學(2)', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電磁學(2)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '深度學習實作+', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '深度學習實作+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '海外研習', 1.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '海外研習' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '專題研究(1)', 1.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '專題研究(1)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '專題研究(2)', 1.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '專題研究(2)' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '校外實習', 4.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '校外實習' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子電路設計*', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子電路設計*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '軟硬體共同設計*', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '軟硬體共同設計*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '實務案例及應用*', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '實務案例及應用*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '最佳化方法*', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '最佳化方法*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微感測器及感測電路設計*', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微感測器及感測電路設計*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, 'APP程式設計', 2.0, 'department', '電機工程學系', '智慧通訊與IoT系統應用技術學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = 'APP程式設計' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '智慧感測與識別', 3.0, 'department', '電機工程學系', '智慧通訊與IoT系統應用技術學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '智慧感測與識別' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '智慧感測器網路技術', 2.0, 'department', '電機工程學系', '智慧通訊與IoT系統應用技術學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '智慧感測器網路技術' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '新世代資通技術與IoT系統實驗', 2.0, 'department', '電機工程學系', '智慧通訊與IoT系統應用技術學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '新世代資通技術與IoT系統實驗' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '嵌入式系統設計與實作+', 4.0, 'department', '電機工程學系', '智慧通訊與IoT系統應用技術學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '嵌入式系統設計與實作+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '通訊與IoT專題實務', 2.0, 'department', '電機工程學系', '智慧通訊與IoT系統應用技術學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '通訊與IoT專題實務' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '資通訊網路基礎技術與應用', 2.0, 'department', '電機工程學系', '智慧通訊與IoT系統應用技術學程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '資通訊網路基礎技術與應用' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '軟硬體協同之人工智慧晶片設計與系統實作*', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '軟硬體協同之人工智慧晶片設計與系統實作*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '先進半導體設備', 3.0, 'department', '電機工程學系', '選修 共同選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '先進半導體設備' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '通訊原理', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '通訊原理' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '計算機網路', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '計算機網路' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '網路安全概論', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '網路安全概論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位通訊導論', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位通訊導論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '通訊實驗+', 1.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '通訊實驗+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位訊號處理導論', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位訊號處理導論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '智慧物聯感測與實作+', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '智慧物聯感測與實作+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位通訊實驗+', 1.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位通訊實驗+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '光纖通訊*', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '光纖通訊*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '無線網路*', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '無線網路*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位通訊*', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位通訊*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '錯誤控制編碼*', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '錯誤控制編碼*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位訊號處理*', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位訊號處理*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位訊號處理實驗+', 1.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位訊號處理實驗+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '隨機過程*', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '隨機過程*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '無線接收機原理與應用*+', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '無線接收機原理與應用*+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '下世代通訊系統專論*', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '下世代通訊系統專論*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '通訊系統模擬+', 1.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '通訊系統模擬+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '行動通訊*', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '行動通訊*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '光纖通訊實驗*+', 1.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '光纖通訊實驗*+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '演算法*', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '演算法*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '下世代行動通訊應用導論*', 3.0, 'department', '電機工程學系', '通訊'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '下世代行動通訊應用導論*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電機機械', 3.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電機機械' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '控制工程', 3.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '控制工程' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電力系統', 3.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電力系統' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電機機械實驗+', 1.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電機機械實驗+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '控制工程實驗+', 1.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '控制工程實驗+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電力電子學', 3.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電力電子學' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微處理機應用及實驗+', 3.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微處理機應用及實驗+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '線性系統理論*', 3.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '線性系統理論*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電力電子學實驗*+', 1.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電力電子學實驗*+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '高等電力電子學*', 3.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '高等電力電子學*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電力系統分析*', 3.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電力系統分析*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '配電工程*', 3.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '配電工程*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位控制', 3.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位控制' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '高等電力電子系統與實作*', 3.0, 'department', '電機工程學系', '電力與控制'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '高等電力電子系統與實作*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, 'FPGA系統設計實驗+', 1.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = 'FPGA系統設計實驗+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, 'VLSI設計導論', 3.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = 'VLSI設計導論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位積體電路設計', 3.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位積體電路設計' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '類比積體電路設計導論', 3.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '類比積體電路設計導論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, 'IC設計實驗+', 1.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = 'IC設計實驗+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, 'VLSI系統設計*', 3.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = 'VLSI系統設計*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '類比積體電路設計', 3.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '類比積體電路設計' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '低功率系統設計*', 3.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '低功率系統設計*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, 'AI晶片設計*', 3.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = 'AI晶片設計*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '記憶體內運算晶片設計與實作*', 3.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '記憶體內運算晶片設計與實作*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '記憶體晶片電路設計與實驗*', 3.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '記憶體晶片電路設計與實驗*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位晶片設計自動合成與佈局繞線*', 3.0, 'department', '電機工程學系', '晶片設計'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位晶片設計自動合成與佈局繞線*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '醫學資訊概論', 3.0, 'department', '電機工程學系', '醫學電子'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '醫學資訊概論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '醫學電子導論', 3.0, 'department', '電機工程學系', '醫學電子'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '醫學電子導論' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電儀表學及實驗+', 3.0, 'department', '電機工程學系', '醫學電子'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電儀表學及實驗+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '醫學資訊系統*', 3.0, 'department', '電機工程學系', '醫學電子'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '醫學資訊系統*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數位影像處理*', 3.0, 'department', '電機工程學系', '醫學電子'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數位影像處理*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '光電工程概論*', 3.0, 'department', '電機工程學系', '醫學電子'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '光電工程概論*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '光電實驗*+', 1.0, 'department', '電機工程學系', '醫學電子'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '光電實驗*+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '生醫光電技術*', 3.0, 'department', '電機工程學系', '醫學電子'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '生醫光電技術*' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '嵌入式系統與實驗*+', 3.0, 'department', '電機工程學系', '醫學電子'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '嵌入式系統與實驗*+' AND provider_name = '電機工程學系' AND provider_unit_type = 'department'
);

-- 2.5 補齊電機 112 (doc 326), 113 (doc 327), 114 (doc 328) course_offerings
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 計算機概論 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 計算機概論 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 邏輯設計 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '邏輯設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 邏輯設計 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 計算機程式 | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機程式'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 計算機程式 | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 邏輯設計實驗 | 1.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '邏輯設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 邏輯設計實驗 | 1.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '1', 2.0, 'required', '必修 專業', NULL, '必修 專業 | 電機工程概論 | 2.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電機工程概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電機工程概論 | 2.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(1) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(1) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(微分方程)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(線性代數) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(線性代數)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(線性代數) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(2) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(2) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(1) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(1) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(2) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(2) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 訊號與系統 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '訊號與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 訊號與系統 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學實驗(1) | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學實驗(1) | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學實驗(2) | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學實驗(2) | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電磁學(1) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電磁學(1) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微處理機及實驗 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機及實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微處理機及實驗 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 實務專題(1) | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '實務專題(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 實務專題(1) | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 實務專題(2) | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '實務專題(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 實務專題(2) | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(3) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(3) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 2.0, 'elective', '選修 學院共構課程', NULL, '選修 學院共構課程 | 英語口說與報告(1) | 2.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 學院共構課程 | 英語口說與報告(1) | 2.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 2.0, 'elective', '選修 學院共構課程', NULL, '選修 學院共構課程 | 英語口說與報告(2) | 2.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 學院共構課程 | 英語口說與報告(2) | 2.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '1', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 工程概論 | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 工程概論 | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 機率與統計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '機率與統計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 機率與統計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 資料結構 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '資料結構'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 資料結構 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 硬體描述語言 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '硬體描述語言'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 硬體描述語言 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 物件導向程式設計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '物件導向程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 物件導向程式設計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 印刷電路板佈局 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板佈局'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 印刷電路板佈局 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 計算機組織 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機組織'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 計算機組織 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 行動裝置程式設計 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '行動裝置程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 行動裝置程式設計 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 數值方法 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 數值方法 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 離散數學 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '離散數學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 離散數學 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 深度學習基礎概論 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '深度學習基礎概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 深度學習基礎概論 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 處理器設計與實作 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '處理器設計與實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 處理器設計與實作 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 物聯網導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '物聯網導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 物聯網導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 電磁學(2) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 電磁學(2) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 深度學習實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '深度學習實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 深度學習實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 專題研究(1) | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 專題研究(1) | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 專題研究(2) | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 專題研究(2) | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 4.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 校外實習 | 4.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '校外實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 校外實習 | 4.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 電子電路設計* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 電子電路設計* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 軟硬體共同設計* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '軟硬體共同設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 軟硬體共同設計* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 實務案例及應用* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '實務案例及應用*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 實務案例及應用* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 最佳化方法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '最佳化方法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 最佳化方法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 微感測器及感測電路設計* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微感測器及感測電路設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 微感測器及感測電路設計* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '暑', '2', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | APP程式設計 | 2.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'APP程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | APP程式設計 | 2.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '暑', '2', 3.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 智慧感測與識別 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧感測與識別'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 智慧感測與識別 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '暑', '2', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 智慧感測器網路技術 | 2.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧感測器網路技術'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 智慧感測器網路技術 | 2.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '暑', '3', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 新世代資通技術與IoT系統實驗 | 2.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '新世代資通技術與IoT系統實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 新世代資通技術與IoT系統實驗 | 2.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '暑', '3', 4.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 嵌入式系統設計與實作+ | 4.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統設計與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 嵌入式系統設計與實作+ | 4.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '暑', '3', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 通訊與IoT專題實務 | 2.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊與IoT專題實務'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 通訊與IoT專題實務 | 2.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '暑', '3', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 資通訊網路基礎技術與應用 | 2.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '資通訊網路基礎技術與應用'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 資通訊網路基礎技術與應用 | 2.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '2', 3.0, 'elective', '通訊', NULL, '通訊 | 機率與統計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '機率與統計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 機率與統計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 通訊原理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊原理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 通訊原理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 計算機網路 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機網路'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 計算機網路 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 網路安全概論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '網路安全概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 網路安全概論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 數位通訊導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位通訊導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '通訊', NULL, '通訊 | 通訊實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 通訊實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 數位訊號處理導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位訊號處理導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 數位通訊實驗+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位通訊實驗+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 光纖通訊* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光纖通訊*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 光纖通訊* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 無線網路* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '無線網路*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 無線網路* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 數位通訊* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位通訊* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 錯誤控制編碼* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '錯誤控制編碼*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 錯誤控制編碼* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 數位訊號處理* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位訊號處理* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 數位訊號處理實驗+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位訊號處理實驗+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 隨機過程* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '隨機過程*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 隨機過程* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 無線接收機原理與應用*+ | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '無線接收機原理與應用*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 無線接收機原理與應用*+ | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 下世代通訊系統專論* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '下世代通訊系統專論*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 下世代通訊系統專論* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 通訊系統模擬+ | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊系統模擬+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 通訊系統模擬+ | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 行動通訊* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '行動通訊*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 行動通訊* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 光纖通訊實驗*+ | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光纖通訊實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 光纖通訊實驗*+ | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 演算法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '演算法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 演算法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電機機械 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電機機械'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電機機械 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 控制工程 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '控制工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 控制工程 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力系統 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力系統 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '電力與控制', NULL, '電力與控制 | 電機機械實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電機機械實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電機機械實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '電力與控制', NULL, '電力與控制 | 控制工程實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '控制工程實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 控制工程實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力電子學 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力電子學 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 微處理機應用及實驗+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機應用及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 微處理機應用及實驗+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 線性系統理論* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '線性系統理論*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 線性系統理論* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 1.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力電子學實驗*+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力電子學實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力電子學實驗*+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 高等電力電子學* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '高等電力電子學*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 高等電力電子學* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力系統分析* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力系統分析*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力系統分析* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 配電工程* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '配電工程*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 配電工程* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 最佳化方法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '最佳化方法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 最佳化方法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 數位控制 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位控制'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 數位控制 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 計算機組織 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機組織'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 計算機組織 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 1.0, 'elective', '晶片設計', NULL, '晶片設計 | FPGA系統設計實驗+ | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'FPGA系統設計實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | FPGA系統設計實驗+ | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | VLSI設計導論 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'VLSI設計導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | VLSI設計導論 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 數位積體電路設計 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 數位積體電路設計 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 微處理機應用及實驗+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機應用及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 微處理機應用及實驗+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 類比積體電路設計導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路設計導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 類比積體電路設計導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 1.0, 'elective', '晶片設計', NULL, '晶片設計 | IC設計實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'IC設計實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | IC設計實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | VLSI系統設計* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'VLSI系統設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | VLSI系統設計* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 類比積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 類比積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 低功率系統設計* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '低功率系統設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 低功率系統設計* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 演算法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '演算法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 演算法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | AI晶片設計* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'AI晶片設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | AI晶片設計* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '2', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 醫學資訊概論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫學資訊概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 醫學資訊概論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 醫學電子導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫學電子導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 醫學電子導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位訊號處理導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位訊號處理導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 微處理機應用及實驗+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機應用及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 微處理機應用及實驗+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 電儀表學及實驗+ | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電儀表學及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 電儀表學及實驗+ | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 1.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位訊號處理實驗+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位訊號處理實驗+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 醫學資訊系統* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫學資訊系統*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 醫學資訊系統* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位訊號處理* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位訊號處理* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位影像處理* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位影像處理*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位影像處理* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 光電工程概論* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電工程概論*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 光電工程概論* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 1.0, 'elective', '醫學電子', NULL, '醫學電子 | 光電實驗*+ | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 光電實驗*+ | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 生醫光電技術* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '生醫光電技術*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 生醫光電技術* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 112, '下', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 嵌入式系統與實驗*+ | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 326
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 112 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統與實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 嵌入式系統與實驗*+ | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 計算機概論 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 計算機概論 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 邏輯設計 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '邏輯設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 邏輯設計 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 計算機程式 | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機程式'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 計算機程式 | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 邏輯設計實驗 | 1.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '邏輯設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 邏輯設計實驗 | 1.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '1', 2.0, 'required', '必修 專業', NULL, '必修 專業 | 電機工程概論 | 2.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電機工程概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電機工程概論 | 2.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(1) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(1) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(微分方程)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(線性代數) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(線性代數)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(線性代數) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(2) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(2) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(1) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(1) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(2) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(2) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 訊號與系統 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '訊號與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 訊號與系統 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學實驗(1) | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學實驗(1) | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學實驗(2) | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學實驗(2) | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電磁學(1) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電磁學(1) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微處理機及實驗 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機及實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微處理機及實驗 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 實務專題(1) | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '實務專題(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 實務專題(1) | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 實務專題(2) | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '實務專題(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 實務專題(2) | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(3) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(3) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 2.0, 'elective', '選修 學院共構課程', NULL, '選修 學院共構課程 | 英語口說與報告(1) | 2.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 學院共構課程 | 英語口說與報告(1) | 2.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 2.0, 'elective', '選修 學院共構課程', NULL, '選修 學院共構課程 | 英語口說與報告(2) | 2.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 學院共構課程 | 英語口說與報告(2) | 2.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '1', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 工程概論 | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 工程概論 | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 機率與統計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '機率與統計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 機率與統計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 資料結構 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '資料結構'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 資料結構 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 硬體描述語言 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '硬體描述語言'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 硬體描述語言 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 物件導向程式設計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '物件導向程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 物件導向程式設計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 印刷電路板佈局 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板佈局'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 印刷電路板佈局 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 計算機組織 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機組織'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 計算機組織 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 行動裝置程式設計 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '行動裝置程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 行動裝置程式設計 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 數值方法 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 數值方法 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 離散數學 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '離散數學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 離散數學 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 深度學習基礎概論 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '深度學習基礎概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 深度學習基礎概論 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 處理器設計與實作 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '處理器設計與實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 處理器設計與實作 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 物聯網導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '物聯網導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 物聯網導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 電磁學(2) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 電磁學(2) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 深度學習實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '深度學習實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 深度學習實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 專題研究(1) | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 專題研究(1) | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 專題研究(2) | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 專題研究(2) | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 4.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 校外實習 | 4.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '校外實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 校外實習 | 4.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 電子電路設計* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 電子電路設計* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 軟硬體共同設計* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '軟硬體共同設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 軟硬體共同設計* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 實務案例及應用* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '實務案例及應用*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 實務案例及應用* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 最佳化方法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '最佳化方法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 最佳化方法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 微感測器及感測電路設計* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微感測器及感測電路設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 微感測器及感測電路設計* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '暑', '2', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | APP程式設計 | 2.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'APP程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | APP程式設計 | 2.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '暑', '2', 3.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 智慧感測與識別 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧感測與識別'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 智慧感測與識別 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '暑', '2', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 智慧感測器網路技術 | 2.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧感測器網路技術'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 智慧感測器網路技術 | 2.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '暑', '3', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 新世代資通技術與IoT系統實驗 | 2.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '新世代資通技術與IoT系統實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 新世代資通技術與IoT系統實驗 | 2.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '暑', '3', 4.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 嵌入式系統設計與實作+ | 4.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統設計與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 嵌入式系統設計與實作+ | 4.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '暑', '3', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 通訊與IoT專題實務 | 2.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊與IoT專題實務'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 通訊與IoT專題實務 | 2.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '暑', '3', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 資通訊網路基礎技術與應用 | 2.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '資通訊網路基礎技術與應用'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 資通訊網路基礎技術與應用 | 2.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 軟硬體協同之人工智慧晶片設計與系統實作* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '軟硬體協同之人工智慧晶片設計與系統實作*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 軟硬體協同之人工智慧晶片設計與系統實作* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '2', 3.0, 'elective', '通訊', NULL, '通訊 | 機率與統計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '機率與統計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 機率與統計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 通訊原理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊原理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 通訊原理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 計算機網路 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機網路'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 計算機網路 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 網路安全概論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '網路安全概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 網路安全概論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 數位通訊導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位通訊導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '通訊', NULL, '通訊 | 通訊實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 通訊實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 數位訊號處理導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位訊號處理導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 數位通訊實驗+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位通訊實驗+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 光纖通訊* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光纖通訊*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 光纖通訊* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 無線網路* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '無線網路*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 無線網路* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 數位通訊* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位通訊* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 錯誤控制編碼* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '錯誤控制編碼*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 錯誤控制編碼* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 數位訊號處理* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位訊號處理* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 數位訊號處理實驗+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位訊號處理實驗+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 隨機過程* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '隨機過程*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 隨機過程* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 無線接收機原理與應用*+ | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '無線接收機原理與應用*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 無線接收機原理與應用*+ | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 下世代通訊系統專論* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '下世代通訊系統專論*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 下世代通訊系統專論* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 通訊系統模擬+ | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊系統模擬+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 通訊系統模擬+ | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 行動通訊* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '行動通訊*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 行動通訊* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 光纖通訊實驗*+ | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光纖通訊實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 光纖通訊實驗*+ | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 演算法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '演算法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 演算法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 下世代行動通訊應用導論* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '下世代行動通訊應用導論*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 下世代行動通訊應用導論* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電機機械 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電機機械'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電機機械 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 控制工程 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '控制工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 控制工程 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力系統 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力系統 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '電力與控制', NULL, '電力與控制 | 電機機械實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電機機械實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電機機械實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '電力與控制', NULL, '電力與控制 | 控制工程實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '控制工程實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 控制工程實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力電子學 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力電子學 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 微處理機應用及實驗+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機應用及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 微處理機應用及實驗+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 線性系統理論* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '線性系統理論*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 線性系統理論* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 1.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力電子學實驗*+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力電子學實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力電子學實驗*+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 高等電力電子學* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '高等電力電子學*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 高等電力電子學* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力系統分析* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力系統分析*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力系統分析* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 配電工程* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '配電工程*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 配電工程* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 最佳化方法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '最佳化方法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 最佳化方法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 數位控制 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位控制'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 數位控制 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 計算機組織 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機組織'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 計算機組織 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 1.0, 'elective', '晶片設計', NULL, '晶片設計 | FPGA系統設計實驗+ | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'FPGA系統設計實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | FPGA系統設計實驗+ | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | VLSI設計導論 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'VLSI設計導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | VLSI設計導論 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 數位積體電路設計 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 數位積體電路設計 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 微處理機應用及實驗+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機應用及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 微處理機應用及實驗+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 類比積體電路設計導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路設計導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 類比積體電路設計導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 1.0, 'elective', '晶片設計', NULL, '晶片設計 | IC設計實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'IC設計實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | IC設計實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | VLSI系統設計* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'VLSI系統設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | VLSI系統設計* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 類比積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 類比積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 低功率系統設計* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '低功率系統設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 低功率系統設計* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 演算法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '演算法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 演算法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | AI晶片設計* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'AI晶片設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | AI晶片設計* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 記憶體內運算晶片設計與實作* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '記憶體內運算晶片設計與實作*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 記憶體內運算晶片設計與實作* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 記憶體晶片電路設計與實驗* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '記憶體晶片電路設計與實驗*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 記憶體晶片電路設計與實驗* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '2', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 醫學資訊概論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫學資訊概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 醫學資訊概論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 醫學電子導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫學電子導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 醫學電子導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位訊號處理導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位訊號處理導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 微處理機應用及實驗+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機應用及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 微處理機應用及實驗+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 電儀表學及實驗+ | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電儀表學及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 電儀表學及實驗+ | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 1.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位訊號處理實驗+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位訊號處理實驗+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 醫學資訊系統* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫學資訊系統*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 醫學資訊系統* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位訊號處理* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位訊號處理* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位影像處理* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位影像處理*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位影像處理* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 光電工程概論* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電工程概論*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 光電工程概論* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 1.0, 'elective', '醫學電子', NULL, '醫學電子 | 光電實驗*+ | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 光電實驗*+ | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 生醫光電技術* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '生醫光電技術*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 生醫光電技術* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 113, '下', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 嵌入式系統與實驗*+ | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 327
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 113 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統與實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 嵌入式系統與實驗*+ | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微積分(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微積分(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(1) | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 普通物理學實驗(2) | 1.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 計算機概論 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 計算機概論 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 邏輯設計 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '邏輯設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 邏輯設計 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 計算機程式 | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機程式'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 計算機程式 | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '1', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 邏輯設計實驗 | 1.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '邏輯設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 邏輯設計實驗 | 1.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '1', 2.0, 'required', '必修 專業', NULL, '必修 專業 | 電機工程概論 | 2.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電機工程概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電機工程概論 | 2.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '1', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(1) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(1) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(微分方程)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(微分方程) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 工程數學(線性代數) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(線性代數)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 工程數學(線性代數) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電路學(2) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電路學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電路學(2) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(1) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(1) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(2) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(2) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 訊號與系統 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '訊號與系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 訊號與系統 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '2', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學實驗(1) | 1.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學實驗(1) | 1.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學實驗(2) | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學實驗(2) | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電磁學(1) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電磁學(1) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 微處理機及實驗 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機及實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 微處理機及實驗 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 實務專題(1) | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '實務專題(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 實務專題(1) | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'required', '必修 專業', NULL, '必修 專業 | 實務專題(2) | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '實務專題(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 實務專題(2) | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'required', '必修 專業', NULL, '必修 專業 | 電子學(3) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 專業 | 電子學(3) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 2.0, 'elective', '選修 學院共構課程', NULL, '選修 學院共構課程 | 英語口說與報告(1) | 2.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 學院共構課程 | 英語口說與報告(1) | 2.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 2.0, 'elective', '選修 學院共構課程', NULL, '選修 學院共構課程 | 英語口說與報告(2) | 2.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 學院共構課程 | 英語口說與報告(2) | 2.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '1', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 工程概論 | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 工程概論 | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 機率與統計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '機率與統計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 機率與統計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 資料結構 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '資料結構'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 資料結構 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 硬體描述語言 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '硬體描述語言'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 硬體描述語言 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 物件導向程式設計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '物件導向程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 物件導向程式設計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 印刷電路板佈局 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '印刷電路板佈局'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 印刷電路板佈局 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 向量分析與複變函數 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '向量分析與複變函數'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 向量分析與複變函數 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 計算機組織 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機組織'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 計算機組織 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 行動裝置程式設計 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '行動裝置程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 行動裝置程式設計 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 數值方法 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值方法'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 數值方法 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 離散數學 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '離散數學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 離散數學 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 深度學習基礎概論 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '深度學習基礎概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 深度學習基礎概論 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 處理器設計與實作 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '處理器設計與實作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 處理器設計與實作 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 物聯網導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '物聯網導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 物聯網導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 電磁學(2) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電磁學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 電磁學(2) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 深度學習實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '深度學習實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 深度學習實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 專題研究(1) | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 專題研究(1) | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 專題研究(2) | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 專題研究(2) | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 4.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 校外實習 | 4.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '校外實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 校外實習 | 4.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 電子電路設計* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子電路設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 電子電路設計* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 軟硬體共同設計* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '軟硬體共同設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 軟硬體共同設計* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 1.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 海外研習 | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 海外研習 | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 實務案例及應用* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '實務案例及應用*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 實務案例及應用* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 最佳化方法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '最佳化方法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 最佳化方法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 微感測器及感測電路設計* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微感測器及感測電路設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 微感測器及感測電路設計* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '暑', '2', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | APP程式設計 | 2.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'APP程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | APP程式設計 | 2.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '暑', '2', 3.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 智慧感測與識別 | 3.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧感測與識別'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 智慧感測與識別 | 3.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '暑', '2', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 智慧感測器網路技術 | 2.0 | 2-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧感測器網路技術'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 智慧感測器網路技術 | 2.0 | 2-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '暑', '3', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 新世代資通技術與IoT系統實驗 | 2.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '新世代資通技術與IoT系統實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 新世代資通技術與IoT系統實驗 | 2.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '暑', '3', 4.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 嵌入式系統設計與實作+ | 4.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統設計與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 嵌入式系統設計與實作+ | 4.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '暑', '3', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 通訊與IoT專題實務 | 2.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊與IoT專題實務'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 通訊與IoT專題實務 | 2.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '暑', '3', 2.0, 'elective', '智慧通訊與IoT系統應用技術學程', NULL, '智慧通訊與IoT系統應用技術學程 | 資通訊網路基礎技術與應用 | 2.0 | 3-暑', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '資通訊網路基礎技術與應用'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '智慧通訊與IoT系統應用技術學程 | 資通訊網路基礎技術與應用 | 2.0 | 3-暑'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 軟硬體協同之人工智慧晶片設計與系統實作* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '軟硬體協同之人工智慧晶片設計與系統實作*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 軟硬體協同之人工智慧晶片設計與系統實作* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '選修 共同選修', NULL, '選修 共同選修 | 先進半導體設備 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '先進半導體設備'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 共同選修 | 先進半導體設備 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '2', 3.0, 'elective', '通訊', NULL, '通訊 | 機率與統計 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '機率與統計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 機率與統計 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 通訊原理 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊原理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 通訊原理 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 計算機網路 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機網路'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 計算機網路 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 網路安全概論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '網路安全概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 網路安全概論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 數位通訊導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位通訊導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '通訊', NULL, '通訊 | 通訊實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 通訊實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 數位訊號處理導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位訊號處理導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '通訊', NULL, '通訊 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 數位通訊實驗+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位通訊實驗+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 光纖通訊* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光纖通訊*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 光纖通訊* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 無線網路* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '無線網路*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 無線網路* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 數位通訊* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位通訊*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位通訊* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 錯誤控制編碼* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '錯誤控制編碼*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 錯誤控制編碼* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 數位訊號處理* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位訊號處理* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 數位訊號處理實驗+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 數位訊號處理實驗+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 隨機過程* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '隨機過程*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 隨機過程* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 無線接收機原理與應用*+ | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '無線接收機原理與應用*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 無線接收機原理與應用*+ | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 下世代通訊系統專論* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '下世代通訊系統專論*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 下世代通訊系統專論* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 通訊系統模擬+ | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '通訊系統模擬+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 通訊系統模擬+ | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 行動通訊* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '行動通訊*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 行動通訊* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 1.0, 'elective', '通訊', NULL, '通訊 | 光纖通訊實驗*+ | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光纖通訊實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 光纖通訊實驗*+ | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 演算法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '演算法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 演算法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '通訊', NULL, '通訊 | 下世代行動通訊應用導論* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '下世代行動通訊應用導論*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '通訊 | 下世代行動通訊應用導論* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電機機械 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電機機械'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電機機械 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 控制工程 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '控制工程'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 控制工程 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力系統 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力系統'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力系統 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '電力與控制', NULL, '電力與控制 | 電機機械實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電機機械實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電機機械實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '電力與控制', NULL, '電力與控制 | 控制工程實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '控制工程實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 控制工程實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力電子學 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力電子學 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 微處理機應用及實驗+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機應用及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 微處理機應用及實驗+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 線性系統理論* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '線性系統理論*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 線性系統理論* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 1.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力電子學實驗*+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力電子學實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力電子學實驗*+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 高等電力電子學* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '高等電力電子學*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 高等電力電子學* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 電力系統分析* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電力系統分析*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 電力系統分析* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 配電工程* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '配電工程*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 配電工程* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 最佳化方法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '最佳化方法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 最佳化方法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 數位控制 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位控制'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 數位控制 | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '電力與控制', NULL, '電力與控制 | 高等電力電子系統與實作* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '高等電力電子系統與實作*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '電力與控制 | 高等電力電子系統與實作* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 計算機組織 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '計算機組織'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 計算機組織 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 1.0, 'elective', '晶片設計', NULL, '晶片設計 | FPGA系統設計實驗+ | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'FPGA系統設計實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | FPGA系統設計實驗+ | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | VLSI設計導論 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'VLSI設計導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | VLSI設計導論 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 數位積體電路設計 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 數位積體電路設計 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 微處理機應用及實驗+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機應用及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 微處理機應用及實驗+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 類比積體電路設計導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路設計導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 類比積體電路設計導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 1.0, 'elective', '晶片設計', NULL, '晶片設計 | IC設計實驗+ | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'IC設計實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | IC設計實驗+ | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | VLSI系統設計* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'VLSI系統設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | VLSI系統設計* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 類比積體電路設計 | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '類比積體電路設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 類比積體電路設計 | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 低功率系統設計* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '低功率系統設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 低功率系統設計* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 演算法* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '演算法*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 演算法* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | AI晶片設計* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = 'AI晶片設計*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | AI晶片設計* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 記憶體內運算晶片設計與實作* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '記憶體內運算晶片設計與實作*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 記憶體內運算晶片設計與實作* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 記憶體晶片電路設計與實驗* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '記憶體晶片電路設計與實驗*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 記憶體晶片電路設計與實驗* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '晶片設計', NULL, '晶片設計 | 數位晶片設計自動合成與佈局繞線* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位晶片設計自動合成與佈局繞線*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '晶片設計 | 數位晶片設計自動合成與佈局繞線* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '2', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 醫學資訊概論 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫學資訊概論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 醫學資訊概論 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 醫學電子導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫學電子導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 醫學電子導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位訊號處理導論 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位訊號處理導論 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 微處理機應用及實驗+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '微處理機應用及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 微處理機應用及實驗+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '3', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 智慧物聯感測與實作+ | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '智慧物聯感測與實作+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 智慧物聯感測與實作+ | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 電儀表學及實驗+ | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '電儀表學及實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 電儀表學及實驗+ | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 1.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位訊號處理實驗+ | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理實驗+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位訊號處理實驗+ | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 醫學資訊系統* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '醫學資訊系統*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 醫學資訊系統* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位訊號處理* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位訊號處理*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位訊號處理* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 數位影像處理* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '數位影像處理*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 數位影像處理* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '上', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 光電工程概論* | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電工程概論*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 光電工程概論* | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 1.0, 'elective', '醫學電子', NULL, '醫學電子 | 光電實驗*+ | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '光電實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 光電實驗*+ | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 生醫光電技術* | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '生醫光電技術*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 生醫光電技術* | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 6, cur.id, s.id, NULL, 114, '下', '4', 3.0, 'elective', '醫學電子', NULL, '醫學電子 | 嵌入式系統與實驗*+ | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 328
JOIN curricula cur ON cur.department_id = 6 AND cur.applicable_entry_year = 114 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '電機工程學系' AND c.provider_unit_type = 'department' AND c.name = '嵌入式系統與實驗*+'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '醫學電子 | 嵌入式系統與實驗*+ | 3.0 | 4-下'
  );

-- 2.6 補齊電機 112, 113, 114 program_requirements
DELETE FROM program_requirements
WHERE department_id = 6 AND applicable_entry_year IN (112, 113, 114);

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id
)
SELECT 6, v.yr, v.rtype, v.rcr, v.tval, v.unit, v.descr, s.id
FROM (
  SELECT 112 AS yr, 'graduation_credits' AS rtype, 133.0 AS rcr, NULL AS tval, NULL AS unit, '畢業總學分：最低 133 學分' AS descr UNION ALL
  SELECT 112, 'required_credits', 60.0, NULL, NULL, '系必修學分' UNION ALL
  SELECT 112, 'elective_credits', 44.0, NULL, NULL, '系選修學分' UNION ALL
  SELECT 112, 'general_education_credits', 29.0, NULL, NULL, '通識學分（英文領域、核心、多元課程 29 學分）' UNION ALL
  SELECT 112, 'department_elective_minimum', 38.0, NULL, '學分', '系選修至少 38 學分。' UNION ALL
  SELECT 112, 'external_elective_max', 6.0, NULL, '學分', '選修他系課程至多承認 6 學分（通識、體育、軍訓、重修及轉學/系補修不予列入）。' UNION ALL
  SELECT 112, 'elective_domain', NULL, '通訊', NULL, '系選修領域：通訊與網路（通訊）' UNION ALL
  SELECT 112, 'elective_domain', NULL, '電力與控制', NULL, '系選修領域：電力與控制' UNION ALL
  SELECT 112, 'elective_domain', NULL, '晶片設計', NULL, '系選修領域：晶片設計' UNION ALL
  SELECT 112, 'elective_domain', NULL, '醫學電子', NULL, '系選修領域：醫學電子' UNION ALL
  SELECT 112, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。' UNION ALL
  SELECT 112, 'deep_cultivation', 0.0, NULL, '學分', '深耕學園必修 0 學分。' UNION ALL
  SELECT 112, 'lab_elective_minimum', 4.0, NULL, '門', '除必修實驗課外，至少需選修 4 門以「+」標示之實驗課（專題研究(1)/(2)與「嵌入式系統設計與實作」可合列為 1 門）。' UNION ALL
  SELECT 112, 'english', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定' UNION ALL

  SELECT 113, 'graduation_credits', 133.0, NULL, NULL, '畢業總學分：最低 133 學分' UNION ALL
  SELECT 113, 'required_credits', 60.0, NULL, NULL, '系必修學分' UNION ALL
  SELECT 113, 'elective_credits', 44.0, NULL, NULL, '系選修學分' UNION ALL
  SELECT 113, 'general_education_credits', 29.0, NULL, NULL, '通識學分（英文領域、核心、多元課程 29 學分）' UNION ALL
  SELECT 113, 'department_elective_minimum', 38.0, NULL, '學分', '系選修至少 38 學分。' UNION ALL
  SELECT 113, 'external_elective_max', 6.0, NULL, '學分', '選修他系課程至多承認 6 學分（通識、體育、軍訓、重修及轉學/系補修不予列入）。' UNION ALL
  SELECT 113, 'elective_domain', NULL, '通訊', NULL, '系選修領域：通訊與網路（通訊）' UNION ALL
  SELECT 113, 'elective_domain', NULL, '電力與控制', NULL, '系選修領域：電力與控制' UNION ALL
  SELECT 113, 'elective_domain', NULL, '晶片設計', NULL, '系選修領域：晶片設計' UNION ALL
  SELECT 113, 'elective_domain', NULL, '醫學電子', NULL, '系選修領域：醫學電子' UNION ALL
  SELECT 113, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。' UNION ALL
  SELECT 113, 'deep_cultivation', 0.0, NULL, '學分', '深耕學園必修 0 學分。' UNION ALL
  SELECT 113, 'lab_elective_minimum', 4.0, NULL, '門', '除必修實驗課外，至少需選修 4 門以「+」標示之實驗課（專題研究(1)/(2)與「嵌入式系統設計與實作」可合列為 1 門）。' UNION ALL
  SELECT 113, 'english', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定' UNION ALL

  SELECT 114, 'graduation_credits', 129.0, NULL, NULL, '畢業總學分：最低 129 學分' UNION ALL
  SELECT 114, 'required_credits', 60.0, NULL, NULL, '系必修學分' UNION ALL
  SELECT 114, 'elective_credits', 44.0, NULL, NULL, '系選修學分' UNION ALL
  SELECT 114, 'general_education_credits', 25.0, NULL, NULL, '通識學分（全人、英文、核心、多元課程 25 學分）' UNION ALL
  SELECT 114, 'department_elective_minimum', 38.0, NULL, '學分', '系選修至少 38 學分。' UNION ALL
  SELECT 114, 'external_elective_max', 6.0, NULL, '學分', '選修他系課程至多承認 6 學分（通識、體育、軍訓、重修及轉學/系補修不予列入）。' UNION ALL
  SELECT 114, 'elective_domain', NULL, '通訊', NULL, '系選修領域：通訊與網路（通訊）' UNION ALL
  SELECT 114, 'elective_domain', NULL, '電力與控制', NULL, '系選修領域：電力與控制' UNION ALL
  SELECT 114, 'elective_domain', NULL, '晶片設計', NULL, '系選修領域：晶片設計' UNION ALL
  SELECT 114, 'elective_domain', NULL, '醫學電子', NULL, '系選修領域：醫學電子' UNION ALL
  SELECT 114, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。' UNION ALL
  SELECT 114, 'lab_elective_minimum', 4.0, NULL, '門', '除必修實驗課外，至少需選修 4 門以「+」標示之實驗課（專題研究(1)/(2)與「嵌入式系統設計與實作」可合列為 1 門）。' UNION ALL
  SELECT 114, 'english', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定'
) v
JOIN source_documents s ON s.department_id = 6 AND s.applicable_entry_year = v.yr
  AND s.id IN (326, 327, 328);

-- =====================================================================
-- 3. 機械工程學系 (department_id = 2) 115 補齊
-- =====================================================================

-- 3.1 清理 null-year 空殼 curricula (doc 62, 63, 64) 並登錄官網 115 PDF
DELETE FROM curricula WHERE department_id = 2 AND source_document_id IN (62, 63, 64) AND NOT EXISTS (SELECT 1 FROM course_offerings co WHERE co.curriculum_id = curricula.id);
INSERT OR IGNORE INTO source_documents (
  path, file_name, document_kind, department_id, applicable_entry_year,
  academic_year, semester, sha256, byte_size, extracted_text, extraction_status, extraction_error
) VALUES (
  'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/6f6b35db-e4bd-4207-a99a-06a66927cdf3?subjectId=78881',
  '115學年度機械工程學系大學部必選修科目表.pdf',
  'department_curriculum', 2, 115, NULL, NULL,
  '91d710b5b3e2cfcd71baa8dd3d31a2838db856ec21da505d0e4b3f9ef180b315',
  501344, NULL, 'vision_verified', NULL
);
INSERT INTO curricula (
  department_id, program_name, applicable_entry_year, source_document_id,
  graduation_credits, required_credits, elective_credits, general_education_credits, thresholds_json, notes
)
SELECT 2, '大學部', 115, s.id, 128.0, 67.0, 36.0, 25.0, '{}',
       '115學年度官網PDF視覺判讀補齊：畢業128 = 必修67 + 選修36（系選修至少27、他系至多9）+ 通識25'
FROM source_documents s
WHERE s.department_id = 2 AND s.applicable_entry_year = 115
  AND s.path = 'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/6f6b35db-e4bd-4207-a99a-06a66927cdf3?subjectId=78881'
  AND NOT EXISTS (
    SELECT 1 FROM curricula c WHERE c.department_id = 2 AND c.program_name = '大學部' AND c.applicable_entry_year = 115 AND c.source_document_id = s.id
  );

-- 3.2 補齊機械工程學系 115 courses 與 course_offerings
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微積分(1)', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微積分(1)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '微積分(2)', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '微積分(2)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學(1)', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學(1)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學(2)', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學(2)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學實驗(1)', 1.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學實驗(1)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學實驗(2)', 1.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學實驗(2)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '體育(一)', 0.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '體育(一)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '工場實習*', 1.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '工場實習*' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '程式設計', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '程式設計' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '工程圖學', 1.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '工程圖學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '圖學習作', 1.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '圖學習作' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '靜力學', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '靜力學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '體育(二)', 0.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '體育(二)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '工程數學(1)', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '工程數學(1)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '工程數學(2)', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '工程數學(2)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '材料力學', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '材料力學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '機械製造', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '機械製造' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電工學', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電工學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '動力學', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '動力學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '熱力學(1)', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '熱力學(1)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '機動學', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '機動學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '機械材料(1)', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '機械材料(1)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '機械設計(1)', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '機械設計(1)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '流體力學', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '流體力學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '固力與材料實驗*', 1.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '固力與材料實驗*' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '自動控制(1)', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '自動控制(1)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '機電整合實驗*', 1.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '機電整合實驗*' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '熱傳學', 3.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '熱傳學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '專題研究(1)*', 1.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '專題研究(1)*' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '熱流與能源實驗*', 1.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '熱流與能源實驗*' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '專題研究(2)*', 1.0, 'department', '機械工程學系', '必修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '專題研究(2)*' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '程式設計實務應用', 3.0, 'department', '機械工程學系', '領域專業選修 機械設計領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '程式設計實務應用' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電腦機械製圖', 3.0, 'department', '機械工程學系', '領域專業選修 機械設計領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電腦機械製圖' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電子學', 3.0, 'department', '機械工程學系', '領域專業選修 機械設計領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電子學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '電腦輔助工程分析', 3.0, 'department', '機械工程學系', '領域專業選修 機械設計領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '電腦輔助工程分析' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '自動控制(2)', 3.0, 'department', '機械工程學系', '領域專業選修 機械設計領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '自動控制(2)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '機械設計(2)', 3.0, 'department', '機械工程學系', '領域專業選修 機械設計領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '機械設計(2)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '高分子材料與加工', 3.0, 'department', '機械工程學系', '精密製造領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '高分子材料與加工' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '銲接學', 3.0, 'department', '機械工程學系', '精密製造領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '銲接學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '校外實習', 4.0, 'department', '機械工程學系', '精密製造領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '校外實習' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '熱力學(2)', 3.0, 'department', '機械工程學系', '熱流領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '熱力學(2)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '內燃機', 3.0, 'department', '機械工程學系', '熱流領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '內燃機' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '工程數學(3)', 3.0, 'department', '機械工程學系', '熱流領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '工程數學(3)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '汽車學', 3.0, 'department', '機械工程學系', '熱流領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '汽車學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '超大型積體電路設計導論', 3.0, 'department', '機械工程學系', '其他專業選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '超大型積體電路設計導論' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '積體電路設計實驗', 1.0, 'department', '機械工程學系', '其他專業選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '積體電路設計實驗' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '海外研習', 1.0, 'department', '機械工程學系', '其他專業選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '海外研習' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '學士專題研究(1)', 3.0, 'department', '機械工程學系', '其他專業選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '學士專題研究(1)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '學士專題研究(2)', 3.0, 'department', '機械工程學系', '其他專業選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '學士專題研究(2)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '專題研究(3)', 1.0, 'department', '機械工程學系', '其他專業選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '專題研究(3)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '學士專題研究(3)', 3.0, 'department', '機械工程學系', '其他專業選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '學士專題研究(3)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '英語口說與報告(1)', 2.0, 'department', '機械工程學系', '選修 學院共構'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '英語口說與報告(1)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '英語口說與報告(2)', 2.0, 'department', '機械工程學系', '選修 學院共構'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '英語口說與報告(2)' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '振動學', 3.0, 'department', '機械工程學系', '領域專業選修 機械設計領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '振動學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '數值分析', 3.0, 'department', '機械工程學系', '其他專業選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '數值分析' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '燃燒學', 3.0, 'department', '機械工程學系', '熱流領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '燃燒學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '中等熱傳學', 3.0, 'department', '機械工程學系', '熱流領域'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '中等熱傳學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '機器人學', 3.0, 'department', '機械工程學系', '其他專業選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '機器人學' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '模態分析與應用', 3.0, 'department', '機械工程學系', '其他專業選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '模態分析與應用' AND provider_name = '機械工程學系' AND provider_unit_type = 'department'
);
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '1', 3.0, 'required', '必修', NULL, '必修 | 微積分(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 微積分(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '1', 3.0, 'required', '必修', NULL, '必修 | 微積分(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '微積分(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 微積分(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '1', 3.0, 'required', '必修', NULL, '必修 | 普通物理學(1) | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 普通物理學(1) | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '1', 3.0, 'required', '必修', NULL, '必修 | 普通物理學(2) | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 普通物理學(2) | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '1', 1.0, 'required', '必修', NULL, '必修 | 普通物理學實驗(1) | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 普通物理學實驗(1) | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '1', 1.0, 'required', '必修', NULL, '必修 | 普通物理學實驗(2) | 1.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學實驗(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 普通物理學實驗(2) | 1.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上、下', '1', 0.0, 'required', '必修', NULL, '必修 | 體育(一) | 0.0 | 1-上、下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '體育(一)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 體育(一) | 0.0 | 1-上、下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '1', 1.0, 'required', '必修', NULL, '必修 | 工場實習* | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '工場實習*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 工場實習* | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '1', 3.0, 'required', '必修', NULL, '必修 | 程式設計 | 3.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '程式設計'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 程式設計 | 3.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '1', 1.0, 'required', '必修', NULL, '必修 | 工程圖學 | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程圖學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 工程圖學 | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '1', 1.0, 'required', '必修', NULL, '必修 | 圖學習作 | 1.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '圖學習作'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 圖學習作 | 1.0 | 1-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '1', 3.0, 'required', '必修', NULL, '必修 | 靜力學 | 3.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '靜力學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 靜力學 | 3.0 | 1-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上、下', '2', 0.0, 'required', '必修', NULL, '必修 | 體育(二) | 0.0 | 2-上、下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '體育(二)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 體育(二) | 0.0 | 2-上、下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'required', '必修', NULL, '必修 | 工程數學(1) | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 工程數學(1) | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'required', '必修', NULL, '必修 | 工程數學(2) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 工程數學(2) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'required', '必修', NULL, '必修 | 材料力學 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '材料力學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 材料力學 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'required', '必修', NULL, '必修 | 機械製造 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '機械製造'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 機械製造 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'required', '必修', NULL, '必修 | 電工學 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '電工學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 電工學 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'required', '必修', NULL, '必修 | 動力學 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '動力學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 動力學 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'required', '必修', NULL, '必修 | 熱力學(1) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '熱力學(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 熱力學(1) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'required', '必修', NULL, '必修 | 機動學 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '機動學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 機動學 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'required', '必修', NULL, '必修 | 機械材料(1) | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '機械材料(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 機械材料(1) | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'required', '必修', NULL, '必修 | 機械設計(1) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '機械設計(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 機械設計(1) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'required', '必修', NULL, '必修 | 流體力學 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '流體力學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 流體力學 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 1.0, 'required', '必修', NULL, '必修 | 固力與材料實驗* | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '固力與材料實驗*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 固力與材料實驗* | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'required', '必修', NULL, '必修 | 自動控制(1) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '自動控制(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 自動控制(1) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 1.0, 'required', '必修', NULL, '必修 | 機電整合實驗* | 1.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '機電整合實驗*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 機電整合實驗* | 1.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'required', '必修', NULL, '必修 | 熱傳學 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '熱傳學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 熱傳學 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'required', '必修', NULL, '必修 | 專題研究(1)* | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(1)*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 專題研究(1)* | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'required', '必修', NULL, '必修 | 熱流與能源實驗* | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '熱流與能源實驗*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 熱流與能源實驗* | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '4', 1.0, 'required', '必修', NULL, '必修 | 專題研究(2)* | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(2)*'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '必修 | 專題研究(2)* | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'elective', '領域專業選修 機械設計領域', NULL, '領域專業選修 機械設計領域 | 程式設計實務應用 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '程式設計實務應用'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '領域專業選修 機械設計領域 | 程式設計實務應用 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'elective', '領域專業選修 機械設計領域', NULL, '領域專業選修 機械設計領域 | 電腦機械製圖 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '電腦機械製圖'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '領域專業選修 機械設計領域 | 電腦機械製圖 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '2', 3.0, 'elective', '領域專業選修 機械設計領域', NULL, '領域專業選修 機械設計領域 | 電子學 | 3.0 | 2-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '電子學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '領域專業選修 機械設計領域 | 電子學 | 3.0 | 2-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '領域專業選修 機械設計領域', NULL, '領域專業選修 機械設計領域 | 電腦輔助工程分析 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '電腦輔助工程分析'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '領域專業選修 機械設計領域 | 電腦輔助工程分析 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '領域專業選修 機械設計領域', NULL, '領域專業選修 機械設計領域 | 自動控制(2) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '自動控制(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '領域專業選修 機械設計領域 | 自動控制(2) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '領域專業選修 機械設計領域', NULL, '領域專業選修 機械設計領域 | 機械設計(2) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '機械設計(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '領域專業選修 機械設計領域 | 機械設計(2) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '精密製造領域', NULL, '精密製造領域 | 高分子材料與加工 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '高分子材料與加工'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '精密製造領域 | 高分子材料與加工 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '精密製造領域', NULL, '精密製造領域 | 銲接學 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '銲接學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '精密製造領域 | 銲接學 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '4', 4.0, 'elective', '精密製造領域', NULL, '精密製造領域 | 校外實習 | 4.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '校外實習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '精密製造領域 | 校外實習 | 4.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '2', 3.0, 'elective', '熱流領域', NULL, '熱流領域 | 程式設計實務應用 | 3.0 | 2-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '程式設計實務應用'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '熱流領域 | 程式設計實務應用 | 3.0 | 2-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '熱流領域', NULL, '熱流領域 | 熱力學(2) | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '熱力學(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '熱流領域 | 熱力學(2) | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '熱流領域', NULL, '熱流領域 | 內燃機 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '內燃機'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '熱流領域 | 內燃機 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '熱流領域', NULL, '熱流領域 | 工程數學(3) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '工程數學(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '熱流領域 | 工程數學(3) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '熱流領域', NULL, '熱流領域 | 汽車學 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '汽車學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '熱流領域 | 汽車學 | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 3.0, 'elective', '其他專業選修', NULL, '其他專業選修 | 超大型積體電路設計導論 | 3.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '超大型積體電路設計導論'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '其他專業選修 | 超大型積體電路設計導論 | 3.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'elective', '其他專業選修', NULL, '其他專業選修 | 積體電路設計實驗 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '積體電路設計實驗'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '其他專業選修 | 積體電路設計實驗 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '3', 1.0, 'elective', '其他專業選修', NULL, '其他專業選修 | 海外研習 | 1.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '其他專業選修 | 海外研習 | 1.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '其他專業選修', NULL, '其他專業選修 | 學士專題研究(1) | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '學士專題研究(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '其他專業選修 | 學士專題研究(1) | 3.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '4', 1.0, 'elective', '其他專業選修', NULL, '其他專業選修 | 海外研習 | 1.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '海外研習'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '其他專業選修 | 海外研習 | 1.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '4', 3.0, 'elective', '其他專業選修', NULL, '其他專業選修 | 學士專題研究(2) | 3.0 | 4-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '學士專題研究(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '其他專業選修 | 學士專題研究(2) | 3.0 | 4-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '4', 1.0, 'elective', '其他專業選修', NULL, '其他專業選修 | 專題研究(3) | 1.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '專題研究(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '其他專業選修 | 專題研究(3) | 1.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '4', 3.0, 'elective', '其他專業選修', NULL, '其他專業選修 | 學士專題研究(3) | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '學士專題研究(3)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '其他專業選修 | 學士專題研究(3) | 3.0 | 4-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '上', '3', 2.0, 'elective', '選修 學院共構', NULL, '選修 學院共構 | 英語口說與報告(1) | 2.0 | 3-上', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(1)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 學院共構 | 英語口說與報告(1) | 2.0 | 3-上'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, '下', '3', 2.0, 'elective', '選修 學院共構', NULL, '選修 學院共構 | 英語口說與報告(2) | 2.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '英語口說與報告(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 學院共構 | 英語口說與報告(2) | 2.0 | 3-下'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '領域專業選修 機械設計領域', '進階課程（依115科目表備註六）', '領域專業選修 機械設計領域 | 振動學 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '振動學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '領域專業選修 機械設計領域 | 振動學 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '其他專業選修', '進階課程（依115科目表備註六）', '其他專業選修 | 數值分析 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '數值分析'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '其他專業選修 | 數值分析 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '熱流領域', '進階課程（依115科目表備註六）', '熱流領域 | 燃燒學 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '燃燒學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '熱流領域 | 燃燒學 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '熱流領域', '進階課程（依115科目表備註六）', '熱流領域 | 中等熱傳學 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '中等熱傳學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '熱流領域 | 中等熱傳學 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '其他專業選修', '進階課程（依115科目表備註六）', '其他專業選修 | 機器人學 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '機器人學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '其他專業選修 | 機器人學 | 3.0'
  );
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 2, cur.id, s.id, NULL, 115, NULL, NULL, 3.0, 'elective', '其他專業選修', '進階課程（依115科目表備註六）', '其他專業選修 | 模態分析與應用 | 3.0', 'high'
FROM courses c
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
JOIN curricula cur ON cur.department_id = 2 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '機械工程學系' AND c.provider_unit_type = 'department' AND c.name = '模態分析與應用'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '其他專業選修 | 模態分析與應用 | 3.0'
  );

-- 3.3 補齊機械 115 program_requirements
DELETE FROM program_requirements WHERE department_id = 2 AND applicable_entry_year = 115;

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id
)
SELECT 2, v.yr, v.rtype, v.rcr, v.tval, v.unit, v.descr, s.id
FROM (
  SELECT 115 AS yr, 'graduation_credits' AS rtype, 128.0 AS rcr, NULL AS tval, NULL AS unit, '畢業總學分' AS descr UNION ALL
  SELECT 115, 'required_credits', 67.0, NULL, NULL, '系必修學分（「工程圖學」及「圖學習作」互為搭配課程）' UNION ALL
  SELECT 115, 'elective_credits', 36.0, NULL, NULL, '系選修學分' UNION ALL
  SELECT 115, 'general_education_credits', 25.0, NULL, NULL, '通識學分（人工智慧概論 1 學分及其他全人、英文、核心、多元課程 24 學分）' UNION ALL
  SELECT 115, 'own_professional_elective_min', 27.0, NULL, '學分', '系選修至少 27 學分，可從領域專業選修、其他專業選修及本系碩士班課程選修（「本系共同」及「學院共構」除外）。' UNION ALL
  SELECT 115, 'external_elective_max', 9.0, NULL, '學分', '他系課程至多 9 學分（含學院共構選修課程；通識、體育及全民國防教育軍事訓練選修課程不予列入）。' UNION ALL
  SELECT 115, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。' UNION ALL
  SELECT 115, 'english', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定'
) v
JOIN source_documents s ON s.department_id = 2 AND s.applicable_entry_year = 115
  AND s.path = 'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/6f6b35db-e4bd-4207-a99a-06a66927cdf3?subjectId=78881';

-- =====================================================================
-- 4. 人工智慧學系 (department_id = 7) 114–115 補齊備註與 115 選修課
-- =====================================================================

-- 4.1 登錄官網 115 必選修科目表並清理空殼 curricula (35, 37)
INSERT OR IGNORE INTO source_documents (
  path, file_name, document_kind, department_id, applicable_entry_year,
  academic_year, semester, sha256, byte_size, extracted_text, extraction_status, extraction_error
) VALUES (
  'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/3312715b-0bd3-490b-bed8-62611e6d75a5?subjectId=78881',
  '115學年度人工智慧學系大學部必選修科目表(官網版).pdf',
  'department_curriculum', 7, 115, NULL, NULL,
  '34637c3ae047a8b199bf5777c64c1be9d0a6f97e758c05ac2395c6eb3616ea7f',
  266416, NULL, 'vision_verified', NULL
);
DELETE FROM curricula WHERE department_id = 7 AND source_document_id IN (355, 357) AND NOT EXISTS (SELECT 1 FROM course_offerings co WHERE co.curriculum_id = curricula.id);

-- 4.2 補齊 AI 114 & 115 的 own_elective_min (33) 與 external_elective_max (10)，及 114-115 體育 0 學分
DELETE FROM program_requirements
WHERE department_id = 7 AND applicable_entry_year IN (114, 115)
  AND requirement_type IN ('own_elective_min', 'external_elective_max', 'physical_education');

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id
) VALUES
  (7, 114, 'own_elective_min', 33.0, '33', '學分', '必須至少修本系開設選修課程達 33 學分（資工系大三以上選修得認列最多 12 學分且不計入他系上限）。', 358),
  (7, 114, 'external_elective_max', 10.0, NULL, '學分', '選修他系課程至多承認 10 學分（通識、體育、軍訓不予列入；資工系大三以上認列上限 12 學分另計）。', 358),
  (7, 114, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。', 358),
  (7, 115, 'own_elective_min', 33.0, '33', '學分', '必須至少修本系開設選修課程達 33 學分（資工系大三以上選修得認列最多 12 學分且不計入他系上限）。', 359),
  (7, 115, 'external_elective_max', 10.0, NULL, '學分', '選修他系課程至多承認 10 學分（通識、體育、軍訓不予列入；資工系大三以上認列上限 12 學分另計）。', 359),
  (7, 115, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。', 359);

-- 4.3 補齊 AI 115 官網 PDF 列入但 doc 359 漏抽的選修課：普通物理學、有機化學、普通生物學（三選一），及健康資料管理與分析、語音處理、實習(2)、深度學習專題
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通物理學', 2.0, 'department', '人工智慧學系', '選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通物理學' AND provider_name = '人工智慧學系' AND provider_unit_type = 'department'
);
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 7, cur.id, s.id, NULL, 115, '上', '1', 2.0, 'elective', '選修', '三選修一（依115科目表備註1.(2)b）', '選修 | 普通物理學 | 2.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 359
JOIN curricula cur ON cur.department_id = 7 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '人工智慧學系' AND c.provider_unit_type = 'department' AND c.name = '普通物理學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 | 普通物理學 | 2.0 | 1-上'
  );
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '有機化學', 2.0, 'department', '人工智慧學系', '選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '有機化學' AND provider_name = '人工智慧學系' AND provider_unit_type = 'department'
);
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 7, cur.id, s.id, NULL, 115, '上', '1', 2.0, 'elective', '選修', '三選修一（依115科目表備註1.(2)b）', '選修 | 有機化學 | 2.0 | 1-上', 'high'
FROM courses c
JOIN source_documents s ON s.id = 359
JOIN curricula cur ON cur.department_id = 7 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '人工智慧學系' AND c.provider_unit_type = 'department' AND c.name = '有機化學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 | 有機化學 | 2.0 | 1-上'
  );
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '普通生物學', 2.0, 'department', '人工智慧學系', '選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '普通生物學' AND provider_name = '人工智慧學系' AND provider_unit_type = 'department'
);
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 7, cur.id, s.id, NULL, 115, '下', '1', 2.0, 'elective', '選修', '三選修一（依115科目表備註1.(2)b）', '選修 | 普通生物學 | 2.0 | 1-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 359
JOIN curricula cur ON cur.department_id = 7 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '人工智慧學系' AND c.provider_unit_type = 'department' AND c.name = '普通生物學'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 | 普通生物學 | 2.0 | 1-下'
  );
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '健康資料管理與分析', 3.0, 'department', '人工智慧學系', '選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '健康資料管理與分析' AND provider_name = '人工智慧學系' AND provider_unit_type = 'department'
);
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 7, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '選修', NULL, '選修 | 健康資料管理與分析 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 359
JOIN curricula cur ON cur.department_id = 7 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '人工智慧學系' AND c.provider_unit_type = 'department' AND c.name = '健康資料管理與分析'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 | 健康資料管理與分析 | 3.0 | 3-下'
  );
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '語音處理', 3.0, 'department', '人工智慧學系', '選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '語音處理' AND provider_name = '人工智慧學系' AND provider_unit_type = 'department'
);
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 7, cur.id, s.id, NULL, 115, '下', '3', 3.0, 'elective', '選修', NULL, '選修 | 語音處理 | 3.0 | 3-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 359
JOIN curricula cur ON cur.department_id = 7 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '人工智慧學系' AND c.provider_unit_type = 'department' AND c.name = '語音處理'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 | 語音處理 | 3.0 | 3-下'
  );
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '實習(2)', 4.0, 'department', '人工智慧學系', '選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '實習(2)' AND provider_name = '人工智慧學系' AND provider_unit_type = 'department'
);
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 7, cur.id, s.id, NULL, 115, '下', '4', 4.0, 'elective', '選修', NULL, '選修 | 實習(2) | 4.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 359
JOIN curricula cur ON cur.department_id = 7 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '人工智慧學系' AND c.provider_unit_type = 'department' AND c.name = '實習(2)'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 | 實習(2) | 4.0 | 4-下'
  );
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '深度學習專題', 3.0, 'department', '人工智慧學系', '選修'
WHERE NOT EXISTS (
  SELECT 1 FROM courses WHERE course_code IS NULL AND name = '深度學習專題' AND provider_name = '人工智慧學系' AND provider_unit_type = 'department'
);
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, semester, grade_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 7, cur.id, s.id, NULL, 115, '下', '4', 3.0, 'elective', '選修', NULL, '選修 | 深度學習專題 | 3.0 | 4-下', 'high'
FROM courses c
JOIN source_documents s ON s.id = 359
JOIN curricula cur ON cur.department_id = 7 AND cur.applicable_entry_year = 115 AND cur.source_document_id = s.id
WHERE c.course_code IS NULL AND c.provider_name = '人工智慧學系' AND c.provider_unit_type = 'department' AND c.name = '深度學習專題'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.source_document_id = s.id AND co.course_id = c.id AND co.raw_text = '選修 | 深度學習專題 | 3.0 | 4-下'
  );

COMMIT;
