import { DatabaseSync } from 'node:sqlite'
import { openStudentDb, type SavedStudent } from './student-store.ts'
import type { AuditBucketItem, AuditBucketKey, AuditCourse, AuditResult, StudentProfile } from '../src/sync-types.ts'

export class AuditError extends Error {}

type CatalogCourse = {
  name: string
  credits: number
  category: string
  gradeYear?: string
  semester?: string
  domains?: string[]
  external?: boolean
}

export type DomainRule = { domains: string[]; minCount: number; minCredits: number }

export type Rules = {
  departmentName: string
  graduationCredits: number
  caps: Record<AuditBucketKey, number>
  dept: Map<string, CatalogCourse>
  general: Map<string, CatalogCourse>
  honors: Map<string, CatalogCourse>
  otherDept: Set<string>
  // 規則庫有寫他系選修上限才顯示、才限制
  externalLimited: boolean
  ownElectiveMin?: number
  domainRule: DomainRule | null
  honorsEnabled: boolean
  multiDomainsNeeded?: number
  // 系上必修直接抵免某門通識（人工智慧學系「AI程式語言」抵「人工智慧概論」）：只滿足通識要求，不加畢業總學分
  waivers?: { from: string; to: string; credits: number }[]
  notes: string[]
}

const labels: Record<AuditBucketKey, string> = {
  required: '系必修',
  elective: '系選修',
  external: '他系選修（含於選修）',
  english: '通識：英文',
  core_arts: '通識核心：藝術與人文思維',
  core_civic: '通識核心：公民與社會探究',
  core: '通識核心',
  whole_person: '通識：全人領域',
  multi: '通識：多元選修',
  honors_advanced: '榮譽學程：進階專業',
  free: '自由學分',
}

const multiDomainLabels: Record<string, string> = {
  multi_humanities_arts: '人文藝術', multi_social_sciences: '社會科學', multi_natural_sciences: '自然科學',
  multi_computing: '運算思維', cross_domain: '跨域學習與實踐', whole_person: '全人發展',
}

// iCGU 用半形括號、規則庫用全形，NFKC 統一後再比對
// 台／臺 異體字：修課紀錄寫「台灣詩．鄉土情」、規則庫是「臺灣詩．鄉土情」
// 服務學習等 0.3 學分課累加會出現 1.6999…，一律取到小數兩位
const round2 = (n: number) => Math.round(n * 100) / 100

export const normalizeName = (name: string) => name.normalize('NFKC').replace(/\s+/g, '').replace(/台/g, '臺')

type Target = AuditBucketKey | 'core_any'

// ponytail: 科目表「普通物理(1)」、實際開課「普通物理學(1)」只差一個「學」；其他改名要等課程對照表
const requiredAlias = (name: string, rules: Rules) => {
  const alias = name.replace(/學(\(\d+\))?$/, '$1')
  return alias !== name && !rules.dept.has(name) && rules.dept.get(alias)?.category === 'required' ? alias : null
}

// first：榮譽學程抵免課優先採計，同類的一般通識課才是超修
function classify(course: AuditCourse, rules: Rules): { target: Target; domain?: string; domains?: string[]; first?: boolean; alias?: string; honorsAdvanced?: boolean } | null {
  const name = normalizeName(course.name)
  const alias = requiredAlias(name, rules)
  if (alias) return { target: 'required', alias }
  const honors = rules.honors.get(name)
  if (honors && (course.code.startsWith('HN') || (!rules.dept.has(name) && !rules.general.has(name)))) {
    if (!rules.honorsEnabled) return { target: 'free' }
    if (name.startsWith('英文專修學習')) return { target: 'english', first: true }
    if (name.startsWith('批判性思考')) return { target: 'core_any' }
    // 抵免多元學分，但不算一個新領域
    if (name.startsWith('青年領袖論壇')) return { target: 'multi', first: true }
    // 簡章：進階專業「採計為所屬學系自由學分」；實際走他系選修→系選修→自由學分的路，另外記一筆榮譽學程進度
    return honors.category === 'college_advanced' ? { target: 'external', honorsAdvanced: true } : { target: 'free' }
  }
  const dept = rules.dept.get(name)
  if (dept?.category === 'required') return { target: 'required' }
  if (dept) return dept.external ? { target: 'external' } : { target: 'elective', domains: dept.domains ?? [] }
  const general = rules.general.get(name)?.category
  if (general === 'english') return { target: 'english' }
  if (general === 'core_arts_humanities') return { target: 'core_arts' }
  if (general === 'core_civic_social') return { target: 'core_civic' }
  if (general === 'whole_person' && rules.caps.whole_person) return { target: 'whole_person' }
  if (general) return { target: 'multi', domain: multiDomainLabels[general] ?? general }
  if (rules.otherDept.has(name)) return { target: 'external' }
  return null
}

