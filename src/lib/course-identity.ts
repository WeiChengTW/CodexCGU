export type CourseIdentity = { code?: string; name: string; provider?: string }

const providerAliases: Readonly<Record<string, string>> = {
  化材系: '化工與材料工程學系', 醫放系: '醫學影像暨放射科學系', 資工系: '資訊工程學系', 資管系: '資訊管理學系',
  工商系: '工商管理學系', 電機系: '電機工程學系', 電子系: '電子工程學系', 機械系: '機械工程學系',
  醫工系: '生物醫學工程學系', 醫技系: '醫學生物技術暨檢驗學系', 中醫系: '中醫學系(雙主修_單修)',
  工設系: '工業設計學系', 醫管系: '醫務管理學系', 數金科系: '數位金融科技學系',
  呼治系: '呼吸治療學系', 物治系: '物理治療學系', 職治系: '職能治療學系',
  人工智慧學士學程: '人工智慧學系',
  工學院: '工程學院', 管院: '管理學院', 通識教育中心: '通識中心',
}

export const normalizeCourseName = (value: string) => value.normalize('NFKC').replace(/\s+/g, '').replace(/台/g, '臺')
export const normalizeCourseCode = (value = '') => value.normalize('NFKC').trim().toUpperCase()

export const normalizeProvider = (value = '') => {
  const name = normalizeCourseName(value)
  return (providerAliases[name] ?? name).replace(/學系$/, '系')
}

export function sameCourse(a: CourseIdentity, b: CourseIdentity): boolean {
  const aCode = normalizeCourseCode(a.code)
  const bCode = normalizeCourseCode(b.code)
  if (aCode && bCode) return aCode === bCode
  const provider = normalizeProvider(a.provider)
  return !!provider && provider === normalizeProvider(b.provider) && normalizeCourseName(a.name) === normalizeCourseName(b.name)
}

export function matchesCourseOption(course: CourseIdentity, option: { name: string; codes?: string[]; providers?: string[] }): boolean {
  const code = normalizeCourseCode(course.code)
  if (code && option.codes?.length) return option.codes.includes(code)
  const provider = normalizeProvider(course.provider)
  return !!provider && !!option.providers?.some((unit) => normalizeProvider(unit) === provider)
    && normalizeCourseName(course.name) === normalizeCourseName(option.name)
}

export function findCourseRecord<T extends CourseIdentity & { term: string; status: 'passed' | 'in_progress' | 'failed' }>(records: T[], target: CourseIdentity): T | undefined {
  const rank = { passed: 0, in_progress: 1, failed: 2 }
  return records.filter((record) => sameCourse(record, target))
    .sort((a, b) => rank[a.status] - rank[b.status] || b.term.localeCompare(a.term))[0]
}
