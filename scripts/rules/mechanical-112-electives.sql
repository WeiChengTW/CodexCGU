-- 機械工程學系 112 學年度必選修科目表（source_documents 42）。
BEGIN;

INSERT INTO program_requirements (department_id, applicable_entry_year, requirement_type, required_credits, description, source_document_id)
SELECT 2, 112, 'own_professional_elective_min', 18, '系定專業選修 18 學分，可由機械設計、精密製造、熱流及暑期智慧製造學程認列。', 42
WHERE NOT EXISTS (
  SELECT 1 FROM program_requirements WHERE department_id=2 AND applicable_entry_year=112 AND requirement_type='own_professional_elective_min'
);

INSERT INTO program_requirements (department_id, applicable_entry_year, requirement_type, required_credits, description, source_document_id)
SELECT 2, 112, 'external_elective_max', 16, '一般選修 16 學分，可採計他系及學院共構課程。通識、體育及軍訓選修除外。', 42
WHERE NOT EXISTS (
  SELECT 1 FROM program_requirements WHERE department_id=2 AND applicable_entry_year=112 AND requirement_type='external_elective_max'
);

-- iCGU 112-1、113-1 學碩合開的科目代號，與科目表所列選修相同。
UPDATE courses SET course_code = CASE name
  WHEN '數值分析' THEN 'MEM080'
  WHEN '塑膠模具工程' THEN 'MEM291'
  WHEN '燃燒學' THEN 'MEM710'
  WHEN '骨科實驗力學' THEN 'MMM019'
END
WHERE provider_name='機械工程學系' AND name IN ('數值分析','塑膠模具工程','燃燒學','骨科實驗力學');

-- 115-1 開課查詢顯示「學報討論(1)」MEM031 限碩班，未列在 112 大學部科目表。
-- 以下兩門已依 iCGU 開課代號及開課單位核實為學院開設的一般課程。
INSERT INTO program_requirements (department_id, applicable_entry_year, requirement_type, threshold_value, description, source_document_id)
SELECT 2, 112, 'external_elective_course', 'ECM301', '有機材料及其光電製程（工學院）', 42
WHERE NOT EXISTS (
  SELECT 1 FROM program_requirements WHERE department_id=2 AND applicable_entry_year=112 AND requirement_type='external_elective_course' AND threshold_value='ECM301'
);

UPDATE courses SET course_code='MC1002'
WHERE name='經濟學(1)' AND provider_unit_type='department'
  AND EXISTS (SELECT 1 FROM course_offerings WHERE course_id=courses.id AND category IN ('管院共構 必修','管共院構 必修'));

COMMIT;
