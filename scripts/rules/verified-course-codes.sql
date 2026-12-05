-- 科目代號取自 iCGU 公開開課查詢。相同代號的共同課程可由不同系所開班。
BEGIN;

UPDATE courses SET course_code = 'GI1001'
WHERE name = '人工智慧概論' AND provider_unit_type = 'general_center';

UPDATE courses SET course_code = CASE name
  WHEN '基礎英文（A）' THEN 'GE1001'
  WHEN '基礎英文（B）' THEN 'GE1002'
  WHEN '英文閱讀與寫作' THEN 'GE1004'
END
WHERE provider_unit_type = 'general_center' AND name IN ('基礎英文（A）', '基礎英文（B）', '英文閱讀與寫作');

UPDATE courses SET course_code = 'ME4861'
WHERE name = '校外實習' AND provider_name = '機械工程學系';

UPDATE courses SET course_code = 'CE4042'
WHERE name = '校外實習' AND provider_name = '化工與材料工程學系';

UPDATE courses SET course_code = 'RS3015'
WHERE name = '校外實習' AND provider_name = '醫學影像暨放射科學系';

UPDATE courses SET course_code = 'MC1016'
WHERE name = '人工智慧語言與產業應用' AND provider_unit_type = 'department';

UPDATE courses SET course_code = 'MC3002'
WHERE name = '平台策略' AND provider_name = '工商管理學系';

COMMIT;
