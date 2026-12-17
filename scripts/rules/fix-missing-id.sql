-- 工業設計學系 (department_id = 9) 112、113、115 學年度必選修規則與課程補齊（冪等）。
-- 來源：
--   - 112：source_document_id = 481 (管理學院/工業設計學系/112學年度(大學部)必選修科目表__中文版.pdf_4e80b237143e.pdf, 2頁掃描圖視覺判讀)
--   - 113：source_document_id = 483 (管理學院/工業設計學系/113學年度(大學部)必選修科目表__中文版.pdf_2c78c80d761b.pdf, 2頁掃描圖視覺判讀)
--   - 115：長庚新生網官網 PDF (https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/d91e41f0-781b-4aec-870c-5671c0176dc2?subjectId=78881, 2頁無文字層 PDF 視覺判讀)
--
-- 學分結構與必修加總驗算：
--   - 112 (ID116)：畢業 128 = 必修 61（專業必修 22 + 主軸必修 36 + 管院共構必修 3）+ 選修 39（系選修至少 21、他系至多 18）+ 通識 29 - AI抵免 1 (共28)
--     專業必修 22 = 社會關懷實作(1)(2) 0+0 + 工廠實習 2 + 設計素描 2 + 圖學 3 + CAID 3 + 電腦繪圖 3 + 互動媒體設計基礎 3 + 設計導論 1 + 設計思考(跨校) 1 + 校外實習(8周) 4 = 22
--     主軸必修 36 = 基本設計(1)(2) 3+3 + 基本工業設計(1)(2) 4+4 + (二選一: 工業設計(1)/跨領域創新設計 5 + 工業設計(2)/醫療設計 5) + 專題設計(1)(2) 6+6 = 36
--     管院共構必修 3 = 人工智慧語言與產業應用 (MC1016) 3 => 總計 22 + 36 + 3 = 61
--   - 113 (ID117)：畢業 128 = 必修 66（專業必修 27 + 主軸必修 36 + 管院共構必修 3）+ 選修 34（系選修至少 16、他系至多 18）+ 通識 29 - AI抵免 1 (共28)
--     專業必修 27 = 工廠實習 3 + 設計素描 3 + 圖學 3 + CAID 3 + 電腦繪圖 3 + 互動媒體設計基礎 3 + 設計導論 1 + 設計思考(跨校) 1 + 校外實習(8周) 4 + AI輔助工業設計 3 = 27
--     主軸必修 36 + 管院共構必修 3 => 總計 27 + 36 + 3 = 66
--   - 115 (ID119)：畢業 128 = 必修 66（專業必修 27 + 主軸必修 36 + 管院共構必修 3）+ 選修 38（系選修至少 18、他系至多 20）+ 通識 25 - AI抵免 1 (共24)
--     專業必修 27 + 主軸必修 36 + 管院共構必修 3 => 總計 27 + 36 + 3 = 66

BEGIN;

-- =========================================================================
-- 1. 登錄官網 115 必選修科目表至 source_documents，並更新 481 / 483 狀態為 vision_verified
-- =========================================================================
UPDATE source_documents
SET extraction_status = 'vision_verified',
    extraction_error = NULL
WHERE department_id = 9 AND id IN (481, 483);

INSERT OR IGNORE INTO source_documents (
  path, file_name, document_kind, department_id, applicable_entry_year,
  academic_year, semester, sha256, byte_size, extracted_text, extraction_status, extraction_error
) VALUES (
  'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/d91e41f0-781b-4aec-870c-5671c0176dc2?subjectId=78881',
  '115學年度工業設計學系大學部必選修科目表(ID119).pdf',
  'department_curriculum',
  9,
  115,
  NULL,
  NULL,
  '4b28f55915e8676655cf9bb1ef135963873eafcd8e065e2e65a803831dcc9164',
  541372,
  NULL,
  'vision_verified',
  NULL
);

-- =========================================================================
-- 2. 清理 112/113 抵修清單空殼 curricula (482, 484)，避免同年度產生無效重複 program
-- =========================================================================
DELETE FROM curricula
WHERE department_id = 9 AND source_document_id IN (482, 484)
  AND NOT EXISTS (
    SELECT 1 FROM course_offerings co WHERE co.curriculum_id = curricula.id
  );

-- =========================================================================
-- 3. 更新 / 建立 112 (doc 481)、113 (doc 483)、115 (官網 doc) curricula
-- =========================================================================
UPDATE curricula
SET graduation_credits = 128,
    required_credits = 61,
    elective_credits = 39,
    general_education_credits = 29,
    notes = '112學年度視覺判讀補齊（ID116）：專業必修22+主軸必修36+管院共構必修3=61；選修39；通識29抵1後共28'
WHERE department_id = 9 AND applicable_entry_year = 112 AND source_document_id = 481;

UPDATE curricula
SET graduation_credits = 128,
    required_credits = 66,
    elective_credits = 34,
    general_education_credits = 29,
    notes = '113學年度視覺判讀補齊（ID117）：專業必修27+主軸必修36+管院共構必修3=66；選修34；通識29抵1後共28'