type DomainItem = { key: string; credits: number; options: string[] }

// 每門跨領域課只能算一個領域：先窮舉所有分配，找出達標領域數最多、其次離門檻最近的組合
export function assignDomains(items: DomainItem[], rule: DomainRule, overrides: Record<string, string>) {
  const assignment = new Map<string, { domain: string; source: 'fixed' | 'user' | 'auto' }>()
  const totals = new Map(rule.domains.map((domain) => [domain, 0]))
  const open: DomainItem[] = []
  for (const item of items) {
    const override = overrides[item.key]
    if (item.options.length === 1) assignment.set(item.key, { domain: item.options[0], source: 'fixed' })
    else if (override && item.options.includes(override)) assignment.set(item.key, { domain: override, source: 'user' })
    else { open.push(item); continue }
    const domain = assignment.get(item.key)!.domain
    totals.set(domain, (totals.get(domain) ?? 0) + item.credits)
  }

  const score = () => {
    const sorted = [...totals.values()].sort((a, b) => b - a)
    const satisfied = Math.min(rule.minCount, sorted.filter((credits) => credits >= rule.minCredits).length)
    const progress = sorted.slice(0, rule.minCount).reduce((sum, credits) => sum + Math.min(credits, rule.minCredits), 0)
    return satisfied * 10_000 + progress
  }

  const combos = open.reduce((product, item) => product * item.options.length, 1)
  let best: string[] = open.map((item) => item.options[0])
  if (combos <= 200_000) {
    let bestScore = -1
    const current: string[] = []
    const search = (index: number) => {
      if (index === open.length) {
        const value = score()
        if (value > bestScore) { bestScore = value; best = [...current] }
        return
      }
      for (const domain of open[index].options) {
        totals.set(domain, totals.get(domain)! + open[index].credits)
        current.push(domain)
        search(index + 1)
        current.pop()
        totals.set(domain, totals.get(domain)! - open[index].credits)
      }
    }
    search(0)
  } else {
    // ponytail: 組合數過大時改用貪婪法，近似解；實際一個學生的跨領域課通常不到 10 門
    best = open.map((item) => {
      let pick = item.options[0]
      let pickScore = -1
      for (const domain of item.options) {
        totals.set(domain, totals.get(domain)! + item.credits)
        const value = score()
        totals.set(domain, totals.get(domain)! - item.credits)
        if (value > pickScore) { pickScore = value; pick = domain }
      }
      totals.set(pick, totals.get(pick)! + item.credits)
      return pick
    })
    open.forEach((item, index) => totals.set(best[index], totals.get(best[index])! - item.credits))
  }
  open.forEach((item, index) => {
    assignment.set(item.key, { domain: best[index], source: 'auto' })
    totals.set(best[index], totals.get(best[index])! + item.credits)
  })
  return { assignment, totals }
}

