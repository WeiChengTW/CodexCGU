-- Engineering College (departments 1, 2, 3, 4, 6) curriculum & rule fixes
-- Backed strictly by original brochure PDFs and source_documents.extracted_text.
-- Scanned / missing PDFs (Dept 2 Y115, Dept 5 Y112-115, Dept 6 Y112-114) are NOT guessed.
-- Idempotent: safe to run multiple times without duplicating rows or altering counts.

BEGIN;

-- =====================================================================
-- 1. 化工與材料工程學系 (department_id = 1)
-- =====================================================================

-- 1.1 Y113 (doc_id=2): PDF 備註 1.(3) 載明 AI 1 學分 + 英文/核心/多元 28 學分 = 通識 29 學分
UPDATE curricula
SET general_education_credits = 29.0
WHERE department_id = 1 AND applicable_entry_year = 113 AND source_document_id = 2;

UPDATE program_requirements
SET required_credits = 29.0
WHERE department_id = 1 AND applicable_entry_year = 113 AND source_document_id = 2
  AND requirement_type = 'general_education_credits';

-- 1.2 Y112-115 (doc_id=1,2,5,7): 學院共構「英語口說與報告(1)(2)」原為 requirement='unknown'，修正為選修
UPDATE course_offerings
SET requirement = 'elective', category = '選修 學院共構'
WHERE source_document_id IN (1, 2, 5, 7)
  AND course_id IN (57, 58)
  AND requirement = 'unknown';

UPDATE courses
SET category = '選修 學院共構'
WHERE id IN (57, 58) AND provider_name = '化工與材料工程學系';

-- 1.3 Y115 (doc_id=7): 補齊「物理冶金」及備註 3 碩士班進階課程（並新增標準用字「超臨界流體理論與實務」）
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, '超臨界流體理論與實務', 3.0, 'department', '化工與材料工程學系', '三大領域專業選修 綠色製程'
WHERE NOT EXISTS (
  SELECT 1 FROM courses
  WHERE course_code IS NULL AND name = '超臨界流體理論與實務'
    AND provider_name = '化工與材料工程學系' AND provider_unit_type = 'department'
);

-- Y115 備註 1.(2)① 材料工程組必選修碩士班課程「物理冶金」
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 1, 4, 7, NULL, 115, 'elective', '材料科技',
       '碩士班課程，材料工程組必選修（依115必選修科目表備註1）',
       '備註1.(2) 材料工程組至少選修「材料科技」領域課程5門，其中碩士班課程「物理冶金」為必選修。',
       'high'
FROM courses c
WHERE c.provider_name = '化工與材料工程學系' AND c.name = '物理冶金'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co
    WHERE co.source_document_id = 7 AND co.course_id = c.id AND co.category = '材料科技'
  );

-- Y115 備註 3 碩士班卓越畢業生進階課程（10 門，領域依 Y114 doc_id=5 原表歸屬）
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT c.id, 1, 4, 7, NULL, 115, v.credits, 'elective', v.category,
       '碩士班卓越畢業生進階課程（依115必選修科目表備註3）',
       '備註3 碩士班卓越畢業生進階課程：' || v.name,
       'high'
FROM (
  SELECT '儀控系統設計' AS name, 3.0 AS credits, '三大領域專業選修 綠色製程' AS category UNION ALL
  SELECT '高等程序控制', 3.0, '三大領域專業選修 綠色製程' UNION ALL
  SELECT '超臨界流體理論與實務', 3.0, '三大領域專業選修 綠色製程' UNION ALL
  SELECT '化工製程模擬實務', 3.0, '三大領域專業選修 綠色製程' UNION ALL
  SELECT '陶瓷材料', 3.0, '材料科技' UNION ALL
  SELECT '生物醫學材料', 3.0, '材料科技' UNION ALL
  SELECT '能源技術概論', 3.0, '材料科技' UNION ALL
  SELECT '太陽光電技術', 3.0, '材料科技' UNION ALL
  SELECT '微生物應用工業', 3.0, '生化科技' UNION ALL
  SELECT '生化工程概論', 3.0, '生化科技'
) v
JOIN courses c ON c.provider_name = '化工與材料工程學系' AND c.name = v.name
WHERE NOT EXISTS (
  SELECT 1 FROM course_offerings co
  WHERE co.source_document_id = 7 AND co.course_id = c.id AND co.category = v.category
);

-- =====================================================================
-- 2. 機械工程學系 (department_id = 2)
-- =====================================================================

-- 2.1 Y112-113 (doc_id=42,43): 修正欄寬錯位字樣「院選共修構」 -> 「選修 學院共構」
UPDATE course_offerings
SET category = '選修 學院共構'
WHERE source_document_id IN (42, 43) AND category = '院選共修構';

