import { randomBytes } from 'node:crypto'
import type { IncomingMessage, ServerResponse } from 'node:http'
import { mkdirSync, rmSync } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'
import { DatabaseSync } from 'node:sqlite'
import { chromium, type BrowserContext } from 'playwright'
import { AuditError, currentStudent, privateDir, runAudit } from './audit.ts'
import { CourseError, sectionById, sectionsByName, termCourses } from './course.ts'
import { collectHistory, HistoryError, parseStudentDetails, parseStudentName, readGrades, readHistory, termFromLabel } from './cgu-history.ts'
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

function saveImport(id: string, records: CourseRecord[], profile: StudentProfile | null, grades: GradeRecord[] = [], studentName = '') {
  const directory = process.env.CGU_PRIVATE_DIR || join(homedir(), '.cgu-course-selector')
  mkdirSync(directory, { recursive: true, mode: 0o700 })
  const db = new DatabaseSync(join(directory, 'student-records.sqlite'))
  try {
    db.exec(`
      CREATE TABLE IF NOT EXISTS student_imports (
        id TEXT PRIMARY KEY, imported_at TEXT NOT NULL, entry_year INTEGER,
        department_id INTEGER, honors INTEGER
      );
      CREATE TABLE IF NOT EXISTS imported_courses (
        import_id TEXT NOT NULL REFERENCES student_imports(id), row_index INTEGER NOT NULL,
        term TEXT NOT NULL, course_name TEXT NOT NULL, credits REAL NOT NULL,
        grade TEXT NOT NULL, section_id TEXT NOT NULL DEFAULT '', code TEXT NOT NULL DEFAULT '',
        provider TEXT NOT NULL DEFAULT '', instructor TEXT NOT NULL DEFAULT '',
        class_time TEXT NOT NULL DEFAULT '', enrollment_status TEXT NOT NULL DEFAULT '',
        PRIMARY KEY (import_id, row_index)
      );
      CREATE TABLE IF NOT EXISTS imported_grades (
        import_id TEXT NOT NULL REFERENCES student_imports(id), row_index INTEGER NOT NULL,
        term TEXT NOT NULL, code TEXT NOT NULL, course_name TEXT NOT NULL, score TEXT NOT NULL,
        passed INTEGER NOT NULL, credits REAL NOT NULL, note TEXT NOT NULL DEFAULT '',
        PRIMARY KEY (import_id, row_index)
      );
    `)
    db.exec('BEGIN IMMEDIATE')
    const columns = db.prepare('PRAGMA table_info(imported_courses)').all()
    for (const name of ['section_id', 'code', 'provider', 'instructor', 'class_time', 'enrollment_status']) {
      if (!columns.some((column) => column.name === name)) {
        db.exec(`ALTER TABLE imported_courses ADD COLUMN ${name} TEXT NOT NULL DEFAULT ''`)
      }
    }
    if (!db.prepare('PRAGMA table_info(student_imports)').all().some((column) => column.name === 'student_name')) {
      db.exec("ALTER TABLE student_imports ADD COLUMN student_name TEXT NOT NULL DEFAULT ''")
    }
    db.prepare(`INSERT INTO student_imports (id, imported_at, entry_year, department_id, honors, student_name) VALUES (?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET entry_year=excluded.entry_year,
        department_id=excluded.department_id, honors=excluded.honors,
        student_name=CASE WHEN excluded.student_name != '' THEN excluded.student_name ELSE student_name END`)
      .run(id, new Date().toISOString(), profile?.entryYear ?? null, profile?.departmentId ?? null, profile ? Number(profile.honors) : null, studentName)
    const insert = db.prepare(`INSERT INTO imported_courses (
      import_id, row_index, term, course_name, credits, grade, section_id, code, provider, instructor, class_time, enrollment_status
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT(import_id, row_index) DO NOTHING`)
    records.forEach((row, index) => insert.run(
      id, index, row.term, row.courseName, row.credits, row.grade, row.sectionId, row.code,
      row.provider, row.instructor, row.time, row.enrollmentStatus,
    ))
    const insertGrade = db.prepare(`INSERT INTO imported_grades (
      import_id, row_index, term, code, course_name, score, passed, credits, note
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT(import_id, row_index) DO NOTHING`)
    grades.forEach((row, index) => insertGrade.run(
      id, index, row.term, row.code, row.courseName, row.score, Number(row.passed), row.credits, row.note,
    ))
    db.exec('COMMIT')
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
}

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
      const profilePath = process.env.CGU_BROWSER_PROFILE || join(homedir(), '.cgu-course-selector', 'browser-profile')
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
            const suggestedProfile = parseStudentDetails(studentLabels, readOptions())
            const studentName = parseStudentName(studentLabels)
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
            let grades: GradeRecord[] = []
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
            saveImport(session.id, uniqueRecords, null, grades, studentName)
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

    if (request.method === 'GET' && request.url === '/api/me') return json(response, currentStudent())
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
        return json(response, runAudit(params.get('current') === '1', overrides, planned))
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
      sessions.clear()
      // 換使用者：刪除這台電腦上的修課紀錄與 iCGU 登入狀態，下一位要重新登入
      for (const file of ['student-records.sqlite', 'student-records.sqlite-wal', 'student-records.sqlite-shm']) {
        rmSync(join(privateDir(), file), { force: true })
      }
      rmSync(process.env.CGU_BROWSER_PROFILE || join(privateDir(), 'browser-profile'), { recursive: true, force: true })
      response.setHeader('Set-Cookie', 'cgu_import=; HttpOnly; SameSite=Strict; Path=/api/auth; Max-Age=0')
      return json(response, { ok: true })
    }

    if (request.method === 'POST' && request.url === '/api/auth/cancel' && session === active && session) {
      session.state = idle
      await close(session)
      return json(response, session.state)
    }

    if (request.method === 'POST' && request.url === '/api/auth/profile' && session?.state.status === 'complete') {
      const { entryYear, departmentId, honors } = (await readPayload(request)) ?? {}
      const options = readOptions()
      if (typeof entryYear !== 'number' || !options.years.includes(entryYear) ||
          typeof departmentId !== 'number' || !options.departments.some(({ id }) => id === departmentId) ||
          typeof honors !== 'boolean') return json(response, { error: '請選擇有效的入學年度、系所與榮譽學程狀態。' }, 400)
      const profile: StudentProfile = { entryYear, departmentId, honors }
      saveImport(session.id, session.state.records, profile)
      session.state = { ...session.state, profile, message: '已儲存學籍條件。' }
      return json(response, session.state)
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
