import { randomBytes } from 'node:crypto'
import type { IncomingMessage, ServerResponse } from 'node:http'
import { mkdirSync, rmSync } from 'node:fs'
import { DatabaseSync } from 'node:sqlite'
import { chromium, type BrowserContext } from 'playwright'
import { AuditError, auditSavedStudent, runAudit } from './audit.ts'
import { browserProfile, canRestoreStudent, endStudentSession, restoreStudent, resumeStudent, saveStudentImport, studentByNumber, studentByToken } from './student-store.ts'
import { CourseError, sectionById, sectionsByName, termCourses } from './course.ts'
import { collectHistory, HistoryError, parseStudentDetails, parseStudentName, parseStudentNumber, readGrades, readHistory, termFromLabel } from './cgu-history.ts'
import type { AuditCourse, CourseRecord, GradeRecord, StudentProfile, SyncState } from '../src/sync-types.ts'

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

function readOptions() {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    return {
      departments: db.prepare('SELECT id, name FROM departments ORDER BY name').all() as { id: number; name: string }[],
      years: db.prepare('SELECT DISTINCT applicable_entry_year AS year FROM curricula WHERE applicable_entry_year IS NOT NULL ORDER BY year DESC').all().map((row) => Number(row.year)),
    }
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
  refresh: boolean
  studentNumber?: string
  studentName?: string
  grades?: GradeRecord[] | null
  savedUserId?: string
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
      await page.goto(historyUrl, { waitUntil: 'domcontentloaded', timeout: 30_000 })
      const deadline = Date.now() + 180_000
      while (Date.now() < deadline && active === session) {
        for (const tab of context.pages()) {
          const url = new URL(tab.url())
          if (url.origin !== 'https://catalog.cgu.edu.tw' || url.pathname.replace(/\/$/, '') !== '/stucourse') continue
          if (await readHistory(tab)) {
            const studentLabels = await tab.locator('.col-lg-6:visible').allTextContents()
            const studentNumber = parseStudentNumber(studentLabels)
            if (!studentNumber) throw new HistoryError('無法從 iCGU 確認帳號學號，請確認修課頁已顯示學籍資料，再重新同步。')
            const saved = studentByNumber(studentNumber)
            if (saved?.gradesAvailable && !session.refresh) {
              session.savedUserId = saved.id
              session.state = { ...idle, status: 'restored', message: '已讀取上次儲存的修課與學分資料。' }
              return
            }
            session.studentNumber = studentNumber
            session.studentName = parseStudentName(studentLabels)
            const suggestedProfile = parseStudentDetails(studentLabels, readOptions())
            const entryYear = session.requestedYear ?? saved?.entryYear ?? suggestedProfile.entryYear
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
              profile: saved ? { entryYear: saved.entryYear, departmentId: saved.departmentId, honors: saved.honors } : null,
              suggestedProfile: { ...suggestedProfile, entryYear },
              importedFromYear: entryYear,
            }
            console.info(`[iCGU] ${session.state.message}`)
            return
          }
        }
        await new Promise((resolve) => setTimeout(resolve, 1_000))
      }
      if (active === session) session.state = { ...idle, status: 'error', message: '在校方視窗完成登入後，請確認修課紀錄表已載入，再試一次。' }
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
      } : { name: '', loggedIn: false, canRestore: canRestoreStudent() })
    }
    if (request.method === 'POST' && request.url === '/api/auth/restore') {
      if (!['127.0.0.1', '::1', '::ffff:127.0.0.1'].includes(request.socket.remoteAddress ?? '')) {
        return json(response, { error: '請從本機恢復既有資料。' }, 403)
      }
      const key = randomBytes(32).toString('hex')
      if (!restoreStudent(key, summarize)) return json(response, { error: '找不到可移轉的本機紀錄，請先登入 iCGU。' }, 404)
      response.setHeader('Set-Cookie', userCookie(key))
      return json(response, { ok: true })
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
        return json(response, section ? await sectionById(section) : await sectionsByName(params.get('name') ?? ''))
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
        // plan：選課模擬的規劃課程 [{ name, code, credits, sectionId }]
        let planned: AuditCourse[] = []
        try {
          const value: unknown = JSON.parse(params.get('plan') ?? '[]')
          if (Array.isArray(value)) planned = value.slice(0, 40).filter((row) => row && typeof row.name === 'string' && Number.isFinite(Number(row.credits)))
            .map((row) => ({ term: '規劃中', code: String(row.code ?? ''), name: String(row.name).slice(0, 60), credits: Number(row.credits), status: 'in_progress' as const, sectionId: String(row.sectionId ?? '') }))
        } catch { /* 格式不對就當沒有規劃 */ }
        return json(response, runAudit(user, params.get('current') === '1', overrides, planned))
      } catch (error) {
        if (error instanceof AuditError) return json(response, { error: error.message }, 409)
        throw error
      }
    }
    if (request.method === 'GET' && request.url === '/api/auth/options') return json(response, readOptions())
    if (request.method === 'GET' && request.url === '/api/auth/status') {
      if (session?.savedUserId && token) {
        const key = randomBytes(32).toString('hex')
        if (!resumeStudent(session.savedUserId, key)) return json(response, { error: '找不到上次儲存的資料。' }, 409)
        if (userToken) endStudentSession(userToken)
        response.setHeader('Set-Cookie', userCookie(key))
        sessions.delete(token)
      }
      return json(response, session?.state ?? idle)
    }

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
        refresh: payload.refresh === true,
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
      if (typeof entryYear !== 'number' || !options.years.includes(entryYear) ||
          typeof departmentId !== 'number' || !options.departments.some(({ id }) => id === departmentId) ||
          typeof honors !== 'boolean') return json(response, { error: '請選擇有效的入學年度、系所與榮譽學程狀態。' }, 400)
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