WHERE department_id = 9 AND applicable_entry_year = 113 AND source_document_id = 483;

INSERT INTO curricula (
  department_id, program_name, applicable_entry_year, source_document_id,
  graduation_credits, required_credits, elective_credits, general_education_credits,
  thresholds_json, notes
)
SELECT 9, '大學部', 115, s.id, 128, 66, 38, 25, '{}',
       '115學年度官網PDF視覺判讀補齊（ID119）：專業必修27+主軸必修36+管院共構必修3=66；選修38；通識25抵1後共24'
FROM source_documents s
WHERE s.department_id = 9 AND s.applicable_entry_year = 115
  AND s.path = 'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/d91e41f0-781b-4aec-870c-5671c0176dc2?subjectId=78881'
  AND NOT EXISTS (
    SELECT 1 FROM curricula c
    WHERE c.department_id = 9 AND c.program_name = '大學部'
      AND c.applicable_entry_year = 115 AND c.source_document_id = s.id
  );

-- =========================================================================
-- 4. 補齊 112 (doc 481)、113 (doc 483)、115 (官網 doc) program_requirements
-- =========================================================================
WITH req_specs(yr, doc_path_or_id, rtype, rcredits, tval, unit_str, descr) AS (
  VALUES
    -- 112 (doc 481)
    (112, '481', 'graduation_credits', 128.0, NULL, '學分', '畢業總學分'),
    (112, '481', 'required_credits', 61.0, NULL, '學分', '系必修學分（專業必修 22 + 主軸必修 36 + 管院共構必修 3）'),
    (112, '481', 'elective_credits', 39.0, NULL, '學分', '選修學分'),
    (112, '481', 'general_education_credits', 29.0, NULL, '學分', '通識學分（管院共構必修抵免運算思維 1 學分後共 28 學分）'),
    (112, '481', 'general_course_waiver', 1.0, '人工智慧語言與產業應用→人工智慧概論', '學分', '管院共構必修「人工智慧語言與產業應用」逕為抵免多元-運算思維領域「人工智慧概論」1學分'),
    (112, '481', 'own_elective_min', 21.0, NULL, '學分', '系選修至少 21 學分，選修課程得跨年級選課。'),
    (112, '481', 'external_elective_max', 18.0, NULL, '學分', '選修他系課程至多承認 18 學分（通識課程至多承認 4 學分；體育選修及全民國防教育軍事訓練選修課程不予列入）。'),
    (112, '481', 'physical_education', 0.0, NULL, '學分', '體育為一、二年級必修 0 學分，三、四年級選修，不計入畢業總學分。'),
    (112, '481', 'deep_cultivation', 0.0, NULL, '學分', '須完成「深耕學園」必修，課程為 0 學分。'),
    (112, '481', 'english', NULL, '本校訂有英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定。', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定。'),

    -- 113 (doc 483)
    (113, '483', 'graduation_credits', 128.0, NULL, '學分', '畢業總學分'),
    (113, '483', 'required_credits', 66.0, NULL, '學分', '系必修學分（專業必修 27 + 主軸必修 36 + 管院共構必修 3）'),
    (113, '483', 'elective_credits', 34.0, NULL, '學分', '選修學分'),
    (113, '483', 'general_education_credits', 29.0, NULL, '學分', '通識學分（管院共構必修抵免運算思維 1 學分後共 28 學分）'),
    (113, '483', 'general_course_waiver', 1.0, '人工智慧語言與產業應用→人工智慧概論', '學分', '管院共構必修「人工智慧語言與產業應用」逕為抵免多元-運算思維領域「人工智慧概論」1學分'),
    (113, '483', 'own_elective_min', 16.0, NULL, '學分', '系選修至少 16 學分，選修課程得跨年級選課。'),
    (113, '483', 'external_elective_max', 18.0, NULL, '學分', '選修他系課程至多承認 18 學分（通識課程至多承認 4 學分；體育選修及全民國防教育軍事訓練選修課程不予列入）。'),
    (113, '483', 'physical_education', 0.0, NULL, '學分', '體育為一、二年級必修 0 學分，三、四年級選修，不計入畢業總學分。'),
    (113, '483', 'deep_cultivation', 0.0, NULL, '學分', '須完成「深耕學園」必修，課程為 0 學分。'),
    (113, '483', 'english', NULL, '本校訂有英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定。', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定。'),

    -- 115 (official PDF)
    (115, '115_official', 'graduation_credits', 128.0, NULL, '學分', '畢業總學分'),
    (115, '115_official', 'required_credits', 66.0, NULL, '學分', '系必修學分（專業必修 27 + 主軸必修 36 + 管院共構必修 3）'),
    (115, '115_official', 'elective_credits', 38.0, NULL, '學分', '選修學分'),
    (115, '115_official', 'general_education_credits', 25.0, NULL, '學分', '通識學分（管院共構必修抵免運算思維 1 學分後共 24 學分）'),
    (115, '115_official', 'general_course_waiver', 1.0, '人工智慧語言與產業應用→人工智慧概論', '學分', '管院共構必修「人工智慧語言與產業應用」逕為抵免多元-運算思維領域「人工智慧概論」1學分'),
    (115, '115_official', 'own_elective_min', 18.0, NULL, '學分', '系選修至少 18 學分，選修課程得跨年級選課。'),
    (115, '115_official', 'external_elective_max', 20.0, NULL, '學分', '選修他系課程至多承認 20 學分（通識課程至多承認 4 學分；體育選修及全民國防教育軍事訓練選修課程不予列入）。'),
    (115, '115_official', 'physical_education', 0.0, NULL, '學分', '體育為一、二年級必修 0 學分，三、四年級選修，不計入畢業總學分。'),
    (115, '115_official', 'english', NULL, '本校訂有英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定。', NULL, '英文畢業門檻，須達校訂標準方可畢業，請詳見語文中心規定。')
)
INSERT INTO program_requirements (
  department_id, applicable_entry_year, requirement_type,
  required_credits, threshold_value, unit, description, source_document_id
)
SELECT 9, rs.yr, rs.rtype, rs.rcredits, rs.tval, rs.unit_str, rs.descr, s.id
FROM req_specs rs
JOIN source_documents s ON (
  (rs.doc_path_or_id IN ('481', '483') AND s.id = CAST(rs.doc_path_or_id AS INTEGER))
  OR (rs.doc_path_or_id = '115_official' AND s.department_id = 9 AND s.applicable_entry_year = 115
      AND s.path = 'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/d91e41f0-781b-4aec-870c-5671c0176dc2?subjectId=78881')
)
WHERE NOT EXISTS (
  SELECT 1 FROM program_requirements pr
  WHERE pr.department_id = 9
    AND pr.applicable_entry_year = rs.yr
    AND pr.requirement_type = rs.rtype
);

-- =========================================================================
-- 5. 補齊 courses 主檔缺少之工業設計學系課程（依 course_code / name 去重防重複）
-- =========================================================================
WITH new_courses(ccode, cname, ccredits, ccat) AS (
  VALUES
    (NULL, '海外研習', 1.0, '設計共同選修'),
    (NULL, '珠寶設計', 3.0, '其他'),
    (NULL, '印刷設計實務e', 3.0, '其他'),
    (NULL, '印刷設計實務', 3.0, '其他'),
    (NULL, '作品集設計', 3.0, '其他'),
    (NULL, '突破設計泥沼：永續思維與AI創新實踐', 3.0, '其他'),
    (NULL, '交通工具造型設計', 3.0, '其他'),
    (NULL, '社會設計', 3.0, '其他'),
    (NULL, '數位設計美學思維', 3.0, '其他'),
    (NULL, '全方位設計與AI管理', 3.0, '其他'),
    (NULL, '數位內容產業概論', 0.5, '暑假課程'),
    (NULL, '數位內容產業實務(1)', 6.0, '暑假課程'),
    (NULL, '數位內容產業應用', 6.0, '暑假課程'),
    (NULL, '數位內容產業實務(2)', 6.0, '暑假課程'),
    (NULL, '數位內容產業實務', 6.0, '暑假課程'),
    (NULL, '腳本創作', 3.0, '暑假課程'),
    (NULL, '插畫', 3.0, '暑假課程'),
    (NULL, '3D動畫設計', 3.0, '暑假課程'),
    (NULL, '3D角色設計', 3.0, '暑假課程')
)
INSERT INTO courses (course_code, name, credits, provider_unit_type, provider_name, category)
SELECT nc.ccode, nc.cname, nc.ccredits, 'department', '工業設計學系', nc.ccat
FROM new_courses nc
WHERE NOT EXISTS (
  SELECT 1 FROM courses c
  WHERE c.provider_unit_type = 'department'
    AND c.provider_name = '工業設計學系'
    AND c.name = nc.cname
    AND COALESCE(c.course_code, '') = COALESCE(nc.ccode, '')
);

-- =========================================================================
-- 6. 建立 112 / 113 / 115 完整必選修 course_offerings（來源：視覺判讀 2 頁科目表）
--    註：114 亦保留既有 50 筆不改動（僅針對 112 / 113 / 115 插入）
-- =========================================================================
WITH offerings_spec(yr, ccode, cname, credits, req, cat, grade, sem, note_txt) AS (
  VALUES
    -- ==================== 112 學年度 (ID116, doc 481) ====================
    -- 專業必修 (22 學分，含社會關懷實作 0 學分)
    (112, NULL, '社會關懷實作(1)', 0.0, 'required', '專業必修(22) 服務與學習', '1', '上', NULL),
    (112, NULL, '社會關懷實作(2)', 0.0, 'required', '專業必修(22) 服務與學習', '1', '下', NULL),
    (112, NULL, '工廠實習', 2.0, 'required', '專業必修(22) 材料與加工', '1', '上', NULL),
    (112, NULL, '校外實習 (8周)', 4.0, 'required', '專業必修(22) 材料與加工', '2', '上', NULL),
    (112, NULL, '設計素描', 2.0, 'required', '設計表達', '1', '上', NULL),
    (112, NULL, '圖學', 3.0, 'required', '3D建模', '1', '上', NULL),
    (112, NULL, '電腦輔助工業設計(CAID)', 3.0, 'required', '3D建模', '1', '下', NULL),
    (112, NULL, '電腦繪圖', 3.0, 'required', '互動媒體', '1', '上', NULL),
    (112, NULL, '互動媒體設計基礎', 3.0, 'required', '互動媒體', '1', '下', NULL),
    (112, NULL, '設計導論', 1.0, 'required', '設計思維', '1', '上', NULL),
    (112, NULL, '設計思考(跨校)', 1.0, 'required', '設計思維', '1', '下', NULL),
    -- 主軸必修 (36 學分，大三上/下各二選一)
    (112, NULL, '基本設計(1)', 3.0, 'required', '主軸必修(36)', '1', '上', NULL),
    (112, NULL, '基本設計(2)', 3.0, 'required', '主軸必修(36)', '1', '下', NULL),
    (112, NULL, '基本工業設計(1)', 4.0, 'required', '主軸必修(36)', '2', '上', NULL),
    (112, NULL, '基本工業設計(2)', 4.0, 'required', '主軸必修(36)', '2', '下', NULL),
    (112, NULL, '工業設計(1)', 5.0, 'required', '主軸必修(36) 二選一', '3', '上', '三年級上學期主軸必修二選一'),
    (112, NULL, '跨領域創新設計', 5.0, 'required', '主軸必修(36) 二選一', '3', '上', '三年級上學期主軸必修二選一'),
    (112, NULL, '工業設計(2)', 5.0, 'required', '主軸必修(36) 二選一', '3', '下', '三年級下學期主軸必修二選一'),
    (112, NULL, '醫療設計', 5.0, 'required', '主軸必修(36) 二選一', '3', '下', '三年級下學期主軸必修二選一'),
    (112, NULL, '專題設計(1)', 6.0, 'required', '主軸必修(36)', '4', '上', NULL),
    (112, NULL, '專題設計(2)', 6.0, 'required', '主軸必修(36)', '4', '下', NULL),
    -- 管院共構必修 (3 學分) & 管院共構選修
    (112, 'MC1016', '人工智慧語言與產業應用', 3.0, 'required', '管院共構 必修', '1', '下', NULL),
    (112, NULL, '實用英文(1)： 聽與說', 2.0, 'elective', '管院共構 選修', '1', '下', NULL),
    (112, NULL, '實用英文(1):閱讀與寫作', 2.0, 'elective', '管院共構 選修', '1', '下', NULL),
    (112, NULL, '實用英文(2)： 聽與說', 2.0, 'elective', '管院共構 選修', '2', '上', NULL),
    (112, NULL, '實用英文(2)： 閱讀與寫作', 2.0, 'elective', '管院共構 選修', '2', '上', NULL),
    (112, NULL, '平台策略', 3.0, 'elective', '管院共構 選修', '3', '下', NULL),
    -- 系上選修
    (112, NULL, '表現技法', 3.0, 'elective', '設計共同選修', '1', '上', NULL),
    (112, NULL, '模型製作', 3.0, 'elective', '設計共同選修', '1', '下', NULL),
    (112, NULL, '視覺介面設計', 3.0, 'elective', '設計共同選修', '2', '上', NULL),
    (112, NULL, '國際設計見習 (4週)', 2.0, 'elective', '設計共同選修', '2', '上', NULL),
    (112, NULL, '使用者經驗', 3.0, 'elective', '設計共同選修', '2', '下', NULL),
    (112, NULL, '設計方法', 3.0, 'elective', '設計共同選修', '2', '下', NULL),
    (112, NULL, '智能創新設計', 3.0, 'elective', '設計共同選修', '3', '上', NULL),
    (112, NULL, '互動媒體設計', 3.0, 'elective', '設計共同選修', '3', '下', NULL),
    (112, NULL, '人因工程', 3.0, 'elective', '工業設計', '2', '上', NULL),
    (112, NULL, '立體造型基礎', 3.0, 'elective', '工業設計', '2', '上', NULL),
    (112, NULL, '設計心理學', 3.0, 'elective', '工業設計', '2', '下', NULL),
    (112, NULL, '製造程序', 3.0, 'elective', '工業設計', '3', '上', NULL),
    (112, NULL, '醫學設計概論', 2.0, 'elective', '醫療設計', '2', '上', NULL),
    (112, NULL, '創意輔具設計', 2.0, 'elective', '醫療設計', '2', '下', NULL),
    (112, NULL, '福祉設計', 3.0, 'elective', '醫療設計', '3', '上', NULL),
    (112, NULL, '跨領域創新創業概論', 2.0, 'elective', '跨領域創新創業', '2', '上', NULL),
    (112, NULL, '跨領域創新設計講座', 1.0, 'elective', '跨領域創新創業', '2', '下', NULL),
    (112, NULL, '軟硬體設計', 3.0, 'elective', '跨領域創新創業', '2', '下', NULL),
    (112, NULL, '創客實務', 3.0, 'elective', '跨領域創新創業', '3', '上', NULL),
    (112, NULL, '產品設計分析', 3.0, 'elective', '跨領域創新創業', '3', '上', NULL),
    (112, NULL, '設計管理', 3.0, 'elective', '設計管理', '3', '上', NULL),
    (112, NULL, '消費者行為與設計', 3.0, 'elective', '設計管理', '3', '下', NULL),
    (112, NULL, '設計調查', 3.0, 'elective', '設計管理', '3', '下', NULL),
    (112, 'ID2402', '攝影學', 3.0, 'elective', '其他', '1', '上', NULL),
    (112, NULL, '珠寶設計', 3.0, 'elective', '其他', '1', '下', NULL),
    (112, 'ID2106', '商業攝影', 3.0, 'elective', '其他', '2', '上', NULL),
    (112, NULL, '印刷設計實務e', 3.0, 'elective', '其他', '2', '上', NULL),
    (112, NULL, '作品集設計', 3.0, 'elective', '其他', '2', '上', NULL),
    (112, NULL, '突破設計泥沼：永續思維與AI創新實踐', 3.0, 'elective', '其他', '3', '上', NULL),
    (112, NULL, '交通工具造型設計', 3.0, 'elective', '其他', '3', '下', NULL),
    (112, NULL, '社會設計', 3.0, 'elective', '其他', '3', '下', NULL),
    -- 暑假課程 (暑期學程選修)
    (112, NULL, '數位內容產業概論', 0.5, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (112, NULL, '數位內容產業實務(1)', 6.0, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (112, NULL, '腳本創作', 3.0, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (112, NULL, '插畫', 3.0, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (112, NULL, '數位內容產業實務(2)', 6.0, 'elective', '暑假課程', '3', '暑', '暑期學程選修'),
    (112, NULL, '3D動畫設計', 3.0, 'elective', '暑假課程', '3', '暑', '暑期學程選修'),
    (112, NULL, '3D角色設計', 3.0, 'elective', '暑假課程', '3', '暑', '暑期學程選修'),

    -- ==================== 113 學年度 (ID117, doc 483) ====================
    -- 專業必修 (27 學分)
    (113, NULL, '工廠實習', 3.0, 'required', '專業必修(27) 材料與加工', '1', '上', NULL),
    (113, NULL, '校外實習 (8周)', 4.0, 'required', '專業必修(27) 材料與加工', '2', '上', NULL),
    (113, NULL, '設計素描', 3.0, 'required', '設計表達', '1', '上', NULL),
    (113, NULL, 'AI輔助工業設計', 3.0, 'required', '設計表達', '2', '上', NULL),
    (113, NULL, '圖學', 3.0, 'required', '3D建模', '1', '上', NULL),
    (113, NULL, '電腦輔助工業設計(CAID)', 3.0, 'required', '3D建模', '1', '下', NULL),
    (113, NULL, '電腦繪圖', 3.0, 'required', '互動媒體', '1', '上', NULL),
    (113, NULL, '互動媒體設計基礎', 3.0, 'required', '互動媒體', '1', '下', NULL),
    (113, NULL, '設計導論', 1.0, 'required', '設計思維', '1', '上', NULL),
    (113, NULL, '設計思考(跨校)', 1.0, 'required', '設計思維', '1', '下', NULL),
    -- 主軸必修 (36 學分，大三上/下各二選一)
    (113, NULL, '基本設計(1)', 3.0, 'required', '主軸必修(36)', '1', '上', NULL),
    (113, NULL, '基本設計(2)', 3.0, 'required', '主軸必修(36)', '1', '下', NULL),
    (113, NULL, '基本工業設計(1)', 4.0, 'required', '主軸必修(36)', '2', '上', NULL),
    (113, NULL, '基本工業設計(2)', 4.0, 'required', '主軸必修(36)', '2', '下', NULL),
    (113, NULL, '工業設計(1)', 5.0, 'required', '主軸必修(36) 二選一', '3', '上', '三年級上學期主軸必修二選一'),
    (113, NULL, '跨領域創新設計', 5.0, 'required', '主軸必修(36) 二選一', '3', '上', '三年級上學期主軸必修二選一'),
    (113, NULL, '工業設計(2)', 5.0, 'required', '主軸必修(36) 二選一', '3', '下', '三年級下學期主軸必修二選一'),
    (113, NULL, '醫療設計', 5.0, 'required', '主軸必修(36) 二選一', '3', '下', '三年級下學期主軸必修二選一'),
    (113, NULL, '專題設計(1)', 6.0, 'required', '主軸必修(36)', '4', '上', NULL),
    (113, NULL, '專題設計(2)', 6.0, 'required', '主軸必修(36)', '4', '下', NULL),
    -- 管院共構必修 (3 學分) & 管院共構選修
    (113, 'MC1016', '人工智慧語言與產業應用', 3.0, 'required', '管院共構 必修', '1', '下', NULL),
    (113, NULL, '實用英文(1)： 聽與說', 2.0, 'elective', '管院共構 選修', '1', '下', NULL),
    (113, NULL, '實用英文(1):閱讀與寫作', 2.0, 'elective', '管院共構 選修', '1', '下', NULL),
    (113, NULL, '實用英文(2)： 聽與說', 2.0, 'elective', '管院共構 選修', '2', '上', NULL),
    (113, NULL, '實用英文(2)： 閱讀與寫作', 2.0, 'elective', '管院共構 選修', '2', '上', NULL),
    (113, NULL, '平台策略', 3.0, 'elective', '管院共構 選修', '3', '下', NULL),
    -- 系上選修
    (113, NULL, '表現技法', 3.0, 'elective', '設計共同選修', '1', '上', NULL),
    (113, NULL, '模型製作', 3.0, 'elective', '設計共同選修', '1', '下', NULL),
    (113, NULL, '視覺介面設計', 3.0, 'elective', '設計共同選修', '2', '上', NULL),
    (113, NULL, '國際設計見習 (4週)', 2.0, 'elective', '設計共同選修', '2', '上', NULL),
    (113, NULL, '使用者經驗', 3.0, 'elective', '設計共同選修', '2', '下', NULL),
    (113, NULL, '設計方法', 3.0, 'elective', '設計共同選修', '2', '下', NULL),
    (113, NULL, '智能創新設計', 3.0, 'elective', '設計共同選修', '3', '上', NULL),
    (113, NULL, '互動媒體設計', 3.0, 'elective', '設計共同選修', '3', '下', NULL),
    (113, NULL, '人因工程', 3.0, 'elective', '工業設計', '2', '上', NULL),
    (113, NULL, '立體造型基礎', 3.0, 'elective', '工業設計', '2', '上', NULL),
    (113, NULL, '設計心理學', 3.0, 'elective', '工業設計', '2', '下', NULL),
    (113, NULL, '製造程序', 3.0, 'elective', '工業設計', '3', '上', NULL),
    (113, NULL, '醫學設計概論', 2.0, 'elective', '醫療設計', '2', '上', NULL),
    (113, NULL, '創意輔具設計', 2.0, 'elective', '醫療設計', '2', '下', NULL),
    (113, NULL, '福祉設計', 3.0, 'elective', '醫療設計', '3', '上', NULL),
    (113, NULL, '跨領域創新創業概論', 2.0, 'elective', '跨領域創新創業', '2', '上', NULL),
    (113, NULL, '跨領域創新設計講座', 1.0, 'elective', '跨領域創新創業', '2', '下', NULL),
    (113, NULL, '軟硬體設計', 3.0, 'elective', '跨領域創新創業', '2', '下', NULL),
    (113, NULL, '創客實務', 3.0, 'elective', '跨領域創新創業', '3', '上', NULL),
    (113, NULL, '產品設計分析', 3.0, 'elective', '跨領域創新創業', '3', '上', NULL),
    (113, NULL, '設計管理', 3.0, 'elective', '設計管理', '3', '上', NULL),
    (113, NULL, '消費者行為與設計', 3.0, 'elective', '設計管理', '3', '下', NULL),
    (113, NULL, '設計調查', 3.0, 'elective', '設計管理', '3', '下', NULL),
    (113, 'ID2402', '攝影學', 3.0, 'elective', '其他', '1', '上', NULL),
    (113, NULL, '珠寶設計', 3.0, 'elective', '其他', '1', '下', NULL),
    (113, 'ID2106', '商業攝影', 3.0, 'elective', '其他', '2', '上', NULL),
    (113, NULL, '印刷設計實務', 3.0, 'elective', '其他', '2', '上', NULL),
    (113, NULL, '作品集設計', 3.0, 'elective', '其他', '2', '上', NULL),
    (113, NULL, '突破設計泥沼：永續思維與AI創新實踐', 3.0, 'elective', '其他', '3', '上', NULL),
    (113, NULL, '交通工具造型設計', 3.0, 'elective', '其他', '3', '下', NULL),
    (113, NULL, '社會設計', 3.0, 'elective', '其他', '3', '下', NULL),
    -- 暑假課程
    (113, NULL, '數位內容產業概論', 0.5, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (113, NULL, '數位內容產業應用', 6.0, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (113, NULL, '腳本創作', 3.0, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (113, NULL, '插畫', 3.0, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (113, NULL, '數位內容產業實務', 6.0, 'elective', '暑假課程', '3', '暑', '暑期學程選修'),
    (113, NULL, '3D動畫設計', 3.0, 'elective', '暑假課程', '3', '暑', '暑期學程選修'),
    (113, NULL, '3D角色設計', 3.0, 'elective', '暑假課程', '3', '暑', '暑期學程選修'),

    -- ==================== 115 學年度 (ID119, 官網 PDF) ====================
    -- 專業必修 (27 學分)
    (115, NULL, '工廠實習', 3.0, 'required', '專業必修(27) 材料與加工', '1', '上', NULL),
    (115, NULL, '校外實習 (8周)', 4.0, 'required', '專業必修(27) 材料與加工', '2', '上', NULL),
    (115, NULL, '設計素描', 3.0, 'required', '設計表達', '1', '上', NULL),
    (115, NULL, 'AI輔助工業設計', 3.0, 'required', '設計表達', '2', '上', NULL),
    (115, NULL, '圖學', 3.0, 'required', '3D建模', '1', '上', NULL),
    (115, NULL, '電腦輔助工業設計(CAID)', 3.0, 'required', '3D建模', '1', '下', NULL),
    (115, NULL, '電腦繪圖', 3.0, 'required', '互動媒體', '1', '上', NULL),
    (115, NULL, '互動媒體設計基礎', 3.0, 'required', '互動媒體', '1', '下', NULL),
    (115, NULL, '設計導論', 1.0, 'required', '設計思維', '1', '上', NULL),
    (115, NULL, '設計思考(跨校)', 1.0, 'required', '設計思維', '1', '下', NULL),
    -- 主軸必修 (36 學分，大三上/下各二選一)
    (115, NULL, '基本設計(1)', 3.0, 'required', '主軸必修(36)', '1', '上', NULL),
    (115, NULL, '基本設計(2)', 3.0, 'required', '主軸必修(36)', '1', '下', NULL),
    (115, NULL, '基本工業設計(1)', 4.0, 'required', '主軸必修(36)', '2', '上', NULL),
    (115, NULL, '基本工業設計(2)', 4.0, 'required', '主軸必修(36)', '2', '下', NULL),
    (115, NULL, '工業設計(1)', 5.0, 'required', '主軸必修(36) 二選一', '3', '上', '三年級上學期主軸必修二選一'),
    (115, NULL, '跨領域創新設計', 5.0, 'required', '主軸必修(36) 二選一', '3', '上', '三年級上學期主軸必修二選一'),
    (115, NULL, '工業設計(2)', 5.0, 'required', '主軸必修(36) 二選一', '3', '下', '三年級下學期主軸必修二選一'),
    (115, NULL, '醫療設計', 5.0, 'required', '主軸必修(36) 二選一', '3', '下', '三年級下學期主軸必修二選一'),
    (115, NULL, '專題設計(1)', 6.0, 'required', '主軸必修(36)', '4', '上', NULL),
    (115, NULL, '專題設計(2)', 6.0, 'required', '主軸必修(36)', '4', '下', NULL),
    -- 管院共構必修 (3 學分) & 管院共構選修
    (115, 'MC1016', '人工智慧語言與產業應用', 3.0, 'required', '管院共構 必修', '1', '下', NULL),
    (115, NULL, '實用英文(1)： 聽與說', 2.0, 'elective', '管院共構 選修', '1', '下', NULL),
    (115, NULL, '實用英文(1):閱讀與寫作', 2.0, 'elective', '管院共構 選修', '1', '下', NULL),
    (115, NULL, '實用英文(2)： 聽與說', 2.0, 'elective', '管院共構 選修', '2', '上', NULL),
    (115, NULL, '實用英文(2)： 閱讀與寫作', 2.0, 'elective', '管院共構 選修', '2', '上', NULL),
    (115, NULL, '綠色經濟學', 2.0, 'elective', '管院共構 選修', '2', '下', NULL),
    (115, NULL, '平台策略', 3.0, 'elective', '管院共構 選修', '3', '下', NULL),
    -- 系上選修
    (115, NULL, '表現技法', 3.0, 'elective', '設計共同選修', '1', '上', NULL),
    (115, NULL, '模型製作', 3.0, 'elective', '設計共同選修', '1', '下', NULL),
    (115, NULL, '視覺介面設計', 3.0, 'elective', '設計共同選修', '2', '上', NULL),
    (115, NULL, '國際設計見習 (4週)', 2.0, 'elective', '設計共同選修', '2', '上', NULL),
    (115, NULL, '海外研習', 1.0, 'elective', '設計共同選修', '2', '上', NULL),
    (115, NULL, '使用者經驗', 3.0, 'elective', '設計共同選修', '2', '下', NULL),
    (115, NULL, '設計方法', 3.0, 'elective', '設計共同選修', '2', '下', NULL),
    (115, NULL, '智能創新設計', 3.0, 'elective', '設計共同選修', '3', '上', NULL),
    (115, NULL, '互動媒體設計', 3.0, 'elective', '設計共同選修', '3', '下', NULL),
    (115, NULL, '人因工程', 3.0, 'elective', '工業設計', '2', '上', NULL),
    (115, NULL, '立體造型基礎', 3.0, 'elective', '工業設計', '2', '上', NULL),
    (115, NULL, '設計心理學', 3.0, 'elective', '工業設計', '2', '下', NULL),
    (115, NULL, '製造程序', 3.0, 'elective', '工業設計', '3', '上', NULL),
    (115, NULL, '醫學設計概論', 2.0, 'elective', '醫療設計', '2', '上', NULL),
    (115, NULL, '創意輔具設計', 2.0, 'elective', '醫療設計', '2', '下', NULL),
    (115, NULL, '福祉設計', 3.0, 'elective', '醫療設計', '3', '上', NULL),
    (115, NULL, '跨領域創新創業概論', 2.0, 'elective', '跨領域創新創業', '2', '上', NULL),
    (115, NULL, '跨領域創新設計講座', 1.0, 'elective', '跨領域創新創業', '2', '下', NULL),
    (115, NULL, '軟硬體設計', 3.0, 'elective', '跨領域創新創業', '2', '下', NULL),
    (115, NULL, '創客實務', 3.0, 'elective', '跨領域創新創業', '3', '上', NULL),
    (115, NULL, '產品設計分析', 3.0, 'elective', '跨領域創新創業', '3', '上', NULL),
    (115, NULL, '設計管理', 3.0, 'elective', '設計管理', '3', '上', NULL),
    (115, NULL, '消費者行為與設計', 3.0, 'elective', '設計管理', '3', '下', NULL),
    (115, NULL, '設計調查', 3.0, 'elective', '設計管理', '3', '下', NULL),
    (115, 'ID2402', '攝影學', 3.0, 'elective', '其他', '1', '上', NULL),
    (115, NULL, '數位設計美學思維', 3.0, 'elective', '其他', '1', '上', NULL),
    (115, NULL, '珠寶設計', 3.0, 'elective', '其他', '1', '下', NULL),
    (115, 'ID2106', '商業攝影', 3.0, 'elective', '其他', '2', '上', NULL),
    (115, NULL, '印刷設計實務', 3.0, 'elective', '其他', '2', '上', NULL),
    (115, NULL, '作品集設計', 3.0, 'elective', '其他', '2', '上', NULL),
    (115, NULL, '突破設計泥沼：永續思維與AI創新實踐', 3.0, 'elective', '其他', '3', '上', NULL),
    (115, NULL, '交通工具造型設計', 3.0, 'elective', '其他', '3', '下', NULL),
    (115, NULL, '社會設計', 3.0, 'elective', '其他', '3', '下', NULL),
    (115, NULL, '全方位設計與AI管理', 3.0, 'elective', '其他', '4', '上', NULL),
    -- 暑假課程
    (115, NULL, '數位內容產業概論', 0.5, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (115, NULL, '數位內容產業應用', 6.0, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (115, NULL, '腳本創作', 3.0, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (115, NULL, '插畫', 3.0, 'elective', '暑假課程', '2', '暑', '暑期學程選修'),
    (115, NULL, '數位內容產業實務', 6.0, 'elective', '暑假課程', '3', '暑', '暑期學程選修'),
    (115, NULL, '3D動畫設計', 3.0, 'elective', '暑假課程', '3', '暑', '暑期學程選修'),
    (115, NULL, '3D角色設計', 3.0, 'elective', '暑假課程', '3', '暑', '暑期學程選修')
)
INSERT INTO course_offerings (
  course_id, department_id, curriculum_id, source_document_id,
  academic_year, applicable_entry_year, semester, grade_year,
  credits, requirement, category, notes, raw_text, extraction_confidence
)
SELECT
  c.id,
  9,
  cur.id,
  cur.source_document_id,
  NULL,
  os.yr,
  os.sem,
  os.grade,
  os.credits,
  os.req,
  os.cat,
  os.note_txt,
  printf('%d | %s | %s | %s | %s-%s | %g', os.yr, os.req, os.cat, os.cname, os.grade, os.sem, os.credits),
  'high'
FROM offerings_spec os
JOIN courses c ON c.provider_unit_type = 'department'
  AND c.provider_name = '工業設計學系'
  AND c.name = os.cname
  AND COALESCE(c.course_code, '') = COALESCE(os.ccode, '')
JOIN curricula cur ON cur.department_id = 9
  AND cur.program_name = '大學部'
  AND cur.applicable_entry_year = os.yr
  AND cur.source_document_id IN (
    SELECT id FROM source_documents
    WHERE department_id = 9 AND applicable_entry_year = os.yr
      AND (id IN (481, 483) OR path = 'https://www.cgu.edu.tw/freshman/ServerFile/GetByKindEditor/d91e41f0-781b-4aec-870c-5671c0176dc2?subjectId=78881')
  )
WHERE NOT EXISTS (
  SELECT 1 FROM course_offerings existing
  WHERE existing.course_id = c.id
    AND existing.source_document_id = cur.source_document_id
    AND COALESCE(existing.raw_text, '') = printf('%d | %s | %s | %s | %s-%s | %g', os.yr, os.req, os.cat, os.cname, os.grade, os.sem, os.credits)
);

COMMIT;
