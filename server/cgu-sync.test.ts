import test from 'node:test'
import assert from 'node:assert/strict'
import { parseCourseRows } from './cgu-sync.ts'
import { parseGradeRows, parseStudentDetails, parseStudentName, parseStudentNumber, parseTransferRows, readStudentIdentity, isTermInRange } from './cgu-history.ts'

test('parses approved credit transfers as passed courses, unapproved ones as not passed', () => {
  assert.deepEqual(parseTransferRows([
    { CCOURSENAME: '微積分(1)', CREDITS: 3, ACADMICYEAR: 112, ACADMICTERM: '1', APPROVED: 3, CALL_ID: 'CE1001' },
    { CCOURSENAME: '普通物理(1)', CREDITS: 3, ACADMICYEAR: 112, ACADMICTERM: '1', APPROVED: 0, CALL_ID: 'CE1002' },
  ]), [
    { term: '112-1', code: 'CE1001', courseName: '微積分(1)', score: '抵免', passed: true, credits: 3, note: '抵免' },
    { term: '112-1', code: 'CE1002', courseName: '普通物理(1)', score: '抵免', passed: false, credits: 0, note: '抵免' },
  ])
  assert.throws(() => parseTransferRows(null))
})

test('parses iCGU GetStudentGrade rows and rejects unexpected shapes', () => {
  assert.deepEqual(parseGradeRows([
    { ACADMICYEAR: 114, ACADMICTERM: '2', CALL_ID: 'HN0003', CCOURSENAME: '英文專修學習', SCORE: '88', PASS: '1', CREDIT: '1', FOOTNOTES: null },
    { ACADMICYEAR: 113, ACADMICTERM: '1', CALL_ID: 'IT1000', CCOURSENAME: '測試課程', SCORE: '40', PASS: '0', CREDIT: '0', FOOTNOTES: '重修' },
    // 實站不及格的課：CREDIT 是 "--"
    { ACADMICYEAR: 112, ACADMICTERM: '2', CALL_ID: 'IT1018', CCOURSENAME: '離散數學', SCORE: '53', PASS: '0', CREDIT: '--', COURSECREDITS: 3, FOOTNOTES: null },
  ]), [
    { term: '114-2', code: 'HN0003', courseName: '英文專修學習', score: '88', passed: true, credits: 1, note: '' },
    { term: '113-1', code: 'IT1000', courseName: '測試課程', score: '40', passed: false, credits: 0, note: '重修' },
    { term: '112-2', code: 'IT1018', courseName: '離散數學', score: '53', passed: false, credits: 3, note: '' },
  ])
  assert.throws(() => parseGradeRows({ error: 'unauthorized' }))
  assert.throws(() => parseGradeRows([{ ACADMICYEAR: 114, ACADMICTERM: '2', CREDIT: '1' }]))
})

const profileOptions = {
  years: [115, 114, 113, 112],
  departments: [
    { id: 4, name: '資訊工程學系' }, { id: 8, name: '工商管理學系' },
    { id: 11, name: '資訊管理學系' }, { id: 20, name: '醫學影像暨放射科學系' },
  ],
}

test('prefills entry year and department from the iCGU class label', () => {
  assert.deepEqual(parseStudentDetails(['資工系12級甲班 B1200000 測試學生'], profileOptions), {
    entryYear: 112,
    departmentId: 4,
  })
})

test('reads the student name from the iCGU class label', () => {
  assert.equal(parseStudentName(['資工系12級甲班 B1200000 測試學生']), '測試學生')
  assert.equal(parseStudentName(['其他文字']), '')
})

test('reads the school identity when the class label contains full-width digits or space between cohort and class', () => {
  const labels = ['資工系１２級　甲班　ｂ１２０００００　測試學生']
  assert.equal(parseStudentNumber(labels), 'B1200000')
  assert.equal(parseStudentName(labels), '測試學生')
  assert.deepEqual(parseStudentDetails(labels, profileOptions), { entryYear: 112, departmentId: 4 })
})

test('an unrelated student number or conflicting labels cannot identify the signed-in student', () => {
  assert.equal(parseStudentNumber(['選課結果 B1200000 測試學生']), '')
  assert.equal(parseStudentNumber(['資工系12級甲班 B1200000 測試學生', '資工系12級乙班 B1200001 另一名學生']), '')
})

test('does not guess an unknown department or entry year', () => {
  assert.deepEqual(parseStudentDetails(['未知系11級乙班 B1100000 測試學生'], profileOptions), {})
})

test('waits for the department to load before accepting a student identity', () => {
  const early = ['載入中12級甲班 B1200000 測試學生']
  assert.equal(readStudentIdentity(early, profileOptions, false), null)
  assert.deepEqual(readStudentIdentity(['工商系12級甲班 B1200000 測試學生'], profileOptions, false), {
    number: 'B1200000', name: '測試學生', profile: { entryYear: 112, departmentId: 8 },
  })
  assert.equal(readStudentIdentity(['醫放系12級甲班 B1200000 測試學生'], profileOptions, false)?.profile.departmentId, 20)
  assert.deepEqual(readStudentIdentity(early, profileOptions, true)?.profile, { entryYear: 112 })
  assert.equal(readStudentIdentity(['載入中'], profileOptions, true), null)
})

test('includes all terms from the entry year onward, including summer', () => {
  assert.deepEqual(['115-1', '112-3', '112-2', '112-1', '111-3'].filter((term) => isTermInRange(term, 112)),
    ['115-1', '112-3', '112-2', '112-1'])
})

test('parses visible course table rows into normalized records', () => {
  const records = parseCourseRows([
    ['學年學期', '課程名稱', '學分', '成績'],
    ['114-1', '資料結構', '3', 'A-'],
    ['113-2', '通識核心課程', '2', '通過'],
  ])

  assert.deepEqual(records, [
    { term: '114-1', sectionId: '', courseName: '資料結構', credits: 3, grade: 'A-', code: '', provider: '', instructor: '', time: '', enrollmentStatus: '' },
    { term: '113-2', sectionId: '', courseName: '通識核心課程', credits: 2, grade: '通過', code: '', provider: '', instructor: '', time: '', enrollmentStatus: '' },
  ])
})

test('skips table headers, empty rows, and non-course summary rows', () => {
  const records = parseCourseRows([
    ['課程', '學分', '成績'],
    ['', '', ''],
    ['本學期總學分', '18', ''],
    ['114-1-資料庫系統', '3', 'B+'],
  ])

  assert.deepEqual(records, [
    { term: '114-1', sectionId: '', courseName: '資料庫系統', credits: 3, grade: 'B+', code: '', provider: '', instructor: '', time: '', enrollmentStatus: '' },
  ])
})

test('keeps all iCGU offering fields without treating enrollment status as a grade', () => {
  assert.deepEqual(parseCourseRows([
    ['開課序號', '科目代號', '開課單位', '課程名稱', '授課教師', '學分', '上課時間', '狀態'],
    ['A0001', 'IT1000', '資工系', '測試課程', '測試教師', '3', '三 13:10-16:00', '加選'],
  ], '115-1'), [{
    term: '115-1', sectionId: 'A0001', courseName: '測試課程', credits: 3, grade: '', code: 'IT1000', provider: '資工系', instructor: '測試教師', time: '三 13:10-16:00', enrollmentStatus: '加選',
  }])
})
