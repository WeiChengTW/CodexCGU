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

test('course recommendations find the correct internship and PE subjects by identity', () => {
  const mechanical = { ...section('校外實習'), code: 'ME4861', department: '機械系' }
  const chemical = { ...section('校外實習'), code: 'CE4042', department: '化材系' }
  assert.deepEqual(matchSections('校外實習', [chemical, mechanical], { codes: ['ME4861'], providers: ['機械工程學系'] }).sections, [mechanical])
  assert.deepEqual(matchSections('校外實習', [chemical], { providers: ['機械工程學系'] }).sections, [])
  const pe = { ...section('體育大一(1)'), code: 'SP1001', department: '機械系' }
  assert.deepEqual(matchSections('體育(一)', [pe], { codes: ['SP1001'] }).sections, [pe])
})

test('maps iCGU weekday numbers (1=Sunday) to Monday-first days', () => {
  const course = toPlannerCourse({ SECTIONID: 'A1', CCOURSENAME: '課', PTIMELIST: [{ WEEK: 2, S_PTIME: 1, E_PTIME: 2 }, { WEEK: 1, S_PTIME: 3, E_PTIME: 3 }, { WEEK: 5, S_PTIME: 0, E_PTIME: 0 }] })
  assert.deepEqual(course.slots, [{ day: 1, start: 1, end: 2 }, { day: 7, start: 3, end: 3 }])
})
