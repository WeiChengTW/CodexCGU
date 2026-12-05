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
import type { AuditResult, CourseRecord } from '../src/sync-types.ts'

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

function historyRow(grade: { term: string; code: string; courseName: string; credits: number }, provider: string, sectionId = 'TST01'): CourseRecord {
  return { ...grade, provider, sectionId, instructor: '', time: '', grade: '', enrollmentStatus: '' }
}

test('audit returns course identities and only removes duplicate subjects from the plan', async (t) => {
  temporaryStudentDirectory(t)
  const token = 'd'.repeat(64)
  const record: CourseRecord = {
    term: '114-1', sectionId: 'RS001', code: 'RS3015', courseName: '校外實習',
    provider: '醫放系', credits: 0, instructor: '', time: '', grade: '', enrollmentStatus: '',
  }
  const grades = [{ term: record.term, code: record.code, courseName: record.courseName, score: '90', passed: true, credits: 4, note: '' }]
  assert.equal(saveStudentImport({ id: 'internships', number: 'B1200000', name: '合成學生', grades, records: [record] },
    { entryYear: 112, departmentId: 20, honors: false }, token, auditSavedStudent), true)
  const plan = [
    { sectionId: 'RS002', code: 'RS3015', name: '校外實習', credits: 0, provider: '醫放系' },
    { sectionId: 'CE001', code: 'CE4042', name: '校外實習', credits: 4, provider: '化材系' },
    { sectionId: 'CE002', code: 'CE4042', name: '校外實習', credits: 4, provider: '化材系' },
  ]
  const response = await call(createSyncMiddleware(), `/api/audit?current=1&plan=${encodeURIComponent(JSON.stringify(plan))}`, 'GET', `cgu_user=${token}`)
  assert.equal(response.status, 200)
  const audit = response.body as unknown as AuditResult
  assert.deepEqual(audit.history.map(({ code, provider, status }) => [code, provider, status]), [['RS3015', '醫放系', 'passed']])
  assert.deepEqual(audit.buckets.find(({ key }) => key === 'required')?.items.map(({ sectionId }) => sectionId), ['RS001'])
  assert.ok(!audit.missingRequired.some(({ name }) => name === '校外實習'))
  const external = audit.buckets.find(({ key }) => key === 'external')
  assert.equal(external?.counted, 4)
  assert.equal(external?.items.length, 1)
  assert.equal(audit.overflow.length, 0)
})

test('a saved account requires iCGU login after logout, while keeping credit details', async (t) => {
  const path = temporaryStudentDirectory(t)
  const token = 'a'.repeat(64)
  const cookie = `cgu_user=${token}`
  const profile = { entryYear: 112, departmentId: 4, honors: false }
  const grades = [{ term: '112-1', code: 'TEST101', courseName: '離散數學', score: '90', passed: true, credits: 3, note: '' }]
  assert.equal(saveStudentImport({
    id: 'confirmed', number: 'B1200000', name: '合成學生', records: [historyRow(grades[0], '資工系')], grades,
  }, profile, token, auditSavedStudent), true)

  const restarted = createSyncMiddleware()
  assert.equal((await call(restarted, '/api/me', 'GET', cookie)).body.name, '合成學生')
  const audit = await call(restarted, '/api/audit', 'GET', cookie)
  assert.equal(audit.status, 200)
  assert.ok(JSON.stringify(audit.body.buckets).includes('離散數學'))
  assert.equal((await call(restarted, '/api/auth/logout', 'POST', cookie)).status, 200)
  assert.equal((await call(restarted, '/api/audit', 'GET', cookie)).status, 401)
  assert.deepEqual((await call(restarted, '/api/me')).body, { name: '', loggedIn: false })
  const restore = await call(restarted, '/api/auth/restore', 'POST')
  assert.equal(restore.status, 404)
  assert.equal(restore.cookie, '')

  const saved = new DatabaseSync(path, { readOnly: true })
  try {
    const user = saved.prepare('SELECT name, department_id, entry_year, honors, import_id, credits_json FROM user').get()
    assert.deepEqual([user?.name, user?.department_id, user?.entry_year, user?.honors, user?.import_id], ['合成學生', 4, 112, 0, 'confirmed'])
    assert.ok(String(user?.credits_json).includes('離散數學'))
  } finally {
    saved.close()
  }
})

test('the profile form offers entry years available for each department', async () => {
  const response = await call(createSyncMiddleware(), '/api/auth/options')
  assert.equal(response.status, 200)
  const departments = response.body.departments as { id: number; years: number[] }[]
  assert.deepEqual(departments.find(({ id }) => id === 9)?.years, [114])
  assert.deepEqual(departments.find(({ id }) => id === 8)?.years, [115, 114, 113, 112])
})

test('audit and plan use the saved entry year even when the course term and request specify another year', async (t) => {
  temporaryStudentDirectory(t)
  const grades = [{ term: '115-1', code: 'MC1016', courseName: '人工智慧語言與產業應用', score: '90', passed: true, credits: 3, note: '' }]
  const data = { id: 'first', number: 'B1200000', name: '合成學生', records: [historyRow(grades[0], '管理學院')], grades }
  const middleware = createSyncMiddleware()
  for (const [entryYear, elective, multi, core] of [[112, 48, 11, 'core_arts'], [114, 55, 9, 'core']] as const) {
    const token = String(entryYear)[2].repeat(64)
    assert.equal(saveStudentImport({ ...data, id: String(entryYear) }, { entryYear, departmentId: 8, honors: false }, token, auditSavedStudent), true)
    const result = await call(middleware, '/api/audit?current=1&plan=[]&entryYear=115', 'GET', `cgu_user=${token}`)
    assert.equal(result.status, 200)
    assert.equal((result.body.profile as { entryYear: number }).entryYear, entryYear)
    const buckets = result.body.buckets as { key: string; required: number; counted: number }[]
    assert.equal(buckets.find(({ key }) => key === 'elective')?.required, elective)
    assert.equal(buckets.find(({ key }) => key === 'multi')?.required, multi)
    assert.equal(buckets.find(({ key }) => key === 'multi')?.counted, 1)
    assert.ok(buckets.some(({ key }) => key === core))
  }
})

test('saves each authenticated student separately and retains their last complete import when a refresh fails', async (t) => {
  temporaryStudentDirectory(t)
  const profile = { entryYear: 112, departmentId: 4, honors: false }
  const tokenA = 'a'.repeat(64)
  const tokenB = 'b'.repeat(64)
  const grade = { term: '112-1', code: 'TEST101', courseName: '離散數學', score: '90', passed: true, credits: 3, note: '' }
  const first = { id: 'first', number: 'B1200000', name: '合成甲', records: [historyRow(grade, '資工系')], grades: [grade] }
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