export function buildAudit(
  rules: Rules, courses: AuditCourse[], includeCurrent: boolean, overrides: Record<string, string> = {},
): Omit<AuditResult, 'profile' | 'currentTerm' | 'failed'> {
  const used = Object.fromEntries(Object.keys(labels).map((key) => [key, 0])) as Record<AuditBucketKey, number>
  const inProgress = { ...used }
  const overflow: AuditResult['overflow'] = []
  const unclassified: AuditCourse[] = []
  const multiDomains = new Set<string>()
  const coreDomains = new Set<'core_arts' | 'core_civic'>()
  let ownElectiveCredits = 0
  const done = new Set<string>()
  const electives: (DomainItem & { course: AuditCourse })[] = []

  // 每類的計算明細：哪門課在這類採計了幾學分、為什麼
  const items = Object.fromEntries(Object.keys(labels).map((key) => [key, []])) as unknown as Record<AuditBucketKey, AuditBucketItem[]>
  const take = (key: AuditBucketKey, credits: number, course: AuditCourse, note = '') => {
    const amount = round2(Math.min(credits, Math.max(0, rules.caps[key] - used[key])))
    used[key] = round2(used[key] + amount)
    if (course.status === 'in_progress') inProgress[key] = round2(inProgress[key] + amount)
    // 0 學分必修（如軟硬體專題(1)）也要列出，才看得出已修
    if (amount > 0 || course.credits === 0) {
      items[key].push({ term: course.term, name: course.name, credits: amount, status: course.status, note: [course.transfer ? '抵免' : '', note].filter(Boolean).join('・'), overflow: false, sectionId: course.sectionId ?? '' })
    }
    return round2(credits - amount)
  }

  const counted = courses.filter((course) => course.status === 'passed' || (includeCurrent && course.status === 'in_progress'))
  // 榮譽英文／多元抵免最先算；批判性思考可抵任一核心領域，放最後才能補到真正缺的那個領域
  const rank = (rule: ReturnType<typeof classify>) => {
    if (rule?.first) return 0
    if (rule?.target === 'core_any') return 3
    return rules.ownElectiveMin !== undefined && rule?.target === 'external' ? 2 : 1
  }
  const ordered = counted.map((course) => ({ course, rule: classify(course, rules) }))
    .sort((a, b) => rank(a.rule) - rank(b.rule) || +!Number.isInteger(a.course.credits) - +!Number.isInteger(b.course.credits) || a.course.term.localeCompare(b.course.term))

  // 抵免先算，通識多元的空間才不會被一般課佔掉
  let waived = 0
  let waivedInProgress = 0
  const waivedCourses = new Set<string>()
  for (const waiver of rules.waivers ?? []) {
    const targetName = normalizeName(waiver.to)
    if (waivedCourses.has(targetName)) continue
    const sources = counted.filter((course) => normalizeName(course.name) === normalizeName(waiver.from))
    const source = sources.find((course) => course.status === 'passed') ?? sources[0]
    const target = rules.general.get(targetName)
    if (!source || !target) continue
    if (counted.some((course) => course.status === 'passed' && normalizeName(course.name) === targetName)) continue
    waivedCourses.add(targetName)
    const before = used.multi
    take('multi', waiver.credits, { ...source, name: waiver.to, credits: waiver.credits, transfer: false, sectionId: '' }, `由「${waiver.from}」抵免，不加進畢業總學分`)
    waived += used.multi - before
    if (source.status === 'in_progress') waivedInProgress += used.multi - before
    multiDomains.add(multiDomainLabels[target.category] ?? target.category)
    done.add(targetName)
  }

  for (const { course, rule } of ordered) {
    if (waivedCourses.has(normalizeName(course.name))) continue
    done.add(rule?.alias ?? normalizeName(course.name))
    if (!rule) {
      // 0 學分（體育等）不影響學分計算，不列出
      if (course.credits > 0) unclassified.push(course)
      continue
    }
    if (rule.domain) multiDomains.add(rule.domain)
    // 只是榮譽學程的修課進度，學分已經算在他系選修那邊，不重複加總
    if (rule.honorsAdvanced) take('honors_advanced', course.credits, course, '學分採計於他系選修')
    const note = rule.honorsAdvanced ? '榮譽學程進階專業' : rule.first || rule.target === 'core_any' ? '榮譽學程抵免' : rule.domain ? `${rule.domain}領域` : rule.alias ? `抵科目表「${rule.alias}」` : ''
    let rest: number
    let bucket: AuditBucketKey
    if (rules.caps.core && (rule.target === 'core_arts' || rule.target === 'core_civic' || rule.target === 'core_any')) {
      const domain = rule.target === 'core_any'
        ? (coreDomains.has('core_arts') ? 'core_civic' : 'core_arts') : rule.target
      if (course.credits > 0) coreDomains.add(domain)
      bucket = 'core'
      rest = take(bucket, course.credits, course, [labels[domain], note].filter(Boolean).join('・'))
    } else if (rule.target === 'core_any') {
      bucket = rules.caps.core_arts - used.core_arts >= rules.caps.core_civic - used.core_civic ? 'core_arts' : 'core_civic'
      rest = take(bucket, course.credits, course, note)
      if (rest) rest = take(bucket === 'core_arts' ? 'core_civic' : 'core_arts', rest, course, note)
    } else if (rule.target === 'external') {
      // 他系選修先過「至多採認」的關，通過的部分再算進系選修
      bucket = 'external'
      const eligible = rules.ownElectiveMin === undefined ? course.credits
        : Math.min(course.credits, Math.max(0, rules.caps.elective - used.elective))
      const allowed = eligible - take('external', eligible, course, note)
      rest = course.credits - allowed + (allowed ? take('elective', allowed, course, ['他系選修', note].filter(Boolean).join('・')) : 0)
    } else {
      bucket = rule.target
      rest = take(bucket, course.credits, course, note)
      if (bucket === 'elective') ownElectiveCredits += course.credits - rest
    }
    if (rule.target === 'elective' && rules.domainRule && rule.domains?.length) {
      electives.push({ key: normalizeName(course.name), credits: course.credits, options: rule.domains, course })
    }
    if (rest && bucket !== 'free') rest = take('free', rest, course, `由「${labels[bucket]}」超出移入`)
    if (rest) {
      overflow.push({ term: course.term, name: course.name, credits: rest, bucket: labels[bucket], status: course.status })
      items[bucket].push({ term: course.term, name: course.name, credits: rest, status: course.status, note: '超出上限，不計入畢業學分', overflow: true, sectionId: course.sectionId ?? '' })
    }
  }

  // 科目表寫「體育」、修課紀錄是「體育大一(1)」：沒有括號編號的必修，用課名開頭比對
  const isDone = (name: string) => done.has(name) || (!name.includes('(') && [...done].some((taken) => taken.startsWith(name)))
  const remaining = (key: AuditBucketKey) => Math.max(0, rules.caps[key] - used[key])
  const pick = (pool: Iterable<CatalogCourse>, keep: (course: CatalogCourse) => boolean, limit = 8) =>
    [...pool].filter((course) => !done.has(normalizeName(course.name)) && keep(course)).slice(0, limit)
      .map(({ name, credits, category, domains }) => ({ name, credits, note: multiDomainLabels[category] ?? domains?.join('、') ?? '' }))

  const suggestions: AuditResult['suggestions'] = []
  let domains: AuditResult['domains'] = null
  if (rules.domainRule) {
    const rule = rules.domainRule
    const { assignment, totals } = assignDomains(electives, rule, overrides)
    for (const item of items.elective) {
      const domain = assignment.get(normalizeName(item.name))?.domain
      if (domain && !item.note) item.note = `${domain}領域`
    }
    const ranked = [...totals].sort((a, b) => b[1] - a[1])
    const satisfied = ranked.filter(([, credits]) => credits >= rule.minCredits).length >= rule.minCount
    domains = {
      minCount: rule.minCount, minCredits: rule.minCredits, satisfied,
      totals: rule.domains.map((domain) => ({ domain, credits: round2(totals.get(domain) ?? 0) })),
      courses: electives.map(({ key, course, credits, options }) => ({
        key, name: course.name, term: course.term, credits, options, status: course.status, ...assignment.get(key)!,
      })),
    }
    // 離門檻最近的幾個領域是最省力的補法
    for (const [domain, credits] of ranked.slice(0, rule.minCount)) {
      if (credits >= rule.minCredits) continue
      suggestions.push({
        label: `系選修・${domain}領域`,
        remaining: rule.minCredits - credits,
        courses: pick(rules.dept.values(), (course) => course.category === 'elective' && !!course.domains?.includes(domain)),
      })
    }
  }
  if (remaining('elective') && !suggestions.length) {
    suggestions.push({ label: labels.elective, remaining: remaining('elective'), courses: pick(rules.dept.values(), (course) => course.category === 'elective' && !course.external) })
  }
  const ownElective = rules.ownElectiveMin === undefined ? undefined : {
    required: rules.ownElectiveMin, counted: round2(ownElectiveCredits),
    remaining: round2(Math.max(0, rules.ownElectiveMin - ownElectiveCredits)),
  }
  if (ownElective?.remaining && ownElective.remaining !== remaining('elective')) {
    suggestions.unshift({ label: '本系選修最低學分', remaining: ownElective.remaining,
      courses: pick(rules.dept.values(), (course) => course.category === 'elective' && !course.external) })
  }
  if (remaining('english')) suggestions.push({ label: labels.english, remaining: remaining('english'), courses: pick(rules.general.values(), (course) => course.category === 'english') })
  if (remaining('core_arts')) suggestions.push({ label: labels.core_arts, remaining: remaining('core_arts'), courses: pick(rules.general.values(), (course) => course.category === 'core_arts_humanities') })
  if (remaining('core_civic')) suggestions.push({ label: labels.core_civic, remaining: remaining('core_civic'), courses: pick(rules.general.values(), (course) => course.category === 'core_civic_social') })
  if (rules.caps.core) {
    const coreCategories = [['core_arts', 'core_arts_humanities'], ['core_civic', 'core_civic_social']] as const
    const missing = coreCategories.filter(([key]) => !coreDomains.has(key))
    for (const [key, category] of missing) {
      suggestions.push({ label: `${labels[key]}（至少一門）`, remaining: 0, courses: pick(rules.general.values(), (course) => course.category === category) })
    }
    if (remaining('core') && !missing.length) {
      suggestions.push({ label: labels.core, remaining: remaining('core'), courses: pick(rules.general.values(), (course) => coreCategories.some(([, category]) => course.category === category)) })
    }
  }
  if (remaining('whole_person')) suggestions.push({ label: labels.whole_person, remaining: remaining('whole_person'), courses: pick(rules.general.values(), (course) => course.category === 'whole_person') })
  const domainsNeeded = rules.multiDomainsNeeded ?? 3
  if (remaining('multi') || multiDomains.size < domainsNeeded) {
    const missingDomain = multiDomains.size < domainsNeeded
    suggestions.push({
      label: missingDomain ? `${labels.multi}（還需 ${domainsNeeded - multiDomains.size} 個新領域）` : labels.multi,
      remaining: remaining('multi'),
      courses: pick(rules.general.values(), (course) => course.category in multiDomainLabels && (!missingDomain || !multiDomains.has(multiDomainLabels[course.category]))),
    })
  }
  if (rules.honorsEnabled && remaining('honors_advanced')) {
    suggestions.push({ label: labels.honors_advanced, remaining: remaining('honors_advanced'), courses: pick(rules.honors.values(), (course) => course.category === 'college_advanced') })
  }

  const buckets = (Object.keys(labels) as AuditBucketKey[])
    .filter((key) => key === 'external' ? rules.externalLimited : rules.caps[key] > 0 || used[key] > 0)
    .map((key) => ({
      // 他系選修是「最多採認」的上限，不是要修滿的門檻
      key, label: labels[key], required: rules.caps[key], counted: used[key], inProgress: inProgress[key], remaining: key === 'external' ? 0 : remaining(key),
      ...(key === 'elective' && ownElective ? { ownElective } : {}),
      ...(key === 'core' && coreDomains.size < 2 ? {
        pendingRequirement: (['core_arts', 'core_civic'] as const).filter((domain) => !coreDomains.has(domain)).map((domain) => labels[domain]).join('、'),
      } : {}),
      items: items[key].sort((a, b) => a.term.localeCompare(b.term) || Number(a.overflow) - Number(b.overflow)),
    }))

  const missingRequired = [...rules.dept.values()]
    .filter((course) => course.category === 'required' && !isDone(normalizeName(course.name)))
    .map(({ name, credits, gradeYear, semester }) => ({ name, credits, gradeYear: gradeYear ?? '', semester: semester ?? '' }))

  // 沒有新舊課名對照表：缺的必修若跟已修的非必修課名稱互相包含（編號相同），列出來請使用者自己確認
  // ponytail: 名稱包含比對，抓不到完全改名的課；有對照表再換掉
  const split = (name: string) => { const n = normalizeName(name); const m = /\(\d+\)$/.exec(n); return [m ? n.slice(0, m.index) : n, m?.[0] ?? ''] }
  const possibleMatches = missingRequired.flatMap((missing) => {
    const [base, suffix] = split(missing.name)
    return ordered.filter(({ course, rule }) => {
      if (rule?.target === 'required') return false
      const [takenBase, takenSuffix] = split(course.name)
      return takenSuffix === suffix && takenBase !== base && (takenBase.includes(base) || base.includes(takenBase))
    }).map(({ course }) => ({ required: missing.name, taken: course.name, term: course.term, credits: course.credits }))
  })

  // external 已含在 elective 裡、honors_advanced 只是進度，不重複加總
  const sum = (values: Record<AuditBucketKey, number>) => Object.entries(values).reduce((total, [key, value]) => key === 'external' || key === 'honors_advanced' ? total : total + value, 0)
  return {
    includeCurrent,
    graduation: { required: rules.graduationCredits, counted: round2(sum(used) - waived), inProgress: round2(sum(inProgress) - waivedInProgress) },
    buckets, missingRequired, possibleMatches, overflow, unclassified, domains,
    multiDomains: { taken: [...multiDomains], needed: domainsNeeded },
    suggestions,
    notes: rules.notes,
  }
}