UPDATE courses
SET category = '選修 學院共構'
WHERE id IN (162, 163) AND provider_name = '機械工程學系' AND category = '院選共修構';

-- 2.2 Y113 (doc_id=43): 依 PDF 備註 1.(1)(2) 補齊系定專業選修 18 學分、一般選修（含他系/學院共構）上限 16 學分
DELETE FROM program_requirements
WHERE department_id = 2 AND applicable_entry_year = 113 AND source_document_id = 43
  AND requirement_type IN ('own_professional_elective_min', 'external_elective_max');

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id
) VALUES
  (2, 113, 'own_professional_elective_min', 18.0, NULL, '學分', '系定專業選修 18 學分，可從領域專業選修及其他專業選修中任意選修。', 43),
  (2, 113, 'external_elective_max', 16.0, NULL, '學分', '一般選修 16 學分，可採計他系及學院共構課程。通識、體育及軍訓選修除外。', 43);

-- 2.3 Y114 (doc_id=44): 依 PDF 備註 1.(1)(2)(3) 補齊系選修至少 25 學分、他系課程至多 9 學分
DELETE FROM program_requirements
WHERE department_id = 2 AND applicable_entry_year = 114 AND source_document_id = 44
  AND requirement_type IN ('own_professional_elective_min', 'external_elective_max');

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id
) VALUES
  (2, 114, 'own_professional_elective_min', 25.0, NULL, '學分', '系選修至少 25 學分，可從領域專業選修、其他專業選修及本系碩士班課程選修（「本系共同」及「學院共構」除外）。', 44),
  (2, 114, 'external_elective_max', 9.0, NULL, '學分', '他系課程至多 9 學分（含學院共構選修課程；通識、體育及軍訓選修不予列入）。', 44);

-- 2.4 Y114 (doc_id=44): 原 PDF 中「超大型積體電路設計導論」起至「非破壞檢測原理與實務」屬「其他專業選修」，解析誤併入「熱流領域」
UPDATE course_offerings
SET category = '其他專業選修'
WHERE source_document_id = 44
  AND category = '熱流領域'
  AND course_id IN (151, 164, 165, 166, 167, 168, 169, 170, 171, 172, 173, 174, 175, 176, 177, 178, 179, 180, 181, 182, 185);

-- 2.5 Y114 (doc_id=44): 補回第 2 頁漏抽之 4 門選修課程
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, credits, requirement, category, raw_text, extraction_confidence
)
SELECT c.id, 2, 7, 44, NULL, 114, v.credits, 'elective', v.category, v.raw_text, 'high'
FROM (
  SELECT 183 AS cid, 3.0 AS credits, '其他專業選修' AS category, '其他專業選修 | 最佳化設計與原理 | 3' AS raw_text UNION ALL
  SELECT 184, 3.0, '其他專業選修', '其他專業選修 | 學士專題研究(3) | 3' UNION ALL
  SELECT 162, 2.0, '選修 學院共構', '學院共構選修 | 英語口說與報告(1) | 2' UNION ALL
  SELECT 163, 2.0, '選修 學院共構', '學院共構選修 | 英語口說與報告(2) | 2'
) v
JOIN courses c ON c.id = v.cid
WHERE NOT EXISTS (
  SELECT 1 FROM course_offerings co
  WHERE co.source_document_id = 44 AND co.course_id = c.id AND co.category = v.category
);

-- =====================================================================
-- 3. 生物醫學工程學系 (department_id = 3)
-- =====================================================================

-- 3.0 清理錯拼及康熙部首異體字課程對照
UPDATE courses
SET name = '電子學實驗'
WHERE id = 264 AND provider_name = '生物醫學工程學系' AND name = '電子學實驗Electronics Laboratory';

-- 將 doc_id=88,91 中的「快速成型實驗Rapid Prototyping Labs」(263) 指回標準名稱「快速成型實驗」(236)
UPDATE course_offerings
SET course_id = 236
WHERE source_document_id IN (88, 91) AND course_id = 263
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co2
    WHERE co2.source_document_id = course_offerings.source_document_id
      AND co2.course_id = 236 AND co2.raw_text = course_offerings.raw_text
  );

DELETE FROM courses
WHERE id = 263 AND provider_name = '生物醫學工程學系'
  AND NOT EXISTS (SELECT 1 FROM course_offerings WHERE course_id = 263);

