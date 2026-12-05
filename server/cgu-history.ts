import type { Locator, Page } from 'playwright'
import type { GradeRecord, StudentProfile } from '../src/sync-types.ts'

export class HistoryError extends Error {}

// iCGU 成績頁 (/stugrade) 載入時呼叫的 API，一次回傳所有學期成績。
export function parseGradeRows(value: unknown): GradeRecord[] {
  if (!Array.isArray(value)) throw new HistoryError('成績資料格式不符，請重新同步。')
  return value.map((row) => {
    const term = `${row?.ACADMICYEAR}-${row?.ACADMICTERM}`
    // 不及格的課 CREDIT 是 "--"（實得 0 學分），改用課程學分 COURSECREDITS
    const credits = Number.isFinite(Number(row?.CREDIT)) ? Number(row.CREDIT) : Number(row?.COURSECREDITS)
    if (!termFromLabel(term) || typeof row.CALL_ID !== 'string' || !row.CALL_ID.trim() || !Number.isFinite(credits)) {
      throw new HistoryError('成績資料格式不符，請重新同步。')
    }
    return {
      term,
      code: row.CALL_ID.trim(),
      courseName: String(row.CCOURSENAME ?? '').trim(),
      score: String(row.SCORE ?? '').trim(),
      // 實站：及格 PASS="1"、不及格 PASS="0"
      passed: String(row.PASS) === '1',
      credits,
      note: String(row.FOOTNOTES ?? '').trim(),
    }
  })
}

// 成績頁「抵免學分核准結果」：APPROVED 是核准採計的學分數，0 代表未核准
export function parseTransferRows(value: unknown): GradeRecord[] {
  if (!Array.isArray(value)) throw new HistoryError('抵免資料格式不符，請重新同步。')
  return value.map((row) => {
    const term = `${row?.ACADMICYEAR}-${row?.ACADMICTERM}`
    const approved = Number(row?.APPROVED)
    if (!termFromLabel(term) || typeof row.CALL_ID !== 'string' || !row.CALL_ID.trim() || !Number.isFinite(approved)) {
      throw new HistoryError('抵免資料格式不符，請重新同步。')
    }
    return {
      term, code: row.CALL_ID.trim(), courseName: String(row.CCOURSENAME ?? '').trim(),
      score: '抵免', passed: approved > 0, credits: approved, note: '抵免',
    }
  })
}

export async function readGrades(page: Page): Promise<GradeRecord[]> {
  const waitFor = (name: string) => page.waitForResponse((item) => new URL(item.url()).pathname.endsWith(`/api/Course/${name}`), { timeout: 30_000 })
  const grades = waitFor('GetStudentGrade')
  const transfers = waitFor('GetStudentUnderStudies')
  await page.goto('https://catalog.cgu.edu.tw/stugrade', { waitUntil: 'domcontentloaded', timeout: 30_000 })
  const [gradeResult, transferResult] = await Promise.all([grades, transfers])
  if (!gradeResult.ok() || !transferResult.ok()) throw new HistoryError('無法讀取成績資料。')
  return [...parseGradeRows(await gradeResult.json()), ...parseTransferRows(await transferResult.json())]
}

const termPattern = /^\s*(\d{3})\s*[-–/／]\s*([123])\s*$/

export function termFromLabel(label: string): string | null {
  const match = termPattern.exec(label)
  return match ? `${match[1]}-${match[2]}` : null
}

export function isTermInRange(term: string, entryYear?: number): boolean {
  return entryYear === undefined || Number(term.slice(0, 3)) >= entryYear
}

const departmentAliases: Readonly<Record<string, string>> = {
  資工系: '資訊工程學系',
  資管系: '資訊管理學系',
  工商系: '工商管理學系',
  醫放系: '醫學影像暨放射科學系',
  電機系: '電機工程學系',
  電子系: '電子工程學系',
  機械系: '機械工程學系',
  化材系: '化工與材料工程學系',
}

// 校方學籍欄格式：「資工系12級甲班 B1200000 姓名」
function studentLabel(labels: string[]) {
  const matches = new Set(labels.map((label) => label.normalize('NFKC').replace(/\s+/g, ' ').trim()).filter((label) =>
    /^[^\d\s]+\s*\d{2,3}級\s*\S*班\s+[A-Z]\d{7,9}\s+\S/i.test(label)))
  return matches.size === 1 ? [...matches][0] : null
}

