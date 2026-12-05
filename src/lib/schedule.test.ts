import test from 'node:test'
import assert from 'node:assert/strict'
import { courses } from '../data/courses.ts'
import {
  filterCourses,
  getConflicts,
  getCourseConflicts,
} from './schedule.ts'

test('detects one overlap for two courses sharing Friday periods', () => {
  const first = courses.find((course) => course.id === 'cs2101')!
  const second = courses.find((course) => course.id === 'cm2203')!

  const conflicts = getConflicts([first, second])

  assert.deepEqual(conflicts, [
    {
      first,
      second,
      overlap: { day: 5, start: 3, end: 4 },
    },
  ])
})

test('does not flag courses on different weekdays', () => {
  const first = courses.find((course) => course.id === 'cs2101')!
  const second = courses.find((course) => course.id === 'cs3204')!

  assert.deepEqual(getCourseConflicts(first, [second]), [])
})

test('returns each distinct overlap for multi-slot courses without duplicate pairs', () => {
  const first = {
    ...courses.find((course) => course.id === 'cs3204')!,
    slots: [
      { day: 2, start: 3, end: 4 },
      { day: 4, start: 5, end: 6 },
    ],
  }
  const second = {
    ...courses.find((course) => course.id === 'ge1102')!,
    slots: [
      { day: 2, start: 4, end: 5 },
      { day: 4, start: 5, end: 5 },
    ],
  }

  const conflicts = getConflicts([first, second])

  assert.deepEqual(conflicts.map((conflict) => conflict.overlap), [
    { day: 2, start: 4, end: 4 },
    { day: 4, start: 5, end: 5 },
  ])
})

test('ignores a course compared with itself and duplicate ids', () => {
  const first = courses.find((course) => course.id === 'cs2101')!
  const second = courses.find((course) => course.id === 'cm2203')!

  assert.deepEqual(getConflicts([first, first]), [])
  assert.deepEqual(getConflicts([first, second, first]), getConflicts([first, second]))
})

test('filters keyword case-insensitively across code name and instructor', () => {
  const result = filterCourses(courses, {
    query: 'WANG',
    department: '',
    category: '',
    year: '',
    credits: '',
    day: '',
    period: '',
  })

  assert.ok(result.some((course) => course.instructor.includes('王')))
})

test('requires weekday and period filters to match one same slot', () => {
  const filters = {
    query: '',
    department: '',
    category: '',
    year: '',
    credits: '',
    day: '4',
    period: '5',
  }

  assert.deepEqual(filterCourses(courses, filters).map((course) => course.id), ['cs3204'])
  assert.deepEqual(filterCourses(courses, { ...filters, day: '2' }), [])
})