-- 將 doc_id=93 中的康熙部首 course_id (265..276) 指回標準 UTF-8 course_id
UPDATE course_offerings SET course_id = 190 WHERE source_document_id = 93 AND course_id = 265;
UPDATE course_offerings SET course_id = 191 WHERE source_document_id = 93 AND course_id = 266;
UPDATE course_offerings SET course_id = 193 WHERE source_document_id = 93 AND course_id = 267;
UPDATE course_offerings SET course_id = 195 WHERE source_document_id = 93 AND course_id = 268;
UPDATE course_offerings SET course_id = 259 WHERE source_document_id = 93 AND course_id = 269;
UPDATE course_offerings SET course_id = 201 WHERE source_document_id = 93 AND course_id = 270;
UPDATE course_offerings SET course_id = 210 WHERE source_document_id = 93 AND course_id = 271;
UPDATE course_offerings SET course_id = 214 WHERE source_document_id = 93 AND course_id = 272;
UPDATE course_offerings SET course_id = 260 WHERE source_document_id = 93 AND course_id = 273;
UPDATE course_offerings SET course_id = 225 WHERE source_document_id = 93 AND course_id = 274;
UPDATE course_offerings SET course_id = 238 WHERE source_document_id = 93 AND course_id = 275;
UPDATE course_offerings SET course_id = 218 WHERE source_document_id = 93 AND course_id = 276;

DELETE FROM courses
WHERE id BETWEEN 265 AND 276 AND provider_name = '生物醫學工程學系'
  AND NOT EXISTS (SELECT 1 FROM course_offerings WHERE course_id = courses.id);

-- 補入醫工系缺漏於 courses 表之課程：「程式設計與演算法」、「機器學習概論」
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT NULL, v.name, 3.0, 'department', '生物醫學工程學系', v.category
FROM (
  SELECT '程式設計與演算法' AS name, '生醫資訊與影像' AS category UNION ALL
  SELECT '機器學習概論', '生醫資訊與影像'
) v
WHERE NOT EXISTS (
  SELECT 1 FROM courses
  WHERE course_code IS NULL AND name = v.name
    AND provider_name = '生物醫學工程學系' AND provider_unit_type = 'department'
);

-- 3.1 Y112 (doc_id=85): 修正直書斷字類別名稱
UPDATE course_offerings
SET category = '醫療機電與力學'
WHERE source_document_id = 85 AND category = '核心專';

UPDATE course_offerings
SET category = '生醫材料與感測'
WHERE source_document_id = 85 AND category IN ('業領', '域');

-- 3.2 Y113 (doc_id=88): 修正反轉英文亂碼 category（依 PDF 頁面位置逐筆核對）
UPDATE course_offerings SET category = '必修'
WHERE source_document_id = 88 AND category = 'sesruoc修yr必oslupmoC';

UPDATE course_offerings SET category = '必選(三選一)'
WHERE source_document_id = 88 AND category = '必選(三選一)CompulsoryCourses(ChooseOneofThreeOptions)';

UPDATE course_offerings SET category = '醫療機電與力學'
WHERE source_document_id = 88 AND category = 'sesru修oc選evitcelE 學院共構Collegeco-constructedCourses';

UPDATE course_offerings SET category = '生醫材料與感測'
WHERE source_document_id = 88 AND category IN (
  'sesruoC修e選vit域ce領lE業la gnisne測s-o感iB與d料na材sla醫ir生etamoiB',
  'n專o心iss核eforP',
  'eroC'
);

UPDATE course_offerings SET category = '生醫資訊與影像'
WHERE source_document_id = 88 AND category = 'gnigamId像na影s與cita訊m資ro醫fn生IlacidemoiB';

