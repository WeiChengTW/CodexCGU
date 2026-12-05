export type CourseRecord = {
  term: string
  sectionId: string
  courseName: string
  credits: number
  grade: string
  code: string
  provider: string
  instructor: string
  time: string
  enrollmentStatus: string
}
export type StudentProfile = { entryYear: number; departmentId: number; honors: boolean }
export type SyncState = {
  status: 'idle' | 'waiting_for_login' | 'complete' | 'error'
  message: string
  records: CourseRecord[]
  profile: StudentProfile | null
}
export type ProfileOptions = { departments: { id: number; name: string }[]; years: number[] }
