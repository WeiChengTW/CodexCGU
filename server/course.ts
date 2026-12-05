import type { CourseSection } from '../src/sync-types.ts'
import { normalizeCourseCode, normalizeCourseName, normalizeProvider } from '../src/lib/course-identity.ts'

// iCGU 課程查詢頁 (/course) 背後的公開 API，不需登入
const api = 'https://catalog.cgu.edu.tw/IsService/api/Course'

export class CourseError extends Error {}

async function get(path: string): Promise<unknown> {
  const response = await fetch(`${api}/${path}`, { signal: AbortSignal.timeout(10_000) })
  if (!response.ok) throw new CourseError('校方課程查詢暫時無法使用，請稍後再試。')
  return response.json()
}

const text = (value: unknown) => typeof value === 'string' ? value.trim() : ''
const number = (value: unknown) => typeof value === 'number' ? value : Number(value) || 0

export function toSection(row: Record<string, unknown>): CourseSection {
  return {
    term: `${row.ACADMICYEAR}-${row.ACADMICTERM}`,
    sectionId: text(row.SECTIONID),
    code: text(row.CALL_ID),
    name: text(row.CCOURSENAME),
    englishName: text(row.ECOURSENAME),
    credits: number(row.CREDITS),
    instructor: text(row.NAME),
    department: text(row.DEPARTMENTNAME_C),
    year: text(row.YEAR),
    language: text(row.LANGUAGENAME),
    category: [text(row.CLASSIFICATIONCATNAME), text(row.COURSECATNAME)].filter(Boolean).join('・'),
    enrolled: number(row.CURRENRL),
    minEnrollment: number(row.MINENRL),
    maxEnrollment: number(row.MAXENRL),
    time: text(row.C_PTIME),
    intro: text(row.CHTINTRO),
    objective: text(row.OBJECTIVE),
    pedagogy: text(row.PEDAGOGY),
    scoring: text(row.SCOREMETHOD),
    textbook: text(row.TEXTBOOK),
    reference: text(row.REFBOOK),
    officeHour: text(row.OFFICEHOUR),
    lecture: text(row.LECTURE),
    annotation: text(row.ANNOTATION),
  }
}

const rows = (value: unknown) => Array.isArray(value) ? value.filter((row): row is Record<string, unknown> => !!row && typeof row === 'object') : []

export async function sectionById(sectionId: string): Promise<CourseSection> {
  if (!/^[A-Z0-9]{3,10}$/i.test(sectionId)) throw new CourseError('開課序號格式不正確。')
  const [row] = rows(await get(`GetCourseSections?sectionid=${encodeURIComponent(sectionId)}`))
  if (!row) throw new CourseError('校方查不到這個開課序號。')
  return toSection(row)
}

type SectionCriteria = { codes?: string[]; providers?: string[] }

// 科目表與開課名稱常有出入（「普通物理(2)」vs「普通物理學(2)」）：
// 先找完全相同；沒有就用去掉編號的課名查，留下開頭相同、編號也相同的課，並標示為相近
export function matchSections(name: string, found: CourseSection[], criteria: SectionCriteria = {}) {
  if (criteria.codes?.length) {
    const codes = new Set(criteria.codes.map(normalizeCourseCode))
    return { sections: found.filter((section) => codes.has(normalizeCourseCode(section.code))), approximate: false }
  }
  const providers = new Set(criteria.providers?.map(normalizeProvider))
  const eligible = providers.size ? found.filter((section) => providers.has(normalizeProvider(section.department))) : found
  const target = normalizeCourseName(name)
  const exact = eligible.filter((section) => normalizeCourseName(section.name) === target)
  if (exact.length) return { sections: exact, approximate: false }
  const base = target.replace(/\(\d+\)$/, '')
  const suffix = /\(\d+\)$/.exec(target)?.[0] ?? ''
  const near = eligible.filter((section) => {
    const candidate = normalizeCourseName(section.name)
    return candidate.startsWith(base) && candidate.endsWith(suffix)
  })
  return { sections: near, approximate: near.length > 0 }
}

// 選課建議用：查最新開放查詢的學期；沒開就再查前一個正規學期（不含暑修），供安排下學期參考
export async function sectionsByName(name: string, criteria: SectionCriteria = {}) {
  if (!name.trim() || name.length > 60) throw new CourseError('課程名稱格式不正確。')
  const semesters = rows(await get('GetSemester')).filter((row) => row.SEARCHCOURSE === '1' && row.ACADMICTERM !== '3').slice(0, 2)
  if (!semesters.length) throw new CourseError('校方目前沒有開放查詢的學期。')
  const latestTerm = `${semesters[0].ACADMICYEAR}-${semesters[0].ACADMICTERM}`
  const base = name.normalize('NFKC').replace(/\s+/g, '').replace(/\([一二\d]+\)$/, '')
  for (const semester of semesters) {
    const found = rows(await get(`GetCourseSections?termid=${number(semester.TERMID)}&cName=${encodeURIComponent(base)}`)).map(toSection)
    const match = matchSections(name, found, criteria)
    if (match.sections.length) return { term: `${semester.ACADMICYEAR}-${semester.ACADMICTERM}`, latestTerm, ...match }
  }
  return { term: latestTerm, latestTerm, sections: [] as CourseSection[], approximate: false }
}

export type PlannerCourse = {
  id: string; code: string; name: string; instructor: string; department: string; year: number
  category: string; credits: number; location: string; slots: { day: number; start: number; end: number }[]
}

// PTIMELIST 的 WEEK：1=日、2=一 … 7=六；本站 day：1=一 … 7=日
export function toPlannerCourse(row: Record<string, unknown>): PlannerCourse {
  const times = Array.isArray(row.PTIMELIST) ? row.PTIMELIST as Record<string, unknown>[] : []
  return {
    id: text(row.SECTIONID), code: text(row.CALL_ID), name: text(row.CCOURSENAME), instructor: text(row.NAME),
    department: text(row.DEPARTMENTNAME_C), year: number(row.YEAR), category: text(row.CLASSIFICATIONCATNAME) || '其他',
    credits: number(row.CREDITS), location: '',
    slots: times.map((time) => ({ day: ((number(time.WEEK) + 5) % 7) + 1, start: number(time.S_PTIME), end: number(time.E_PTIME) }))
      .filter((slot) => slot.start > 0 && slot.end >= slot.start),
  }
}

// 整學期開課約 2000 班、7MB：只留排課用的欄位，快取 10 分鐘；詳細資料點開時再用 sectionById 查
// ponytail: 單一行程記憶體快取，多人共用伺服器時再換
let termCache: { at: number; value: { term: string; courses: PlannerCourse[] } } | null = null
export async function termCourses() {
  if (termCache && Date.now() - termCache.at < 600_000) return termCache.value
  const [semester] = rows(await get('GetSemester')).filter((row) => row.SEARCHCOURSE === '1' && row.ACADMICTERM !== '3')
  if (!semester) throw new CourseError('校方目前沒有開放查詢的學期。')
  const found = rows(await get(`GetCourseSections?termid=${number(semester.TERMID)}&cName=`))
  const value = { term: `${semester.ACADMICYEAR}-${semester.ACADMICTERM}`, courses: found.map(toPlannerCourse).filter((course) => course.id) }
  termCache = { at: Date.now(), value }
  return value
}
