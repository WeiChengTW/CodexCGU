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
export type GradeRecord = {
  term: string
  code: string
  courseName: string
  score: string
  passed: boolean
  credits: number
  note: string
}
export type StudentProfile ={ entryYear: number; departmentId: number; honors: boolean }
export type SyncState = {
  status: 'idle' | 'waiting_for_login' | 'complete' | 'error'
  message: string
  records: CourseRecord[]
  profile: StudentProfile | null
  suggestedProfile?: Partial<Pick<StudentProfile, 'entryYear' | 'departmentId'>>
  importedFromYear?: number
}
export type AuditBucketKey = 'required' | 'elective' | 'external' | 'english' | 'core_arts' | 'core_civic' | 'core' | 'whole_person' | 'multi' | 'honors_advanced' | 'free'
export type AuditCourse = { term: string; code: string; name: string; credits: number; status: 'passed' | 'failed' | 'in_progress'; provider?: string; transfer?: boolean; sectionId?: string }
export type AuditBucketItem = { term: string; name: string; credits: number; status: AuditCourse['status']; note: string; overflow: boolean; sectionId: string }
export type AuditCourseOption = { name: string; credits: number; codes?: string[]; providers?: string[] }
export type AuditResult = {
  profile: StudentProfile & { departmentName: string }
  includeCurrent: boolean
  currentTerm: string | null
  history: AuditCourse[]
  graduation: { required: number; counted: number; inProgress: number }
  buckets: {
    key: AuditBucketKey; label: string; required: number; counted: number; inProgress: number; remaining: number
    pendingRequirement?: string; ownElective?: { counted: number; required: number; remaining: number; label?: string }; items: AuditBucketItem[]
  }[]
  missingRequired: (AuditCourseOption & { gradeYear: string; semester: string })[]
  possibleMatches: { required: string; taken: string; term: string; credits: number }[]
  overflow: { term: string; name: string; credits: number; bucket: string; status: AuditCourse['status'] }[]
  unclassified: AuditCourse[]
  failed: AuditCourse[]
  multiDomains: { taken: string[]; needed: number }
  domains: null | {
    minCount: number
    minCredits: number
    satisfied: boolean
    totals: { domain: string; credits: number }[]
    courses: { key: string; name: string; term: string; credits: number; options: string[]; domain: string; source: 'fixed' | 'user' | 'auto'; status: AuditCourse['status'] }[]
  }
  suggestions: { label: string; remaining: number; courses: (AuditCourseOption & { note: string })[] }[]
  notes: string[]
}
export type ProfileOptions = { departments: { id: number; name: string; years: number[] }[]; years: number[] }
export type CourseSection = {
  term: string
  sectionId: string
  code: string
  name: string
  englishName: string
  credits: number
  instructor: string
  department: string
  year: string
  language: string
  category: string
  enrolled: number
  minEnrollment: number
  maxEnrollment: number
  time: string
  intro: string
  objective: string
  pedagogy: string
  scoring: string
  textbook: string
  reference: string
  officeHour: string
  lecture: string
  annotation: string
}