export function parseStudentName(labels: string[]): string {
  const label = studentLabel(labels)
  return label ? /\s[A-Z]\d{7,9}\s+(.+)$/i.exec(label)?.[1] ?? '' : ''
}

export function parseStudentNumber(labels: string[]): string {
  return studentLabel(labels)?.match(/\s([A-Z]\d{7,9})\s/i)?.[1].toUpperCase() ?? ''
}

type StudentIdentityOptions = { departments: { id: number; name: string }[]; years: number[] }

export function parseStudentDetails(labels: string[], options: StudentIdentityOptions): Partial<Pick<StudentProfile, 'entryYear' | 'departmentId'>> {
  const label = studentLabel(labels)
  if (!label) return {}
  const match = /^([^\d\s]+)\s*(\d{2,3})級/.exec(label)
  if (!match) return {}

  const [, department, cohort] = match
  const entryYear = cohort.length === 2 ? 100 + Number(cohort) : Number(cohort)
  const name = departmentAliases[department] ?? department
  const matchingDepartments = options.departments.filter((item) =>
    item.name === name || item.name.replace(/學系$/, '系') === name)
  return {
    ...(options.years.includes(entryYear) ? { entryYear } : {}),
    ...(matchingDepartments.length === 1 ? { departmentId: matchingDepartments[0].id } : {}),
  }
}

export function readStudentIdentity(labels: string[], options: StudentIdentityOptions, allowIncompleteProfile: boolean) {
  const number = parseStudentNumber(labels)
  if (!number) return null
  const profile = parseStudentDetails(labels, options)
  if (!allowIncompleteProfile && (profile.departmentId === undefined || profile.entryYear === undefined)) return null
  return { number, name: parseStudentName(labels), profile }
}

type History = { term: string; rows: string[][] }
type TermChoice = { term: string; value: string }

const noRecords = /^(?:查無(?:修課)?(?:資料|紀錄|記錄)|(?:目前)?(?:尚)?無(?:任何)?(?:修課)?(?:資料|紀錄|記錄)|(?:目前)?沒有(?:修課)?(?:資料|紀錄|記錄)|no (?:data|records)(?: (?:available|found|to display))?)[。！.]?$/i

async function termControl(page: Page): Promise<Locator | null> {
  const named = page.getByRole('combobox', { name: '開課學期' })
  if (await named.count() === 1 && await named.isVisible()) return named

  const controls = page.locator('select:visible, [role="combobox"]:visible, [aria-haspopup="listbox"]:visible')
  for (const control of await controls.all()) {
    const label = await control.evaluate((element) => element instanceof HTMLSelectElement
      ? element.selectedOptions[0]?.textContent ?? ''
      : element.textContent ?? '')
    if (termFromLabel(label)) return control
  }
  return null
}

function catalogPage(page: Page) {
  const url = new URL(page.url())
  return url.origin === 'https://catalog.cgu.edu.tw' && url.pathname.replace(/\/$/, '') === '/stucourse'
}

export async function readHistory(page: Page): Promise<History | null> {
  if (!catalogPage(page)) return null
  const control = await termControl(page)
  if (!control) return null
  const term = termFromLabel(await control.evaluate((element) => element instanceof HTMLSelectElement
    ? element.selectedOptions[0]?.textContent ?? ''
    : element.textContent ?? ''))
  if (!term) return null

  const busy = page.getByRole('progressbar').or(page.locator('[aria-busy="true"]:visible'))
  if (await busy.first().isVisible()) return null

  const table = page.locator('table:visible').filter({ hasText: '開課序號' }).filter({ hasText: '科目代號' })
  if (await table.count() === 1) {
    const rows = await table.locator('tr:visible').evaluateAll((items) => items.map((row) =>
      Array.from(row.querySelectorAll('th, td'), (cell) => cell.textContent?.trim() ?? ''),
    ))
    const header = rows.findIndex((row) => row.includes('開課序號') && row.includes('科目代號'))
    if (header >= 0) {
      const data = rows.slice(header + 1).filter((row) => row.some(Boolean))
      if (!data.length || data.every((row) => noRecords.test(row.join(' ').trim()))) return { term, rows: [] }
      if (data.some((row) => row.length >= 6 && row[0])) return { term, rows }
    }
  }

  const empty = page.getByText(noRecords).first()
  return await empty.isVisible() ? { term, rows: [] } : null
}

