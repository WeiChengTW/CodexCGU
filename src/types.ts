export type CourseCategory = string

export type TimeSlot = {
  day: number
  start: number
  end: number
}

export type Course = {
  id: string
  code: string
  name: string
  instructor: string
  department: string
  year: number
  category: CourseCategory
  credits: number
  location: string
  slots: TimeSlot[]
}
