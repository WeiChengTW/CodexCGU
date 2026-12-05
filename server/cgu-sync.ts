import { randomBytes } from 'node:crypto'
import type { IncomingMessage, ServerResponse } from 'node:http'
import { mkdirSync, rmSync } from 'node:fs'
import { DatabaseSync } from 'node:sqlite'
import { chromium, type BrowserContext, type Page } from 'playwright'
import { AuditError, auditSavedStudent, runAudit } from './audit.ts'
import { browserProfile, endStudentSession, saveStudentImport, studentByNumber, studentByToken } from './student-store.ts'
import { CourseError, sectionById, sectionsByName, termCourses } from './course.ts'
import { collectHistory, HistoryError, readStudentIdentity, readGrades, readHistory, termFromLabel } from './cgu-history.ts'
import type { AuditCourse, CourseRecord, GradeRecord, ProfileOptions, StudentProfile, SyncState } from '../src/sync-types.ts'

const historyUrl = 'https://catalog.cgu.edu.tw/stucourse'

export function parseCourseRows(rows: string[][], fallbackTerm = ''): CourseRecord[] {
  const normalized = rows.map((row) => row.map((value) => value.replace(/\s+/g, ' ').trim()))
  const headerIndex = normalized.findIndex((row) => row.some((cell) => /課程名稱/.test(cell)) && row.some((cell) => /學分/.test(cell)))
  if (headerIndex < 0 || !normalized[headerIndex].some((cell) => /開課序號|科目代號|上課時間/.test(cell))) return parseLegacyCourseRows(normalized)
  const term = termFromLabel(fallbackTerm)
  if (!term) return []
  const headers = normalized[headerIndex]
  const indexOf = (pattern: RegExp) => headers.findIndex((header) => pattern.test(header))
  const sectionIndex = indexOf(/開課序號/)
  const codeIndex = indexOf(/科目代號/)
  const unitIndex = indexOf(/開課單位/)
  const nameIndex = indexOf(/課程名稱/)
  const instructorIndex = indexOf(/授課教師/)
  const creditsIndex = indexOf(/學分/)
  const timeIndex = indexOf(/上課時間/)
  const statusIndex = indexOf(/狀態/)
  const gradeIndex = indexOf(/^(修課)?成績$/)
  return normalized.slice(headerIndex + 1).flatMap((row) => {
    const courseName = row[nameIndex] ?? ''
    const code = row[codeIndex] ?? ''
    const creditsText = row[creditsIndex] ?? ''
    const credits = /^\d+(?:\.\d+)?$/.test(creditsText) ? Number(creditsText) : NaN
    if (!code || !courseName || !Number.isFinite(credits) || /^(合計|小計|總計)/.test(courseName)) return []
    return [{
      term, sectionId: row[sectionIndex] ?? '', courseName, credits, grade: row[gradeIndex] ?? '',
      code, provider: row[unitIndex] ?? '', instructor: row[instructorIndex] ?? '',
      time: row[timeIndex] ?? '', enrollmentStatus: row[statusIndex] ?? '',
    }]
  })
}

function parseLegacyCourseRows(rows: string[][]): CourseRecord[] {
  return rows.flatMap((row) => {
    const [first = '', second = '', third = '', fourth = ''] = row
    const termAndName = /^(\d{3})\s*[-–/]?\s*([123])(?:\s*[-–]\s*(.+))?$/.exec(first)
    if (!termAndName) return []
    const [, year, semester, combinedName] = termAndName
    const courseName = combinedName ?? second
    const creditsText = combinedName ? second : third
    const grade = combinedName ? third : fourth
    if (!courseName || !/^\d+(?:\.\d+)?$/.test(creditsText)) return []
    return [{ term: `${year}-${semester}`, sectionId: '', courseName, credits: Number(creditsText), grade, code: '', provider: '', instructor: '', time: '', enrollmentStatus: '' }]
  })
}

