import test from 'node:test'
import assert from 'node:assert/strict'
import { matchSections, toPlannerCourse, toSection } from './course.ts'

const section = (name: string) => toSection({ CCOURSENAME: name, SECTIONID: name, ACADMICYEAR: 115, ACADMICTERM: '1' })

test('prefers exact course names, ignoring fuzzy hits from the official search', () => {
  const result = matchSections('作業系統', [section('作業系統'), section('嵌入式作業系統')])
  assert.deepEqual(result.sections.map(({ name }) => name), ['作業系統'])
  assert.equal(result.approximate, false)
})

test('falls back to similarly named courses with the same number, flagged as approximate', () => {
  const result = matchSections('普通物理(2)', [section('普通物理學(1)'), section('普通物理學(2)'), section('普通化學(2)')])
  assert.deepEqual(result.sections.map(({ name }) => name), ['普通物理學(2)'])
  assert.equal(result.approximate, true)
})

test('maps iCGU weekday numbers (1=Sunday) to Monday-first days', () => {
  const course = toPlannerCourse({ SECTIONID: 'A1', CCOURSENAME: '課', PTIMELIST: [{ WEEK: 2, S_PTIME: 1, E_PTIME: 2 }, { WEEK: 1, S_PTIME: 3, E_PTIME: 3 }, { WEEK: 5, S_PTIME: 0, E_PTIME: 0 }] })
  assert.deepEqual(course.slots, [{ day: 1, start: 1, end: 2 }, { day: 7, start: 3, end: 3 }])
})
