import assert from 'node:assert/strict'
import test from 'node:test'
import { findCourseRecord, sameCourse } from './course-identity.ts'

test('repeat reminders use subject codes and prefer a pass over an earlier failure', () => {
  const internship = { code: 'RS4999', name: '校外實習', provider: '醫放系' }
  const passed = { ...internship, term: '114-1', credits: 4, status: 'passed' as const }
  const failed = { ...passed, term: '113-1', status: 'failed' as const }
  assert.equal(findCourseRecord([failed, passed], { ...internship, name: '校外實習（新課名）' }), passed)
  assert.equal(findCourseRecord([failed, passed], { ...internship, code: 'CE4042', provider: '化材系' }), undefined)
})

test('old records without subject codes need both the name and the offering unit', () => {
  const internship = { code: 'CE4042', name: '校外實習', provider: '化材系' }
  assert.ok(sameCourse(internship, { code: '', name: '校外 實習', provider: '化工與材料工程學系' }))
  assert.ok(!sameCourse(internship, { code: '', name: '校外實習', provider: '醫放系' }))
  assert.ok(!sameCourse(internship, { code: '', name: '校外實習' }))
  assert.ok(!sameCourse(internship, { ...internship, code: 'CE4043' }))
})