export function loadRules(db: DatabaseSync, profile: StudentProfile): Rules {
  const curriculum = db.prepare(`SELECT d.name, c.graduation_credits g, c.required_credits r, c.elective_credits e, c.general_education_credits ge
    FROM curricula c JOIN departments d ON d.id=c.department_id
    WHERE c.department_id=? AND c.applicable_entry_year=? AND c.graduation_credits IS NOT NULL LIMIT 1`).get(profile.departmentId, profile.entryYear)
  if (!curriculum) throw new AuditError(`規則庫沒有這個系所 ${profile.entryYear} 學年度入學的畢業學分規則。`)

  const general = new Map<string, { credits: number | null; description: string }>()
  for (const row of db.prepare('SELECT requirement_type t, required_credits c, description d FROM general_requirements WHERE academic_year=?').all(profile.entryYear)) {
    if (!general.has(String(row.t))) general.set(String(row.t), { credits: row.c as number | null, description: String(row.d) })
  }
  const geCap = (type: string) => {
    const credits = general.get(type)?.credits
    if (typeof credits !== 'number') throw new AuditError(`規則庫缺少 ${profile.entryYear} 學年度的通識規則（${type}）。`)
    return credits
  }

  const programRows = db.prepare(`SELECT requirement_type t, required_credits c, threshold_value v, description d, applicable_entry_year yr
    FROM program_requirements WHERE department_id=? AND (applicable_entry_year=? OR applicable_entry_year IS NULL)
    ORDER BY applicable_entry_year DESC, id`).all(profile.departmentId, profile.entryYear)
  const yearRules = new Set(programRows.filter((row) => row.yr === profile.entryYear).map((row) => row.t))
  const program = programRows.filter((row) => row.yr !== null || !yearRules.has(row.t))
  const programValue = (type: string) => program.find((row) => row.t === type && typeof row.c === 'number')?.c as number | undefined
  const domainNames = program.filter((row) => row.t === 'elective_domain').map((row) => String(row.v))
  const externalMax = programValue('external_elective_max')
  const sharedCore = general.has('core_minimum') && !general.has('core_arts_credits') && !general.has('core_civic_credits')

  const honorsAdvanced = db.prepare(`SELECT r.required_credits c FROM honors_requirements r JOIN honors_programs p ON p.id=r.honors_program_id
    WHERE p.academic_year=? AND r.requirement_type='advanced_professional'`).get(profile.entryYear)?.c

  const caps: Record<AuditBucketKey, number> = {
    required: Number(curriculum.r), elective: Number(curriculum.e),
    // ponytail: 規則庫沒寫他系上限的系所，暫時不限制
    external: externalMax ?? Number(curriculum.e),
    english: geCap('english'), core_arts: sharedCore ? 0 : geCap('core_arts_credits'),
    core_civic: sharedCore ? 0 : geCap('core_civic_credits'), core: sharedCore ? geCap('core') : 0,
    whole_person: general.has('whole_person') ? geCap('whole_person') : 0, multi: geCap('multi'),
    honors_advanced: profile.honors ? Number(honorsAdvanced ?? 0) : 0,
    free: 0,
  }
  const generalCredits = caps.english + caps.core_arts + caps.core_civic + caps.core + caps.whole_person + caps.multi
  const curriculumGeneralCredits = Number(curriculum.ge)
  // 有些系所的科目表已扣除抵免，不能把這個差額另分到自由學分。
  const generalCreditsForAllocation = program.some(({ t }) => t === 'general_course_waiver')
    ? Math.max(curriculumGeneralCredits, generalCredits) : curriculumGeneralCredits
  caps.free = Math.max(0, Number(curriculum.g) - caps.required - caps.elective - generalCreditsForAllocation)

  const toMap = (rows: Record<string, unknown>[]) => {
    const map = new Map<string, CatalogCourse>()
    for (const row of rows) {
      const key = normalizeName(String(row.name))
      if (!map.has(key)) map.set(key, { name: String(row.name), credits: Number(row.credits ?? 0), category: String(row.category) })
    }
    return map
  }

  // 同一門課在科目表可能出現在多個領域，合併成一筆並收集所有領域
  const dept = new Map<string, CatalogCourse>()
  for (const row of db.prepare(`SELECT c.name, COALESCE(o.credits, c.credits) credits, o.requirement, o.category, o.grade_year, o.semester
    FROM course_offerings o JOIN courses c ON c.id=o.course_id
    WHERE o.department_id=? AND o.applicable_entry_year=? AND o.requirement IN ('required','elective')
    ORDER BY o.grade_year, o.semester`).all(profile.departmentId, profile.entryYear)) {
    const key = normalizeName(String(row.name))
    const entry = dept.get(key) ?? { name: String(row.name), credits: Number(row.credits ?? 0), category: String(row.requirement), gradeYear: row.grade_year ? String(row.grade_year) : undefined, semester: row.semester ? String(row.semester) : undefined, domains: [] }
    if (row.requirement === 'required') entry.category = 'required'
    const category = String(row.category ?? '')
    if (category.includes('學院共構')) entry.external = true
    for (const domain of domainNames) if (category.includes(domain) && !entry.domains!.includes(domain)) entry.domains!.push(domain)
    dept.set(key, entry)
  }

  const otherDept = new Set(db.prepare('SELECT DISTINCT c.name FROM course_offerings o JOIN courses c ON c.id=o.course_id WHERE o.department_id IS NOT NULL AND o.department_id != ?')
    .all(profile.departmentId).map((row) => normalizeName(String(row.name))))

  const handledGeneral = new Set(['english', 'core', 'core_arts_credits', 'core_civic_credits', 'whole_person', 'multi', 'multi_minimum', 'multi_semester_limit',
    'computing_required_medical', 'computing_required_health', 'honors_core_substitution', 'honors_multi_substitution', 'honors_english_substitution'])
  const handledProgram = new Set(['elective_domain', 'elective_domain_min_count', 'elective_domain_min_credits', 'external_elective_max', 'own_elective_min', 'general_course_waiver'])

  return {
    departmentName: String(curriculum.name),
    graduationCredits: Number(curriculum.g),
    caps, dept, otherDept,
    externalLimited: externalMax !== undefined,
    ownElectiveMin: programValue('own_elective_min'),
    general: toMap(db.prepare("SELECT name, credits, category FROM courses WHERE provider_unit_type='general_center' ORDER BY name").all()),
    honors: toMap(db.prepare("SELECT name, credits, category FROM courses WHERE provider_unit_type='honors' ORDER BY name").all()),
    domainRule: domainNames.length ? {
      domains: domainNames,
      minCount: programValue('elective_domain_min_count') ?? 1,
      minCredits: programValue('elective_domain_min_credits') ?? 0,
    } : null,
    honorsEnabled: profile.honors,
    multiDomainsNeeded: general.get('multi_minimum')?.credits ?? undefined,
    waivers: program.filter((row) => row.t === 'general_course_waiver' && String(row.v).includes('→')).map((row) => {
      const [from, to] = String(row.v).split('→')
      return { from, to, credits: Number(row.c ?? 0) }
    }),
    notes: [...new Set([
      ...[...general].filter(([type]) => !handledGeneral.has(type)).map(([, rule]) => rule.description),
      ...program.filter((row) => row.c === null && !handledProgram.has(String(row.t))).map((row) => String(row.d)),
    ])],
  }
}