-- Y113 (doc_id=88): 補齊原 PDF 漏抽之必修（9 門 21 學分，合計 59 學分）及學院共構/領域選修
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, credits, requirement, category, raw_text, extraction_confidence
)
SELECT c.id, 3, 13, 88, NULL, 113, v.credits, v.requirement, v.category, v.raw_text, 'high'
FROM (
  SELECT '工程數學( 微分方程)' AS name, 3.0 AS credits, 'required' AS requirement, '必修' AS category, '必修 | 工程數學( 微分方程) | 3' AS raw_text UNION ALL
  SELECT '基礎細胞分子生物學', 3.0, 'required', '必修', '必修 | 基礎細胞分子生物學 | 3' UNION ALL
  SELECT '材料科學導論', 3.0, 'required', '必修', '必修 | 材料科學導論 | 3' UNION ALL
  SELECT '臨床工程概論', 1.0, 'required', '必修', '必修 | 臨床工程概論 | 1' UNION ALL
  SELECT '醫工概論-創意實作(1)', 2.0, 'required', '必修', '必修 | 醫工概論-創意實作(1) | 2' UNION ALL
  SELECT '醫工概論-創意實作(2)', 2.0, 'required', '必修', '必修 | 醫工概論-創意實作(2) | 2' UNION ALL
  SELECT '工程數學(線性代數)', 3.0, 'required', '必修', '必修 | 工程數學(線性代數) | 3' UNION ALL
  SELECT '醫材專利與法規', 2.0, 'required', '必修', '必修 | 醫材專利與法規 | 2' UNION ALL
  SELECT '生醫科技創新設計', 2.0, 'required', '必修', '必修 | 生醫科技創新設計 | 2' UNION ALL
  SELECT '英語口說與報告(1)', 2.0, 'elective', '選修 學院共構課程', '選修 | 學院共構 | 英語口說與報告(1) | 2' UNION ALL
  SELECT '英語口說與報告(2)', 2.0, 'elective', '選修 學院共構課程', '選修 | 學院共構 | 英語口說與報告(2) | 2' UNION ALL
  SELECT '材料與力學實驗', 1.0, 'elective', '醫療機電與力學', '醫療機電與力學 | 材料與力學實驗 | 1' UNION ALL
  SELECT '電子學實驗(1)', 1.0, 'elective', '醫療機電與力學', '醫療機電與力學 | 電子學實驗(1) | 1' UNION ALL
  SELECT '輔具開發與植體設計', 3.0, 'elective', '醫療機電與力學', '醫療機電與力學 | *輔具開發與植體設計 | 3' UNION ALL
  SELECT '生物力學導論', 3.0, 'elective', '醫療機電與力學', '醫療機電與力學 | 生物力學導論 | 3' UNION ALL
  SELECT '生醫訊號處理', 3.0, 'elective', '醫療機電與力學', '醫療機電與力學 | *生醫訊號處理 | 3' UNION ALL
  SELECT '骨科實驗力學', 3.0, 'elective', '醫療機電與力學', '醫療機電與力學 | *骨科實驗力學 | 3' UNION ALL
  SELECT '人因工程概論', 2.0, 'elective', '醫療機電與力學', '醫療機電與力學 | 人因工程概論 | 2' UNION ALL
  SELECT '電子學實驗(2)', 1.0, 'elective', '醫療機電與力學', '醫療機電與力學 | 電子學實驗(2) | 1' UNION ALL
  SELECT '聽力維護與噪音控制', 3.0, 'elective', '醫療機電與力學', '醫療機電與力學 | *聽力維護與噪音控制 | 3' UNION ALL
  SELECT '醫療器材品質認證', 3.0, 'elective', '醫療機電與力學', '醫療機電與力學 | *醫療器材品質認證 | 3' UNION ALL
  SELECT '高分子材料導論', 2.0, 'elective', '生醫材料與感測', '生醫材料與感測 | 高分子材料導論 | 2' UNION ALL
  SELECT '生醫材料概論', 3.0, 'elective', '生醫材料與感測', '生醫材料與感測 | 生醫材料概論 | 3' UNION ALL
  SELECT '奈米生物技術之醫學應用', 2.0, 'elective', '生醫材料與感測', '生醫材料與感測 | *奈米生物技術之醫學應用 | 2' UNION ALL
  SELECT '材料與力學實驗', 1.0, 'elective', '生醫材料與感測', '生醫材料與感測 | 材料與力學實驗 | 1' UNION ALL
  SELECT '控制釋放技術', 3.0, 'elective', '生醫材料與感測', '生醫材料與感測 | *控制釋放技術 | 3' UNION ALL
  SELECT '生醫材料分析方法(含實驗)', 1.0, 'elective', '生醫材料與感測', '生醫材料與感測 | *生醫材料分析方法(含實驗) | 1' UNION ALL
  SELECT '醫療器材品質認證', 3.0, 'elective', '生醫材料與感測', '生醫材料與感測 | *醫療器材品質認證 | 3' UNION ALL
  SELECT '程式設計與演算法', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | 程式設計與演算法 | 3' UNION ALL
  SELECT '生物資訊設計', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | 生物資訊設計 | 3' UNION ALL
  SELECT '資料結構與演算法(2)', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | 資料結構與演算法(2) | 3' UNION ALL
  SELECT '生醫訊號處理', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | *生醫訊號處理 | 3' UNION ALL
  SELECT '精準醫療與生醫資訊', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | *精準醫療與生醫資訊 | 3' UNION ALL
  SELECT '電子學實驗(1)', 1.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | 電子學實驗(1) | 1' UNION ALL
  SELECT '機器學習與其醫學應用', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | *機器學習與其醫學應用 | 3' UNION ALL
  SELECT '醫學影像與AI診斷', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | *醫學影像與AI診斷 | 3'
) v
JOIN courses c ON c.provider_name = '生物醫學工程學系' AND c.name = v.name
WHERE NOT EXISTS (
  SELECT 1 FROM course_offerings co
  WHERE co.source_document_id = 88 AND co.course_id = c.id AND co.category = v.category
);

-- 3.3 Y114 (doc_id=91): 修正「核心專業」、「領域」、「選修」錯割 category -> 「生醫材料與感測」，補齊漏抽必選修
UPDATE course_offerings
SET category = '生醫材料與感測'
WHERE source_document_id = 91 AND category IN ('核心專業', '領域', '選修');

INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, credits, requirement, category, raw_text, extraction_confidence
)
SELECT c.id, 3, 15, 91, NULL, 114, v.credits, v.requirement, v.category, v.raw_text, 'high'
FROM (
  SELECT '工程數學( 微分方程)' AS name, 3.0 AS credits, 'required' AS requirement, '必修' AS category, '必修 | 工程數學( 微分方程) | 3' AS raw_text UNION ALL
  SELECT '基礎細胞分子生物學', 3.0, 'required', '必修', '必修 | 基礎細胞分子生物學 | 3' UNION ALL
  SELECT '材料科學導論', 3.0, 'required', '必修', '必修 | 材料科學導論 | 3' UNION ALL
  SELECT '臨床工程概論', 1.0, 'required', '必修', '必修 | 臨床工程概論 | 1' UNION ALL
  SELECT '醫工概論-創意實作(1)', 2.0, 'required', '必修', '必修 | 醫工概論-創意實作(1) | 2' UNION ALL
  SELECT '醫工概論-創意實作(2)', 2.0, 'required', '必修', '必修 | 醫工概論-創意實作(2) | 2' UNION ALL
  SELECT '工程數學(線性代數)', 3.0, 'required', '必修', '必修 | 工程數學(線性代數) | 3' UNION ALL
  SELECT '醫材專利與法規', 2.0, 'required', '必修', '必修 | 醫材專利與法規 | 2' UNION ALL
  SELECT '生醫科技創新設計', 2.0, 'required', '必修', '必修 | 生醫科技創新設計 | 2' UNION ALL
  SELECT '英語口說與報告(1)', 2.0, 'elective', '選修 學院共構課程', '選修 | 學院共構 | 英語口說與報告(1) | 2' UNION ALL
  SELECT '英語口說與報告(2)', 2.0, 'elective', '選修 學院共構課程', '選修 | 學院共構 | 英語口說與報告(2) | 2' UNION ALL
  SELECT '生醫訊號處理', 3.0, 'elective', '醫療機電與力學', '醫療機電與力學 | *生醫訊號處理 | 3' UNION ALL
  SELECT '骨科實驗力學', 3.0, 'elective', '醫療機電與力學', '醫療機電與力學 | *骨科實驗力學 | 3' UNION ALL
  SELECT '人因工程概論', 2.0, 'elective', '醫療機電與力學', '醫療機電與力學 | 人因工程概論 | 2' UNION ALL
  SELECT '生物力學導論', 3.0, 'elective', '醫療機電與力學', '醫療機電與力學 | 生物力學導論 | 3' UNION ALL
  SELECT '醫療器材品質認證', 3.0, 'elective', '醫療機電與力學', '醫療機電與力學 | *醫療器材品質認證 | 3' UNION ALL
  SELECT '高分子材料導論', 2.0, 'elective', '生醫材料與感測', '生醫材料與感測 | 高分子材料導論 | 2' UNION ALL
  SELECT '生醫材料概論', 3.0, 'elective', '生醫材料與感測', '生醫材料與感測 | 生醫材料概論 | 3' UNION ALL
  SELECT '奈米生物技術之醫學應用', 2.0, 'elective', '生醫材料與感測', '生醫材料與感測 | *奈米生物技術之醫學應用 | 2' UNION ALL
  SELECT '控制釋放技術', 3.0, 'elective', '生醫材料與感測', '生醫材料與感測 | *控制釋放技術 | 3' UNION ALL
  SELECT '生醫材料分析方法(含實驗)', 1.0, 'elective', '生醫材料與感測', '生醫材料與感測 | *生醫材料分析方法(含實驗) | 1' UNION ALL
  SELECT '生醫感測', 3.0, 'elective', '生醫材料與感測', '生醫材料與感測 | *生醫感測 | 3' UNION ALL
  SELECT '醫療器材品質認證', 3.0, 'elective', '生醫材料與感測', '生醫材料與感測 | *醫療器材品質認證 | 3' UNION ALL
  SELECT '程式設計與演算法', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | 程式設計與演算法 | 3' UNION ALL
  SELECT '生物資訊設計', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | 生物資訊設計 | 3' UNION ALL
  SELECT '機器學習概論', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | 機器學習概論 | 3' UNION ALL
  SELECT '生醫訊號處理', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | *生醫訊號處理 | 3' UNION ALL
  SELECT '精準醫療與生醫資訊', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | *精準醫療與生醫資訊 | 3' UNION ALL
  SELECT '醫學影像與AI診斷', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | *醫學影像與AI診斷 | 3' UNION ALL
  SELECT '機器學習與其醫學應用', 3.0, 'elective', '生醫資訊與影像', '生醫資訊與影像 | *機器學習與其醫學應用 | 3'
) v
JOIN courses c ON c.provider_name = '生物醫學工程學系' AND c.name = v.name
WHERE NOT EXISTS (
  SELECT 1 FROM course_offerings co
  WHERE co.source_document_id = 91 AND co.course_id = c.id AND co.category = v.category
);

