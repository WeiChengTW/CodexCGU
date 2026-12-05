import type { Course, TimeSlot } from '../types.ts'

export type CourseConflict = {
  first: Course
  second: Course
  overlap: TimeSlot
}

export type CourseFilters = {
  query: string
  department: string
  category: string
  year: string
  credits: string
  day: string
  period: string
}

function overlap(first: TimeSlot, second: TimeSlot): TimeSlot | null {
  if (first.day !== second.day) return null

  const start = Math.max(first.start, second.start)
  const end = Math.min(first.end, second.end)
  if (start > end) return null

  return { day: first.day, start, end }
}

function pairKey(first: Course, second: Course, slot: TimeSlot): string {
  const ids = [first.id, second.id].sort()
  return `${ids[0]}:${ids[1]}:${slot.day}:${slot.start}:${slot.end}`
}

export function getCourseConflicts(
  course: Course,
  selectedCourses: Course[],
): CourseConflict[] {
  const conflicts: CourseConflict[] = []
  const seen = new Set<string>()

  for (const selected of selectedCourses) {
    if (selected.id === course.id) continue

    for (const candidateSlot of course.slots) {
      for (const selectedSlot of selected.slots) {
        const slot = overlap(candidateSlot, selectedSlot)
        if (!slot) continue

        const key = pairKey(course, selected, slot)
        if (seen.has(key)) continue
        seen.add(key)
        conflicts.push({ first: course, second: selected, overlap: slot })
      }
    }
  }

  return conflicts
}

export function getConflicts(courses: Course[]): CourseConflict[] {
  const conflicts: CourseConflict[] = []
  const seen = new Set<string>()

  for (let firstIndex = 0; firstIndex < courses.length; firstIndex += 1) {
    const first = courses[firstIndex]
    for (let secondIndex = firstIndex + 1; secondIndex < courses.length; secondIndex += 1) {
      const second = courses[secondIndex]
      if (first.id === second.id) continue

      for (const firstSlot of first.slots) {
        for (const secondSlot of second.slots) {
          const slot = overlap(firstSlot, secondSlot)
          if (!slot) continue

          const key = pairKey(first, second, slot)
          if (seen.has(key)) continue
          seen.add(key)
          conflicts.push({ first, second, overlap: slot })
        }
      }
    }
  }

  return conflicts
}

function hasMatchingSlot(course: Course, filters: CourseFilters): boolean {
  const hasDayFilter = filters.day !== ''
  const hasPeriodFilter = filters.period !== ''
  if (!hasDayFilter && !hasPeriodFilter) return true

  const day = hasDayFilter ? Number(filters.day) : undefined
  const period = hasPeriodFilter ? Number(filters.period) : undefined

  return course.slots.some((slot) => {
    if (day !== undefined && slot.day !== day) return false
    if (period !== undefined && (period < slot.start || period > slot.end)) return false
    return true
  })
}

export function filterCourses(courses: Course[], filters: CourseFilters): Course[] {
  const query = filters.query.trim().toLocaleLowerCase()

  return courses.filter((course) => {
    if (query !== '') {
      const searchable = [course.code, course.name, course.instructor]
        .join(' ')
        .toLocaleLowerCase()
      if (!searchable.includes(query)) return false
    }
    if (filters.department !== '' && course.department !== filters.department) return false
    if (filters.category !== '' && course.category !== filters.category) return false
    if (filters.year !== '' && course.year !== Number(filters.year)) return false
    if (filters.credits !== '' && course.credits !== Number(filters.credits)) return false
    return hasMatchingSlot(course, filters)
  })
}

// 長庚節次（校方 API PTIMELIST 實測）：1–4 節 08:10 起，12:10 午休不編號，第 5 節 13:10 … 第 13 節 21:10
const hour = (period: number) => period + (period <= 4 ? 7 : 8)
const pad = (value: number) => String(value).padStart(2, '0')
export const periodStart = (period: number) => `${pad(hour(period))}:10`
export const periodEnd = (period: number) => `${pad(hour(period) + 1)}:00`