function readOptions(): ProfileOptions {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    const departments = new Map<number, ProfileOptions['departments'][number]>()
    const years = new Set<number>()
    const rows = db.prepare(`SELECT DISTINCT d.id, d.name, c.applicable_entry_year
      FROM curricula c JOIN departments d ON d.id = c.department_id
      WHERE c.applicable_entry_year IS NOT NULL AND c.graduation_credits IS NOT NULL
      ORDER BY d.name, c.applicable_entry_year DESC`).all()
    for (const row of rows) {
      const id = Number(row.id)
      const year = Number(row.applicable_entry_year)
      const department = departments.get(id) ?? { id, name: String(row.name), years: [] }
      department.years.push(year)
      departments.set(id, department)
      years.add(year)
    }
    return { departments: [...departments.values()], years: [...years].sort((a, b) => b - a) }
  } finally {
    db.close()
  }
}

function json(response: ServerResponse, value: unknown, status = 200) {
  response.writeHead(status, { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' })
  response.end(JSON.stringify(value))
}

async function readPayload(request: IncomingMessage): Promise<Record<string, unknown> | null> {
  let body = ''
  for await (const chunk of request) {
    body += chunk
    if (body.length > 2048) return null
  }
  try {
    const value: unknown = JSON.parse(body)
    return value && typeof value === 'object' && !Array.isArray(value) ? value as Record<string, unknown> : null
  } catch {
    return null
  }
}

type ImportSession = {
  id: string
  state: SyncState
  browser: BrowserContext | null
  expiresAt: number
  requestedYear?: number
  studentNumber?: string
  studentName?: string
  grades?: GradeRecord[] | null
}

function summarize(student: DatabaseSync, user: Parameters<typeof auditSavedStudent>[1]) {
  try {
    const { buckets, graduation } = auditSavedStudent(student, user)
    return { buckets, graduation }
  } catch (error) {
    if (error instanceof AuditError) return null
    throw error
  }
}

const userCookie = (token: string, maxAge = 60 * 60 * 24 * 30) =>
  `cgu_user=${token}; HttpOnly; SameSite=Strict; Path=/api; Max-Age=${maxAge}`

const idle: SyncState = { status: 'idle', message: '', records: [], profile: null }

export function createSyncMiddleware() {
  const sessions = new Map<string, ImportSession>()
  let active: ImportSession | null = null

  const close = async (session: ImportSession) => {
    const browser = session.browser
    session.browser = null
    if (active === session) active = null
    await browser?.close().catch(() => {})
  }

  const run = async (session: ImportSession) => {
    try {
      const profilePath = browserProfile()
      mkdirSync(profilePath, { recursive: true, mode: 0o700 })
      const browser = await chromium.launchPersistentContext(profilePath, {
        channel: 'chrome',
        headless: false,
        viewport: { width: 1440, height: 900 },
      })
      session.browser = browser
      if (active !== session) {
        await close(session)
        return
      }
      const context = browser
      const page = context.pages()[0] ?? await context.newPage()
      let browserClosed = false
      let waitingForIdentity = false
      const tableReadyAt = new WeakMap<Page, number>()
      let options: ReturnType<typeof readOptions> | undefined
      context.once('close', () => { browserClosed = true })
      await page.goto(historyUrl, { waitUntil: 'domcontentloaded', timeout: 30_000 })
      const deadline = Date.now() + 180_000
      while (Date.now() < deadline && active === session && !browserClosed) {
        for (const tab of context.pages()) {
          const url = new URL(tab.url())
          if (url.origin !== 'https://catalog.cgu.edu.tw' || url.pathname.replace(/\/$/, '') !== '/stucourse') {
            tableReadyAt.delete(tab)
            continue
          }
          const historyReady = await readHistory(tab)
          if (!historyReady) {
            tableReadyAt.delete(tab)
            continue
          }
          const readyAt = tableReadyAt.get(tab) ?? Date.now()
          tableReadyAt.set(tab, readyAt)
          const studentLabels = await tab.locator('.col-lg-6:visible').allTextContents()
          options ??= readOptions()
          const identity = readStudentIdentity(studentLabels, options, Date.now() - readyAt >= 15_000)
          if (!identity) {
            waitingForIdentity = true
            session.state = { ...session.state, message: '正在等待 iCGU 顯示系所與入學年度，請保持校方視窗開啟。' }
            continue
          }
          if (active !== session) return
          const saved = studentByNumber(identity.number)
          session.studentNumber = identity.number
          session.studentName = identity.name
          const suggestedProfile = identity.profile
          const entryYear = session.requestedYear ?? suggestedProfile.entryYear
          const history = await collectHistory(tab, (term, index, total) => {
            session.state = { ...session.state, message: `正在讀取 ${term} 學期（${index}/${total}）…` }
            console.info(`[iCGU] 正在讀取第 ${index}/${total} 個學期。`)
          }, entryYear)
          if (active !== session) return
          const records = history.flatMap(({ term, rows }) => {
            const parsed = parseCourseRows(rows, term)
            if (rows.length && !parsed.length) throw new HistoryError(`無法解析 ${term} 學期的修課欄位。請重新同步。`)
            return parsed
          })
          const uniqueRecords = [...new Map(records.map((record) => [
            JSON.stringify([record.term, record.sectionId || record.code, record.courseName]), record,
          ])).values()]
          session.state = { ...session.state, message: '正在讀取成績…' }
          let grades: GradeRecord[] | null = null
          let gradeMessage: string
          try {
            grades = await readGrades(tab)
            const earned = grades.reduce((sum, grade) => sum + (grade.passed ? grade.credits : 0), 0)
            gradeMessage = `${grades.length} 筆成績（已通過 ${earned} 學分）`
          } catch (error) {
            // 成績讀不到時仍保留修課紀錄，避免整次同步白做
            gradeMessage = '成績讀取失敗，可稍後重新同步'
            console.warn(`[iCGU] ${error instanceof Error ? error.message : error}`)
          }
          if (active !== session) return
          if (grades === null && saved?.gradesAvailable) {
            throw new HistoryError('成績更新失敗，上次儲存的學分與修課紀錄仍可使用。')
          }
          session.grades = grades
          session.state = {
            status: 'complete',
            message: `已讀取 ${history.length} 個學期，共匯入 ${uniqueRecords.length} 筆修課紀錄、${gradeMessage}。`,
            records: uniqueRecords,
            profile: null,
            suggestedProfile: { ...suggestedProfile, entryYear },
            importedFromYear: entryYear,
          }
          console.info(`[iCGU] ${session.state.message}`)
          return
        }
        await new Promise((resolve) => setTimeout(resolve, 1_000))
      }
      if (active === session) {
        const message = browserClosed ? '校方登入視窗已關閉，請重新登入。' : waitingForIdentity
          ? '等候 iCGU 學籍資料逾時，請確認修課頁已顯示學號，再試一次。'
          : '在校方視窗完成登入後，請確認修課紀錄表已載入，再試一次。'
        session.state = { ...idle, status: 'error', message }
      }
    } catch (error) {
      const message = error instanceof HistoryError ? error.message : '無法完成修課同步。請確認 Chrome 仍開啟且 iCGU 可連線，再試一次。'
      if (active === session) {
        session.state = { ...idle, status: 'error', message }
        console.warn(`[iCGU] ${message}`)
      }
    } finally {
      await close(session)
    }
  }

  const handle = async (request: IncomingMessage, response: ServerResponse) => {
    const host = request.headers.host ?? ''
    if (!/^(127\.0\.0\.1|localhost|\[::1\])(?::\d+)?$/.test(host)) return json(response, { error: '請從本機開啟同步功能。' }, 403)
    if (request.method === 'POST' && request.headers.origin !== `http://${host}`) return json(response, { error: '來源驗證失敗。' }, 403)
    const token = /(?:^|;\s*)cgu_import=([a-f0-9]{64})(?:;|$)/.exec(request.headers.cookie ?? '')?.[1]
    for (const [key, entry] of sessions) {
      if (entry.expiresAt <= Date.now() && entry !== active) sessions.delete(key)
    }
    const session = token ? sessions.get(token) : undefined

    const userToken = /(?:^|;\s*)cgu_user=([a-f0-9]{64})(?:;|$)/.exec(request.headers.cookie ?? '')?.[1]
    const user = userToken ? studentByToken(userToken) : null

    if (request.method === 'GET' && request.url === '/api/me') {
      return json(response, user ? {
        name: user.name, loggedIn: true, syncedAt: user.syncedAt,
        profile: { entryYear: user.entryYear, departmentId: user.departmentId, honors: user.honors },
      } : { name: '', loggedIn: false })
    }
    if (request.method === 'GET' && request.url === '/api/sections') {
      try {
        return json(response, await termCourses())
      } catch (error) {
        return json(response, { error: error instanceof CourseError ? error.message : '無法連線到校方課程查詢，請稍後再試。' }, 502)
      }
    }
    if (request.method === 'GET' && request.url?.startsWith('/api/course?')) {
      const params = new URL(request.url, 'http://local').searchParams
      try {
        const section = params.get('section')
        return json(response, section ? await sectionById(section) : await sectionsByName(params.get('name') ?? '', {
          codes: params.getAll('code').slice(0, 10), providers: params.getAll('provider').slice(0, 10),
        }))
      } catch (error) {
        return json(response, { error: error instanceof CourseError ? error.message : '無法連線到校方課程查詢，請稍後再試。' }, 502)
      }
    }
    if (request.method === 'GET' && request.url?.startsWith('/api/audit')) {
      if (!user) return json(response, { error: '請先登入以查看學分資料。' }, 401)
      try {
        const params = new URL(request.url, 'http://local').searchParams
        let overrides: Record<string, string> = {}
        try {
          const value: unknown = JSON.parse(params.get('domains') ?? '{}')
          if (value && typeof value === 'object' && !Array.isArray(value)) {
            overrides = Object.fromEntries(Object.entries(value).filter((entry): entry is [string, string] => typeof entry[1] === 'string'))
          }
        } catch { /* 格式錯誤就當作沒有手動指定 */ }
        // 選課模擬需保留開課單位，規則庫有些科目未登錄代號。
        let planned: AuditCourse[] = []
        try {
          const value: unknown = JSON.parse(params.get('plan') ?? '[]')
          if (Array.isArray(value)) planned = value.slice(0, 40).filter((row) => row && typeof row.name === 'string' && Number.isFinite(Number(row.credits)))
            .map((row) => ({ term: '規劃中', code: String(row.code ?? ''), name: String(row.name).slice(0, 60), credits: Number(row.credits), status: 'in_progress' as const, sectionId: String(row.sectionId ?? ''), provider: String(row.provider ?? '') }))
        } catch { /* 格式不對就當沒有規劃 */ }
        return json(response, runAudit(user, params.get('current') === '1', overrides, planned))
      } catch (error) {
        if (error instanceof AuditError) return json(response, { error: error.message }, 409)
        throw error
      }
    }
    if (request.method === 'GET' && request.url === '/api/auth/options') return json(response, readOptions())
    if (request.method === 'GET' && request.url === '/api/auth/status') return json(response, session?.state ?? idle)

    if (request.method === 'POST' && request.url === '/api/auth/start') {
      const payload = await readPayload(request)
      if (!payload) return json(response, { error: '無法讀取同步選項。' }, 400)
      const requestedYear = payload.entryYear
      if (requestedYear !== undefined && (typeof requestedYear !== 'number' || !readOptions().years.includes(requestedYear))) {
        return json(response, { error: '請選擇有效的入學年度。' }, 400)
      }
      if (active) return json(response, { error: '已有同步進行中。' }, 409)
      if (token) sessions.delete(token)
      const key = randomBytes(32).toString('hex')
      const next: ImportSession = {
        id: randomBytes(16).toString('hex'),
        state: { ...idle, status: 'waiting_for_login', message: '請在開啟的 Chrome 視窗登入長庚 iCGU。' },
        browser: null,
        expiresAt: Date.now() + 30 * 60 * 1000,
        requestedYear,
      }
      sessions.set(key, next)
      active = next
      response.setHeader('Set-Cookie', `cgu_import=${key}; HttpOnly; SameSite=Strict; Path=/api/auth; Max-Age=1800`)
      void run(next)
      return json(response, next.state, 202)
    }

    if (request.method === 'POST' && request.url === '/api/auth/logout') {
      if (active) return json(response, { error: '同步進行中，請先取消同步再登出。' }, 409)
      if (!userToken || !user) return json(response, { error: '登入已失效。請重新登入。' }, 401)
      endStudentSession(userToken)
      sessions.clear()
      rmSync(browserProfile(), { recursive: true, force: true })
      response.setHeader('Set-Cookie', [
        userCookie('', 0), 'cgu_import=; HttpOnly; SameSite=Strict; Path=/api/auth; Max-Age=0',
      ])
      return json(response, { ok: true })
    }

    if (request.method === 'POST' && request.url === '/api/auth/cancel' && session === active && session) {
      session.state = idle
      await close(session)
      return json(response, session.state)
    }

    if (request.method === 'POST' && request.url === '/api/auth/profile' && session?.state.status === 'complete') {
      const { entryYear, departmentId, honors } = (await readPayload(request)) ?? {}
      if (!token || sessions.get(token) !== session || session.expiresAt <= Date.now() ||
          !session.studentNumber || session.grades === undefined) return json(response, { error: '同步已失效，請重新開始。' }, 409)
      const options = readOptions()
      const department = options.departments.find(({ id }) => id === departmentId)
      if (typeof entryYear !== 'number' || typeof departmentId !== 'number' || !department ||
          typeof honors !== 'boolean') return json(response, { error: '請選擇有效的入學年度、系所與榮譽學程狀態。' }, 400)
      if (!department.years.includes(entryYear)) {
        return json(response, { error: `規則庫尚無${department.name} ${entryYear} 學年度入學的簡章規則。` }, 400)
      }
      if (session.state.importedFromYear !== undefined && entryYear < session.state.importedFromYear) {
        return json(response, { error: '入學年度早於本次已同步範圍，請先補同步較早學期。' }, 409)
      }
      const profile: StudentProfile = { entryYear, departmentId, honors }
      const key = randomBytes(32).toString('hex')
      const saved = saveStudentImport({
        id: session.id, number: session.studentNumber, name: session.studentName ?? '',
        records: session.state.records, grades: session.grades,
      }, profile, key, summarize)
      if (!saved) return json(response, { error: '成績更新失敗，上次儲存的資料仍可使用。' }, 409)
      if (userToken) endStudentSession(userToken)
      sessions.delete(token)
      response.setHeader('Set-Cookie', userCookie(key))
      return json(response, { ...session.state, profile, message: '已儲存學籍及修課資料。' })
    }

    return json(response, { error: '找不到同步操作。' }, 404)
  }

  return (request: IncomingMessage, response: ServerResponse, next: () => void) => {
    if (!/^\/api\/(auth\/|audit|me$|sections$|course\?)/.test(request.url ?? '')) return next()
    void handle(request, response).catch(() => {
      if (!response.headersSent) json(response, { error: '無法讀寫資料，請確認 SQLite 檔案與目錄權限。' }, 500)
    })
  }
}