-- 3.4 Y115 (doc_id=93): 補齊通識 25 學分、修正「選修 學院共構」/「核心專業領域」誤標為「再生創新醫材領域」、補齊漏抽必選修
UPDATE curricula
SET general_education_credits = 25.0
WHERE department_id = 3 AND applicable_entry_year = 115 AND source_document_id = 93;

DELETE FROM program_requirements
WHERE department_id = 3 AND applicable_entry_year = 115 AND source_document_id = 93
  AND requirement_type = 'general_education_credits';

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id
) VALUES (3, 115, 'general_education_credits', 25.0, NULL, NULL, '通識學分', 93);

UPDATE course_offerings
SET category = '再生創新醫材領域'
WHERE source_document_id = 93
  AND category IN ('選修 學院共構', '核心專業領域');

INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, credits, requirement, category, raw_text, extraction_confidence
)
SELECT c.id, 3, 16, 93, NULL, 115, v.credits, v.requirement, v.category, v.raw_text, 'high'
FROM (
  SELECT '工程數學( 微分方程)' AS name, 3.0 AS credits, 'required' AS requirement, '必修' AS category, '必修 | 工程數學( 微分方程) | 3' AS raw_text UNION ALL
  SELECT '基礎細胞分子生物學', 3.0, 'required', '必修', '必修 | 基礎細胞分子生物學 | 3' UNION ALL
  SELECT '材料科學導論', 3.0, 'required', '必修', '必修 | 材料科學導論 | 3' UNION ALL
  SELECT '臨床工程概論', 1.0, 'required', '必修', '必修 | 臨床工程概論 | 1' UNION ALL
  SELECT '醫工概論-創意實作(1)', 2.0, 'required', '必修', '必修 | 醫工概論-創意實作(1) | 2' UNION ALL
  SELECT '醫工概論-創意實作(2)', 2.0, 'required', '必修', '必修 | 醫工概論-創意實作(2) | 2' UNION ALL
  SELECT '工程數學(線性代數)', 3.0, 'required', '必修', '必修 | 工程數學(線性代數) | 3' UNION ALL
  SELECT '醫材專利與法規', 2.0, 'required', '必修', '必修 | 醫材專利與法規 | 2' UNION ALL
  SELECT '生醫科技創新設計', 2.0, 'required', '必修', '必修 | 生醫科技創新設計 | 2' UNION ALL
  SELECT '英語口說與報告(1)', 2.0, 'elective', '選修 學院共構課程', '選修 | 學院共構 | 英語口說與報告(1) | 2' UNION ALL
  SELECT '英語口說與報告(2)', 2.0, 'elective', '選修 學院共構課程', '選修 | 學院共構 | 英語口說與報告(2) | 2' UNION ALL
  SELECT '高分子材料導論', 2.0, 'elective', '再生創新醫材領域', '再生創新醫材領域 | 高分子材料導論 | 2' UNION ALL
  SELECT '生醫材料概論', 3.0, 'elective', '再生創新醫材領域', '再生創新醫材領域 | 生醫材料概論 | 3' UNION ALL
  SELECT '人因工程概論', 2.0, 'elective', '再生創新醫材領域', '再生創新醫材領域 | 人因工程概論 | 2' UNION ALL
  SELECT '生物力學導論', 3.0, 'elective', '再生創新醫材領域', '再生創新醫材領域 | 生物力學導論 | 3' UNION ALL
  SELECT '程式設計與演算法', 3.0, 'elective', '精準數位診斷領域', '精準數位診斷領域 | 程式設計與演算法 | 3' UNION ALL
  SELECT '機器學習概論', 3.0, 'elective', '精準數位診斷領域', '精準數位診斷領域 | 機器學習概論 | 3'
) v
JOIN courses c ON c.provider_name = '生物醫學工程學系' AND c.name = v.name
WHERE NOT EXISTS (
  SELECT 1 FROM course_offerings co
  WHERE co.source_document_id = 93 AND co.course_id = c.id AND co.category = v.category
);

