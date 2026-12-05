import test from 'node:test'
import assert from 'node:assert/strict'
import { filterCourses, getConflicts, getCourseConflicts, periodEnd, periodStart } from './schedule.ts'
import type { Course } from '../types.ts'

const course = (id: string, slots: Course['slots'], instructor = ''): Course =>
  ({ id, code: id, name: id, instructor, department: '資工系', year: 2, category: '系定必修', credits: 3, location: '', slots })
const empty = { query: '', department: '', category: '', year: '', credits: '', day: '', period: '' }

test('reports each distinct overlap once, ignoring the same course twice', () => {
  const first = course('a', [{ day: 2, start: 3, end: 4 }, { day: 4, start: 5, end: 6 }])
  const second = course('b', [{ day: 2, start: 4, end: 5 }, { day: 4, start: 5, end: 5 }])
  assert.deepEqual(getConflicts([first, second, first]).map((conflict) => conflict.overlap), [{ day: 2, start: 4, end: 4 }, { day: 4, start: 5, end: 5 }])
  assert.deepEqual(getCourseConflicts(first, [course('c', [{ day: 5, start: 3, end: 4 }])]), [])
})

test('filters by keyword and by weekday and period on the same slot', () => {
  const courses = [course('a', [{ day: 4, start: 5, end: 6 }], 'WANG 王'), course('b', [{ day: 2, start: 5, end: 5 }])]
  assert.deepEqual(filterCourses(courses, { ...empty, query: 'wang' }).map(({ id }) => id), ['a'])
  assert.deepEqual(filterCourses(courses, { ...empty, day: '4', period: '5' }).map(({ id }) => id), ['a'])
  assert.deepEqual(filterCourses(courses, { ...empty, day: '2', period: '6' }), [])
})

test('period times skip the unnumbered noon break', () => {
  assert.deepEqual([1, 4, 5, 13].map((period) => `${periodStart(period)}-${periodEnd(period)}`), ['08:10-09:00', '11:10-12:00', '13:10-14:00', '21:10-22:00'])
})
