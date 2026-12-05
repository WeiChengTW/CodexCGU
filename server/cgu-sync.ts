import { randomBytes } from 'node:crypto'
import type { IncomingMessage, ServerResponse } from 'node:http'
import { mkdirSync } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'
import { DatabaseSync } from 'node:sqlite'
import { chromium, type BrowserContext } from 'playwright'
import { collectHistory, HistoryError, readHistory, termFromLabel } from './cgu-history.ts'
import type { CourseRecord, StudentProfile, SyncState } from '../src/sync-types.ts'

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

function saveImport(id: string, records: CourseRecord[], profile: StudentProfile | null) {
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
    `)
    db.exec('BEGIN IMMEDIATE')
    const columns = db.prepare('PRAGMA table_info(imported_courses)').all()
    for (const name of ['section_id', 'code', 'provider', 'instructor', 'class_time', 'enrollment_status']) {
      if (!columns.some((column) => column.name === name)) {
        db.exec(`ALTER TABLE imported_courses ADD COLUMN ${name} TEXT NOT NULL DEFAULT ''`)
      }
    }
    db.prepare(`INSERT INTO student_imports VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET entry_year=excluded.entry_year,
        department_id=excluded.department_id, honors=excluded.honors`)
      .run(id, new Date().toISOString(), profile?.entryYear ?? null, profile?.departmentId ?? null, profile ? Number(profile.honors) : null)
    const insert = db.prepare(`INSERT INTO imported_courses (
      import_id, row_index, term, course_name, credits, grade, section_id, code, provider, instructor, class_time, enrollment_status
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT(import_id, row_index) DO NOTHING`)
    records.forEach((row, index) => insert.run(
      id, index, row.term, row.courseName, row.credits, row.grade, row.sectionId, row.code,
      row.provider, row.instructor, row.time, row.enrollmentStatus,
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

async function readProfile(request: IncomingMessage): Promise<StudentProfile | null> {
  let body = ''
  for await (const chunk of request) {
    body += chunk
    if (body.length > 2048) return null
  }
  try {
    const profile = JSON.parse(body) as StudentProfile
    const options = readOptions()
    if (options.years.includes(profile.entryYear) && options.departments.some(({ id }) => id === profile.departmentId) && typeof profile.honors === 'boolean') return profile
  } catch {
    return null
  }
  return null
}

type ImportSession = {
  id: string
  state: SyncState
  browser: BrowserContext | null
  expiresAt: number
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
            const history = await collectHistory(tab, (term, index, total) => {
              session.state = { ...session.state, message: `正在讀取 ${term} 學期（${index}/${total}）…` }
              console.info(`[iCGU] 正在讀取第 ${index}/${total} 個學期。`)
            })
            if (active !== session) return
            const records = history.flatMap(({ term, rows }) => {
              const parsed = parseCourseRows(rows, term)
              if (rows.length && !parsed.length) throw new HistoryError(`無法解析 ${term} 學期的修課欄位。請重新同步。`)
              return parsed
            })
            const uniqueRecords = [...new Map(records.map((record) => [
              JSON.stringify([record.term, record.sectionId || record.code, record.courseName]), record,
            ])).values()]
            saveImport(session.id, uniqueRecords, null)
            session.state = { status: 'complete', message: `已讀取 ${history.length} 個學期，共匯入 ${uniqueRecords.length} 筆修課紀錄。`, records: uniqueRecords, profile: null }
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

    if (request.method === 'GET' && request.url === '/api/auth/options') return json(response, readOptions())
    if (request.method === 'GET' && request.url === '/api/auth/status') return json(response, session?.state ?? idle)

    if (request.method === 'POST' && request.url === '/api/auth/start') {
      if (active) return json(response, { error: '已有同步進行中。' }, 409)
      if (token) sessions.delete(token)
      const key = randomBytes(32).toString('hex')
      const next: ImportSession = {
        id: randomBytes(16).toString('hex'),
        state: { ...idle, status: 'waiting_for_login', message: '請在開啟的 Chrome 視窗登入長庚 iCGU。' },
        browser: null,
        expiresAt: Date.now() + 30 * 60 * 1000,
      }
      sessions.set(key, next)
      active = next
      response.setHeader('Set-Cookie', `cgu_import=${key}; HttpOnly; SameSite=Strict; Path=/api/auth; Max-Age=1800`)
      void run(next)
      return json(response, next.state, 202)
    }

    if (request.method === 'POST' && request.url === '/api/auth/cancel' && session === active && session) {
      session.state = idle
      await close(session)
      return json(response, session.state)
    }

    if (request.method === 'POST' && request.url === '/api/auth/profile' && session?.state.status === 'complete') {
      const profile = await readProfile(request)
      if (!profile) return json(response, { error: '請選擇有效的入學年度、系所與榮譽學程狀態。' }, 400)
      saveImport(session.id, session.state.records, profile)
      session.state = { ...session.state, profile, message: '已儲存學籍條件。' }
      return json(response, session.state)
    }

    return json(response, { error: '找不到同步操作。' }, 404)
  }

  return (request: IncomingMessage, response: ServerResponse, next: () => void) => {
    if (!request.url?.startsWith('/api/auth/')) return next()
    void handle(request, response).catch(() => {
      if (!response.headersSent) json(response, { error: '無法讀寫資料，請確認 SQLite 檔案與目錄權限。' }, 500)
    })
  }
}