-- 3.5 醫工系 Y112-115 (doc_id=85,88,91,93): 補齊系選修最低學分、外系選修上限、專業領域定義與備註規定
DELETE FROM program_requirements
WHERE department_id = 3 AND applicable_entry_year IN (112, 113, 114, 115)
  AND requirement_type IN (
    'department_elective_minimum', 'external_elective_max', 'elective_domain',
    'physical_education', 'deep_cultivation', 'field_rule_note'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id
) VALUES
  -- Y112 (doc_id=85)
  (3, 112, 'department_elective_minimum', 30.0, NULL, '學分', '系選修至少 30 學分；二個核心專業領域合計至少 23 學分（跨領域僅擇一認列）。', 85),
  (3, 112, 'external_elective_max', 10.0, NULL, '學分', '至多承認外系 10 學分（含學院共構選修；通識、體育選修及軍訓不予列入）。', 85),
  (3, 112, 'elective_domain', NULL, '醫療機電與力學', NULL, '系選修領域：醫療機電與力學', 85),
  (3, 112, 'elective_domain', NULL, '生醫材料與感測', NULL, '系選修領域：生醫材料與感測', 85),
  (3, 112, 'elective_domain', NULL, '生醫資訊與影像', NULL, '系選修領域：生醫資訊與影像', 85),
  (3, 112, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。', 85),
  (3, 112, 'deep_cultivation', 0.0, NULL, '學分', '深耕學園必修 0 學分。', 85),
  -- Y113 (doc_id=88)
  (3, 113, 'department_elective_minimum', 30.0, NULL, '學分', '系選修至少 30 學分；二個核心專業領域合計至少 23 學分（跨領域僅擇一認列）。', 88),
  (3, 113, 'external_elective_max', 10.0, NULL, '學分', '至多承認外系 10 學分（含學院共構選修；通識、體育選修及軍訓不予列入）。', 88),
  (3, 113, 'elective_domain', NULL, '醫療機電與力學', NULL, '系選修領域：醫療機電與力學', 88),
  (3, 113, 'elective_domain', NULL, '生醫材料與感測', NULL, '系選修領域：生醫材料與感測', 88),
  (3, 113, 'elective_domain', NULL, '生醫資訊與影像', NULL, '系選修領域：生醫資訊與影像', 88),
  (3, 113, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。', 88),
  (3, 113, 'deep_cultivation', 0.0, NULL, '學分', '深耕學園必修 0 學分。', 88),
  -- Y114 (doc_id=91)
  (3, 114, 'department_elective_minimum', 30.0, NULL, '學分', '系選修至少 30 學分；二個核心專業領域合計至少 23 學分（跨領域僅擇一認列）。', 91),
  (3, 114, 'external_elective_max', 12.0, NULL, '學分', '至多承認外系 12 學分（含學院共構選修；通識、體育選修及軍訓不予列入）。', 91),
  (3, 114, 'elective_domain', NULL, '醫療機電與力學', NULL, '系選修領域：醫療機電與力學', 91),
  (3, 114, 'elective_domain', NULL, '生醫材料與感測', NULL, '系選修領域：生醫材料與感測', 91),
  (3, 114, 'elective_domain', NULL, '生醫資訊與影像', NULL, '系選修領域：生醫資訊與影像', 91),
  (3, 114, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。', 91),
  -- Y115 (doc_id=93)
  (3, 115, 'department_elective_minimum', 30.0, NULL, '學分', '系選修至少 30 學分；單一核心專業領域選修課程至少 21 學分（跨領域僅擇一認列）。', 93),
  (3, 115, 'external_elective_max', 12.0, NULL, '學分', '至多承認外系 12 學分（含學院共構選修；通識、體育選修及軍訓不予列入）。', 93),
  (3, 115, 'elective_domain', NULL, '再生創新醫材', NULL, '系選修領域：再生創新醫材', 93),
  (3, 115, 'elective_domain', NULL, '精準數位診斷', NULL, '系選修領域：精準數位診斷', 93),
  (3, 115, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。', 93);

-- =====================================================================
-- 4. 資訊工程學系 (department_id = 4)
-- =====================================================================

-- 4.1 Y115 (doc_id=187): 補回「計算機網路技術」領域漏列之「平行程式設計」(315) 與「通訊系統」(319)
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, credits, requirement, category, raw_text, extraction_confidence
)
SELECT c.id, 4, 20, 187, NULL, 115, 3.0, 'elective', '計算機網路技術',
       ' | 計 算 機 網 路 技 術 | ' || c.name || ' | 3', 'high'
FROM courses c
WHERE c.id IN (315, 319) AND c.provider_name = '資訊工程學系'
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co
    WHERE co.source_document_id = 187 AND co.course_id = c.id AND co.category = '計算機網路技術'
  );

-- 4.2 Y115 (doc_id=187): 依備註 4 於 program_requirements 記錄碩士班選修認列規則（不影響現有學門與手動確認邏輯）
DELETE FROM program_requirements
WHERE department_id = 4 AND applicable_entry_year = 115 AND source_document_id = 187
  AND requirement_type = 'graduate_elective_recognition';

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id
) VALUES (
  4, 115, 'graduate_elective_recognition', NULL, NULL, NULL,
  '「本系碩士班」選修課程可認列為學士班選修學分，並依相同領域認列。其中碩士班「人工智慧暨資訊應用」領域選修課程得擇一認列於學士班之「資訊應用技術」或「人工智慧」領域。',
  187
);

-- =====================================================================
-- 5. 電機工程學系 (department_id = 6)
-- =====================================================================

-- 5.1 Y115 中文版 (doc_id=329): 補齊 graduation_credits = 133.0（依中文版 PDF 1.畢業學分：最低 133 學分；註：英文版 doc_id=330 誤印 129）
UPDATE curricula
SET graduation_credits = 133.0,
    notes = '由系所課程規劃文件建立（註：115 中文版載明最低 133 學分，英文版載明 129 學分且 60+44+25=129，建議列待人工確認原檔）'
WHERE department_id = 6 AND applicable_entry_year = 115 AND source_document_id = 329;

DELETE FROM program_requirements
WHERE department_id = 6 AND applicable_entry_year = 115 AND source_document_id = 329
  AND requirement_type IN (
    'graduation_credits', 'department_elective_minimum', 'external_elective_max',
    'elective_domain', 'physical_education', 'lab_elective_minimum'
  );

INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type, required_credits, threshold_value, unit, description, source_document_id
) VALUES
  (6, 115, 'graduation_credits', 133.0, NULL, NULL, '畢業總學分（依中文版 PDF；英文版載 129）', 329),
  (6, 115, 'department_elective_minimum', 38.0, NULL, '學分', '系選修至少 38 學分。', 329),
  (6, 115, 'external_elective_max', 6.0, NULL, '學分', '選修他系課程至多承認 6 學分（通識、體育、軍訓、重修及轉學/系補修不予列入）。', 329),
  (6, 115, 'elective_domain', NULL, '通訊', NULL, '系選修領域：通訊與網路（通訊）', 329),
  (6, 115, 'elective_domain', NULL, '電力與控制', NULL, '系選修領域：電力與控制', 329),
  (6, 115, 'elective_domain', NULL, '晶片設計', NULL, '系選修領域：晶片設計', 329),
  (6, 115, 'elective_domain', NULL, '醫學電子', NULL, '系選修領域：醫學電子', 329),
  (6, 115, 'physical_education', 0.0, NULL, '學分', '體育大一、大二必修 0 學分。', 329),
  (6, 115, 'lab_elective_minimum', 4.0, NULL, '門', '除必修實驗課外，至少需選修 4 門以「+」標示之實驗課（專題研究(1)/(2)與「嵌入式系統設計與實作」可合列為 1 門）。', 329);