async function getChoices(page: Page, control: Locator): Promise<TermChoice[]> {
  const native = await control.evaluate((element) => element instanceof HTMLSelectElement
    ? Array.from(element.options).filter((option) => !option.disabled).map((option) => ({ value: option.value, label: option.textContent ?? '' }))
    : null)
  const options = page.getByRole('option').filter({ hasText: termPattern })
  let labels = native
  if (labels === null) {
    await control.click()
    try {
      await options.first().waitFor({ state: 'visible', timeout: 5_000 })
      labels = (await options.allTextContents()).map((label) => ({ value: label.trim(), label }))
    } finally {
      await page.keyboard.press('Escape')
    }
  }
  return labels.flatMap(({ value, label }) => {
    const term = termFromLabel(label)
    return term ? [{ term, value }] : []
  })
}

async function selectTerm(page: Page, control: Locator, choice: TermChoice) {
  if (await control.evaluate((element) => element instanceof HTMLSelectElement)) {
    await control.selectOption(choice.value, { timeout: 5_000 })
  } else {
    await control.click()
    await page.getByRole('option', { name: choice.value, exact: true }).click({ timeout: 5_000 })
  }
}

export async function collectHistory(
  page: Page, onTerm: (term: string, index: number, total: number) => void, entryYear?: number,
): Promise<History[]> {
  const control = await termControl(page)
  let previous = await readHistory(page)
  if (!control || !previous) throw new HistoryError('找不到修課清單或開課學期選單。')
  const allChoices = [...new Map((await getChoices(page, control)).map((choice) => [choice.term, choice])).values()]
  if (!allChoices.some(({ term }) => term === previous?.term)) throw new HistoryError('無法確認完整的開課學期清單。')
  const choices = allChoices.filter(({ term }) => isTermInRange(term, entryYear))
  if (!choices.length) throw new HistoryError('選單中找不到這個入學年度之後的學期。')

  const records: History[] = []
  for (const [index, choice] of choices.entries()) {
    onTerm(choice.term, index + 1, choices.length)
    // 初始學期若讀到空表，可能是課程 API 還沒回來，改走下面的等待流程確認
    if (choice.term === previous.term && previous.rows.length) {
      records.push(previous)
      continue
    }

    const signature = JSON.stringify(previous.rows)
    const pending = new Set<import('playwright').Request>()
    const trackRequest = (request: import('playwright').Request) => {
      if (['xhr', 'fetch'].includes(request.resourceType())) pending.add(request)
    }
    const finishRequest = (request: import('playwright').Request) => { pending.delete(request) }
    page.on('request', trackRequest)
    page.on('requestfinished', finishRequest)
    page.on('requestfailed', finishRequest)
    const deadline = Date.now() + 15_000
    let next: History | null = null
    let emptySince: number | null = null
    try {
      await selectTerm(page, control, choice)
      while (Date.now() < deadline && !page.isClosed()) {
        const current = await readHistory(page)
        if (current?.term === choice.term && pending.size === 0) {
          if (current.rows.length > 0 && JSON.stringify(current.rows) !== signature) {
            next = current
            break
          }
          if (current.rows.length === 0) {
            emptySince ??= Date.now()
            if (Date.now() - emptySince >= 1_000) {
              next = current
              break
            }
          } else {
            emptySince = null
          }
        } else {
          emptySince = null
        }
        await new Promise((resolve) => setTimeout(resolve, 200))
      }
    } finally {
      page.off('request', trackRequest)
      page.off('requestfinished', finishRequest)
      page.off('requestfailed', finishRequest)
    }
    if (!next) throw new HistoryError(`無法確認 ${choice.term} 學期的修課清單已更新（已確認 ${records.length}/${choices.length} 個學期）。請重新同步。`)
    records.push(next)
    previous = next
  }
  return records
}
