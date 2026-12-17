-- 通識課程表 112–115 資料清理與學分補齊（冪等）。
-- 來源：
--   - source_document_id = 685 (通識課表/113/113-2_113學年度下學期通識課程表.pdf)：
--     p.2 核心課程 11.「管理與現代社會」表格欄寬換行「兼任教 | 師」誤併入課名為「管理與現代社會 師」。
--   - source_document_id = 682 (通識課表/112/112-1_112學年度上學期通識課程表.pdf)
--     對照 source_document_id = 683 (112-2 通識課程表 p.6-7 明確標註微學分 0.3/0.4 及多元選修每門 2 學分)
--     與 courses.credits：補齊 112-1 cross_domain 10 門課程之 course_offerings.credits。
--   註：english 領域（基礎英文（A）/（B）、英文閱讀與寫作）依原簡章「合計6學分，未列單科學分」，保留 credits IS NULL。

BEGIN;

-- =========================================================================
-- 1. 修正 113-2 通識核心課「管理與現代社會 師」斷行雜訊（doc 685）
--    將 course_offerings.course_id 指回正規課程「管理與現代社會」（general_center），
--    並清除無關聯之殘留 courses 列，避免重複建課或違反 UNIQUE 約束。
-- =========================================================================
INSERT INTO courses (course_code, name, credits, provider_name, provider_unit_type)
SELECT NULL, '管理與現代社會', 3.0, '通識中心', 'general_center'
WHERE NOT EXISTS (
  SELECT 1 FROM courses
  WHERE name = '管理與現代社會' AND provider_unit_type = 'general_center'
);

UPDATE course_offerings
SET course_id = (
  SELECT id FROM courses
  WHERE name = '管理與現代社會' AND provider_unit_type = 'general_center'
  ORDER BY id
  LIMIT 1
)
WHERE source_document_id = 685
  AND academic_year = 113
  AND semester = '2'
  AND category = 'core_civic_social'
  AND course_id IN (
    SELECT id FROM courses
    WHERE name = '管理與現代社會 師' AND provider_unit_type = 'general_center'
  )
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings existing
    WHERE existing.course_id = (
      SELECT id FROM courses
      WHERE name = '管理與現代社會' AND provider_unit_type = 'general_center'
      ORDER BY id
      LIMIT 1
    )
    AND existing.source_document_id = course_offerings.source_document_id
    AND COALESCE(existing.raw_text, '') = COALESCE(course_offerings.raw_text, '')
  );

DELETE FROM courses
WHERE name = '管理與現代社會 師'
  AND provider_unit_type = 'general_center'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.course_id = courses.id
  );

-- =========================================================================
-- 2. 補齊 112-1 通識多元跨域學習（cross_domain）10 門缺漏之 course_offerings.credits
--    對照 112-2 通識課程表（doc 683）及 courses.credits：
--    - 服務學習(一)(三)(四)(五)、ESG、田野調查：0.3 學分
--    - 服務學習(二)(六)、臺灣戰後經濟發展：0.4 學分
--    - 正念減壓與情緒管理：2.0 學分
-- =========================================================================
UPDATE course_offerings
SET credits = CASE (SELECT c.name FROM courses c WHERE c.id = course_offerings.course_id)
  WHEN '服務學習與營隊活動導論 (一) USR與SDGs' THEN 0.3
  WHEN '服務學習與營隊活動導論 (二)活動規劃' THEN 0.4
  WHEN '服務學習與營隊活動導論 (三)企劃撰寫與文宣' THEN 0.3
  WHEN '服務學習與營隊活動導論 (四)法律與團隊經營' THEN 0.3
  WHEN '服務學習與營隊活動導論 (五)口語表達與溝通技巧' THEN 0.3
  WHEN '服務學習與營隊活動導論 (六)影像紀錄' THEN 0.4
  WHEN '臺灣戰後經濟發展與台塑 企業的成長' THEN 0.4
  WHEN '環境、社會、治理－台塑 企業的實踐' THEN 0.3
  WHEN '正念減壓與情緒管理' THEN 2.0
  WHEN '田野調查：跨領域應用與 實作' THEN 0.3
  ELSE credits
END
WHERE source_document_id = 682
  AND academic_year = 112
  AND semester = '1'
  AND category = 'cross_domain'
  AND credits IS NULL
  AND course_id IN (
    SELECT id FROM courses
    WHERE provider_unit_type = 'general_center'
      AND name IN (
        '服務學習與營隊活動導論 (一) USR與SDGs',
        '服務學習與營隊活動導論 (二)活動規劃',
        '服務學習與營隊活動導論 (三)企劃撰寫與文宣',
        '服務學習與營隊活動導論 (四)法律與團隊經營',
        '服務學習與營隊活動導論 (五)口語表達與溝通技巧',
        '服務學習與營隊活動導論 (六)影像紀錄',
        '臺灣戰後經濟發展與台塑 企業的成長',
        '環境、社會、治理－台塑 企業的實踐',
        '正念減壓與情緒管理',
        '田野調查：跨領域應用與 實作'
      )
  );

COMMIT;
