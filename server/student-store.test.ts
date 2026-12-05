import assert from 'node:assert/strict'
import { mkdtempSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { DatabaseSync } from 'node:sqlite'
import { Readable } from 'node:stream'
import type { IncomingMessage, ServerResponse } from 'node:http'
import test, { type TestContext } from 'node:test'
import { createSyncMiddleware } from './cgu-sync.ts'
import { auditSavedStudent } from './audit.ts'
import { saveStudentImport, studentByNumber } from './student-store.ts'

function call(middleware: ReturnType<typeof createSyncMiddleware>, url: string, method = 'GET', cookie = '') {
  return new Promise<{ status: number; body: Record<string, unknown>; cookie: string }>((resolve, reject) => {
    const request = Object.assign(Readable.from([]), {
      url, method, socket: { remoteAddress: '127.0.0.1' },
      headers: { host: '127.0.0.1:5173', origin: 'http://127.0.0.1:5173', cookie },
    }) as unknown as IncomingMessage
    let status = 0
    let setCookie = ''
    const response = {
      headersSent: false,
      writeHead(code: number) { status = code; response.headersSent = true },
      setHeader(name: string, value: string | string[]) {
        if (name.toLowerCase() === 'set-cookie') setCookie = (Array.isArray(value) ? value[0] : value).split(';')[0]
      },
      end(body: string) { resolve({ status, body: JSON.parse(body), cookie: setCookie }) },
    }
    middleware(request, response as unknown as ServerResponse, () => reject(new Error(`Unhandled route: ${url}`)))
  })
}

function temporaryStudentDirectory(t: TestContext) {
  const directory = mkdtempSync(join(tmpdir(), 'cgu-user-test-'))
  const previous = process.env.CGU_PRIVATE_DIR
  const previousBrowser = process.env.CGU_BROWSER_PROFILE
  process.env.CGU_PRIVATE_DIR = directory
  process.env.CGU_BROWSER_PROFILE = join(directory, 'browser-profile')
  t.after(() => {
    if (previous === undefined) delete process.env.CGU_PRIVATE_DIR
    else process.env.CGU_PRIVATE_DIR = previous
    if (previousBrowser === undefined) delete process.env.CGU_BROWSER_PROFILE
    else process.env.CGU_BROWSER_PROFILE = previousBrowser
    rmSync(directory, { recursive: true, force: true })
  })
  return join(directory, 'student-records.sqlite')
}

test('adopts one local import, restores saved credit details after restart and keeps them after logout', async (t) => {
  const path = temporaryStudentDirectory(t)
  const db = new DatabaseSync(path)
  db.exec(`
    CREATE TABLE student_imports (id TEXT PRIMARY KEY, imported_at TEXT, entry_year INTEGER, department_id INTEGER, honors INTEGER, student_name TEXT);
    CREATE TABLE imported_courses (import_id TEXT, row_index INTEGER, term TEXT, course_name TEXT, credits REAL, grade TEXT, code TEXT, section_id TEXT, provider TEXT);
    CREATE TABLE imported_grades (import_id TEXT, row_index INTEGER, term TEXT, code TEXT, course_name TEXT, score TEXT, passed INTEGER, credits REAL, note TEXT);
    INSERT INTO student_imports VALUES ('confirmed', '2026-12-04', 112, 4, 0, '合成學生');
    INSERT INTO student_imports VALUES ('draft', '2026-12-05', NULL, NULL, NULL, '另一位學生');
    INSERT INTO imported_grades VALUES ('confirmed', 0, '112-1', 'TEST101', '離散數學', '90', 1, 3, '');
    INSERT INTO imported_grades VALUES ('draft', 0, '114-1', 'TEST201', '另一門課', '90', 1, 3, '');
  `)
  db.close()

  const middleware = createSyncMiddleware()
  const initial = await call(middleware, '/api/me')
  assert.equal(initial.body.loggedIn, false)
  assert.equal(initial.body.canRestore, true)
  assert.equal((await call(middleware, '/api/audit')).status, 401)
  const restored = await call(middleware, '/api/auth/restore', 'POST')
  assert.equal(restored.status, 200)
  assert.ok(restored.cookie.startsWith('cgu_user='))

  const restarted = createSyncMiddleware()
  assert.equal((await call(restarted, '/api/me', 'GET', restored.cookie)).body.name, '合成學生')
  const audit = await call(restarted, '/api/audit', 'GET', restored.cookie)
  assert.equal(audit.status, 200)
  assert.ok(JSON.stringify(audit.body.buckets).includes('離散數學'))
  assert.ok(!JSON.stringify(audit.body).includes('另一門課'))
  assert.equal((await call(restarted, '/api/auth/logout', 'POST', restored.cookie)).status, 200)
  assert.equal((await call(restarted, '/api/audit', 'GET', restored.cookie)).status, 401)
  assert.equal((await call(restarted, '/api/me')).body.canRestore, false)

  const saved = new DatabaseSync(path, { readOnly: true })
  try {
    const user = saved.prepare('SELECT name, department_id, entry_year, honors, import_id, credits_json FROM user').get()
    assert.deepEqual([user?.name, user?.department_id, user?.entry_year, user?.honors, user?.import_id], ['合成學生', 4, 112, 0, 'confirmed'])
    assert.ok(String(user?.credits_json).includes('離散數學'))
  } finally {
    saved.close()
  }
})

test('saves each authenticated student separately and retains their last complete import when a refresh fails', async (t) => {
  temporaryStudentDirectory(t)
  const profile = { entryYear: 112, departmentId: 4, honors: false }
  const tokenA = 'a'.repeat(64)
  const tokenB = 'b'.repeat(64)
  const grade = { term: '112-1', code: 'TEST101', courseName: '離散數學', score: '90', passed: true, credits: 3, note: '' }
  const first = { id: 'first', number: 'B1200000', name: '合成甲', records: [], grades: [grade] }
  const other = { id: 'other', number: 'B1200001', name: '合成乙', records: [], grades: [] }
  assert.equal(saveStudentImport(first, profile, tokenA, auditSavedStudent), true)
  assert.equal(saveStudentImport(other, { ...profile, honors: true }, tokenB, auditSavedStudent), true)
  assert.equal(saveStudentImport({ ...first, id: 'refresh', grades: null }, profile, 'c'.repeat(64), auditSavedStudent), false)
  assert.equal(studentByNumber(first.number)?.importId, 'first')
  const middleware = createSyncMiddleware()
  const [auditA, auditB] = await Promise.all([
    call(middleware, '/api/audit', 'GET', `cgu_user=${tokenA}`),
    call(middleware, '/api/audit', 'GET', `cgu_user=${tokenB}`),
  ])
  assert.equal(auditA.status, 200)
  assert.equal(auditB.status, 200)
  assert.ok(JSON.stringify(auditA.body.buckets).includes(grade.courseName))
  assert.ok(!JSON.stringify(auditB.body.buckets).includes(grade.courseName))
})