-- 5.2 Y115 (doc_id=329): 修正「選修 學共院構」及「智統慧應通用訊技與術IoT學系程」錯字
UPDATE course_offerings
SET category = '選修 學院共構課程'
WHERE source_document_id = 329 AND category = '選修 學共院構';

UPDATE courses
SET category = '選修 學院共構課程'
WHERE id IN (351, 352) AND provider_name = '電機工程學系' AND category = '選修 學共院構';

UPDATE course_offerings
SET category = '智慧通訊與IoT系統應用技術學程'
WHERE source_document_id = 329 AND category = '智統慧應通用訊技與術IoT學系程';

UPDATE courses
SET category = '智慧通訊與IoT系統應用技術學程'
WHERE id BETWEEN 399 AND 405 AND provider_name = '電機工程學系' AND category = '智統慧應通用訊技與術IoT學系程';

-- 5.3 Y115 (doc_id=329): 補回「電力與控制」及「晶片設計」跨領域漏抽之「智慧物聯感測與實作+」(416) 與「微處理機應用及實驗+」(423)
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id, academic_year,
  applicable_entry_year, credits, requirement, category, raw_text, extraction_confidence
)
SELECT c.id, 6, 32, 329, NULL, 115, 3.0, 'elective', v.category,
       ' | ' || v.category || ' | ' || c.name || ' | 3', 'high'
FROM (
  SELECT 416 AS cid, '電力與控制' AS category UNION ALL
  SELECT 423, '晶片設計' UNION ALL
  SELECT 416, '晶片設計'
) v
JOIN courses c ON c.id = v.cid AND c.provider_name = '電機工程學系'
WHERE NOT EXISTS (
  SELECT 1 FROM course_offerings co
  WHERE co.source_document_id = 329 AND co.course_id = c.id AND co.category = v.category
);

-- 5.4 Y115 英文重複版 (doc_id=330): 清除重複英文 PDF 產生的 48 筆 unknown 錯割資料列與空 curricula
DELETE FROM course_offerings WHERE source_document_id = 330;
DELETE FROM program_requirements WHERE source_document_id = 330;
DELETE FROM curricula WHERE department_id = 6 AND source_document_id = 330;
DELETE FROM courses
WHERE id BETWEEN 434 AND 481 AND provider_name = '電機工程學系'
  AND NOT EXISTS (SELECT 1 FROM course_offerings WHERE course_id = courses.id);

COMMIT;
