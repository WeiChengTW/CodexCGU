import test from 'node:test'
import assert from 'node:assert/strict'
import { parseCourseRows } from './cgu-sync.ts'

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