export function runAudit(user: SavedStudent, includeCurrent: boolean, overrides: Record<string, string> = {}, planned: AuditCourse[] = []): AuditResult {
  const student = openStudentDb()
  try {
    return auditSavedStudent(student, user, includeCurrent, overrides, planned)
  } finally {
    student.close()
  }
}

export function auditSavedStudent(
  student: DatabaseSync, user: SavedStudent, includeCurrent = false,
  overrides: Record<string, string> = {}, planned: AuditCourse[] = [],
): AuditResult {
  if (!user.gradesAvailable) throw new AuditError('還沒有成績資料，請在重新同步頁更新校方紀錄。')
  const { entryYear, departmentId, honors, importId } = user
  const profile: StudentProfile = { entryYear, departmentId, honors }
  // 未核准的抵免不是「未通過」，直接略過；開課序號從修課清單對回來，給課程詳細資料用
  const grades = student.prepare(`SELECT g.term, g.code, g.course_name, g.credits, g.passed, g.note,
    (SELECT section_id FROM imported_courses c WHERE c.import_id=g.import_id AND c.term=g.term AND c.code=g.code LIMIT 1) section_id
    FROM imported_grades g WHERE g.import_id=? AND NOT (g.note='抵免' AND g.passed=0)`).all(importId)
  const latestGraded = grades.map((row) => String(row.term)).sort().at(-1) ?? ''
  // 成績還沒出來、且晚於最後一個有成績學期的課，視為當期修課中
  const current = student.prepare('SELECT term, code, course_name, credits, section_id FROM imported_courses WHERE import_id=? AND term > ?').all(importId, latestGraded)

  const courses: AuditCourse[] = [
    ...grades.map((row) => ({
      term: String(row.term), code: String(row.code), name: String(row.course_name), credits: Number(row.credits),
      status: row.passed ? 'passed' as const : 'failed' as const, transfer: row.note === '抵免', sectionId: String(row.section_id ?? ''),
    })),
    ...current.map((row) => ({ term: String(row.term), code: String(row.code), name: String(row.course_name), credits: Number(row.credits), status: 'in_progress' as const, sectionId: String(row.section_id ?? '') })),
  ]

  // 選課模擬：規劃中的課當成修課中一起算；已通過或修課中的同名課不重複算
  const settled = new Set(courses.filter((course) => course.status !== 'failed').map((course) => normalizeName(course.name)))
  courses.push(...planned.filter((course) => !settled.has(normalizeName(course.name))))

  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    const rules = loadRules(db, profile)
    return {
      // 開課單位簡稱（如「化材系」）：取自己修課紀錄裡最常見的開課單位，給選課頁比對本系開的課
      profile: { ...profile, departmentName: rules.departmentName, departmentShort: String(student.prepare(
        "SELECT provider FROM imported_courses WHERE import_id=? AND provider != '' GROUP BY provider ORDER BY count(*) DESC LIMIT 1").get(importId)?.provider ?? '') },
      currentTerm: current.length ? String(current[0].term) : null,
      failed: courses.filter((course) => course.status === 'failed'),
      ...buildAudit(rules, courses, includeCurrent, overrides),
    }
  } finally {
    db.close()
  }
}
