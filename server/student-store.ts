import { createHash } from 'node:crypto'
import { existsSync, mkdirSync } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'
import { DatabaseSync } from 'node:sqlite'
import type { AuditResult, CourseRecord, GradeRecord, StudentProfile } from '../src/sync-types.ts'

export const privateDir = () => process.env.CGU_PRIVATE_DIR || join(homedir(), '.cgu-course-selector')
export const browserProfile = () => process.env.CGU_BROWSER_PROFILE || join(privateDir(), 'browser-profile')
const databasePath = () => join(privateDir(), 'student-records.sqlite')
const hashToken = (token: string) => createHash('sha256').update(token).digest('hex')

export type SavedStudent = StudentProfile & {
  id: string
  name: string
  importId: string
  gradesAvailable: boolean
  syncedAt: string
}

type StudentImport = {
  id: string
  number: string
  name: string
  records: CourseRecord[]
  grades: GradeRecord[] | null
}

type Summarize = (db: DatabaseSync, user: SavedStudent) => Pick<AuditResult, 'buckets' | 'graduation'> | null

export function openStudentDb() {
  return new DatabaseSync(databasePath(), { readOnly: true })
}

function openWritable() {
  mkdirSync(privateDir(), { recursive: true, mode: 0o700 })
  return new DatabaseSync(databasePath())
}

function tableExists(db: DatabaseSync, name: string) {
  return !!db.prepare("SELECT 1 FROM sqlite_schema WHERE type = 'table' AND name = ?").get(name)
}

function createSchema(db: DatabaseSync) {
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
    CREATE TABLE IF NOT EXISTS user (
      id TEXT PRIMARY KEY,
      student_number TEXT UNIQUE,
      name TEXT NOT NULL,
      department_id INTEGER NOT NULL,
      entry_year INTEGER NOT NULL,
      honors INTEGER NOT NULL,
      import_id TEXT NOT NULL REFERENCES student_imports(id),
      last_synced_at TEXT NOT NULL,
      grades_available INTEGER NOT NULL,
      credits_json TEXT,
      auth_hash TEXT UNIQUE
    );
  `)
  const columns = db.prepare('PRAGMA table_info(imported_courses)').all()
  for (const name of ['section_id', 'code', 'provider', 'instructor', 'class_time', 'enrollment_status']) {
    if (!columns.some((column) => column.name === name)) {
      db.exec(`ALTER TABLE imported_courses ADD COLUMN ${name} TEXT NOT NULL DEFAULT ''`)
    }
  }
  if (!db.prepare('PRAGMA table_info(student_imports)').all().some((column) => column.name === 'student_name')) {
    db.exec("ALTER TABLE student_imports ADD COLUMN student_name TEXT NOT NULL DEFAULT ''")
  }
}

function findStudent(column: 'student_number' | 'auth_hash', value: string): SavedStudent | null {
  if (!existsSync(databasePath())) return null
  const db = openStudentDb()
  try {
    if (!tableExists(db, 'user')) return null
    const row = db.prepare(`SELECT id, name, entry_year, department_id, honors, import_id, grades_available, last_synced_at
      FROM user WHERE ${column} = ?`).get(value)
    return row ? {
      id: String(row.id), name: String(row.name), entryYear: Number(row.entry_year),
      departmentId: Number(row.department_id), honors: Boolean(row.honors),
      importId: String(row.import_id), gradesAvailable: Boolean(row.grades_available),
      syncedAt: String(row.last_synced_at),
    } : null
  } finally {
    db.close()
  }
}

export const studentByToken = (token: string) => findStudent('auth_hash', hashToken(token))
export const studentByNumber = (number: string) => findStudent('student_number', number)

export function resumeStudent(id: string, token: string) {
  const db = openWritable()
  try {
    return Number(db.prepare('UPDATE user SET auth_hash = ? WHERE id = ?').run(hashToken(token), id).changes) === 1
  } finally {
    db.close()
  }
}

export function endStudentSession(token: string) {
  if (!studentByToken(token)) return
  const db = openWritable()
  try {
    db.prepare('UPDATE user SET auth_hash = NULL WHERE auth_hash = ?').run(hashToken(token))
  } finally {
    db.close()
  }
}

function legacyImport(db: DatabaseSync) {
  if (!tableExists(db, 'student_imports') ||
      (tableExists(db, 'user') && db.prepare('SELECT 1 FROM user LIMIT 1').get())) return null
  const confirmed = db.prepare(`SELECT * FROM student_imports
    WHERE department_id IS NOT NULL AND entry_year IS NOT NULL AND honors IS NOT NULL
    ORDER BY imported_at DESC, rowid DESC LIMIT 2`).all()
  return confirmed.length === 1 ? confirmed[0] : null
}

export function canRestoreStudent() {
  if (!existsSync(databasePath())) return false
  const db = openStudentDb()
  try {
    return !!legacyImport(db)
  } finally {
    db.close()
  }
}

function writeStudent(db: DatabaseSync, user: SavedStudent, token: string, number: string | null, summarize: Summarize) {
  const credits = user.gradesAvailable ? summarize(db, user) : null
  db.prepare(`INSERT INTO user (
    id, student_number, name, department_id, entry_year, honors, import_id, last_synced_at, grades_available, credits_json, auth_hash
  ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  ON CONFLICT(id) DO UPDATE SET name=excluded.name, department_id=excluded.department_id,
    entry_year=excluded.entry_year, honors=excluded.honors, import_id=excluded.import_id,
    last_synced_at=excluded.last_synced_at, grades_available=excluded.grades_available,
    credits_json=excluded.credits_json, auth_hash=excluded.auth_hash`).run(
    user.id, number, user.name, user.departmentId, user.entryYear, Number(user.honors), user.importId,
    user.syncedAt, Number(user.gradesAvailable), credits === null ? null : JSON.stringify(credits), hashToken(token),
  )
}

export function restoreStudent(token: string, summarize: Summarize) {
  if (!existsSync(databasePath())) return false
  const db = openWritable()
  try {
    db.exec('BEGIN IMMEDIATE')
    const data = legacyImport(db)
    if (!data) return false
    createSchema(db)
    const id = String(data.id)
    const user: SavedStudent = {
      id, importId: id, name: String(data.student_name ?? ''), entryYear: Number(data.entry_year),
      departmentId: Number(data.department_id), honors: Boolean(data.honors), syncedAt: String(data.imported_at),
      gradesAvailable: !!db.prepare('SELECT 1 FROM imported_grades WHERE import_id = ? LIMIT 1').get(id),
    }
    writeStudent(db, user, token, null, summarize)
    db.exec('COMMIT')
    return true
  } finally {
    db.close()
  }
}

export function saveStudentImport(data: StudentImport, profile: StudentProfile, token: string, summarize: Summarize) {
  const db = openWritable()
  const { id, records, grades, name } = data
  try {
    db.exec('BEGIN IMMEDIATE')
    createSchema(db)
    const existing = db.prepare('SELECT id, grades_available FROM user WHERE student_number = ?').get(data.number)
    if (existing?.grades_available && grades === null) return false
    const syncedAt = new Date().toISOString()
    db.prepare(`INSERT INTO student_imports (id, imported_at, entry_year, department_id, honors, student_name)
      VALUES (?, ?, ?, ?, ?, ?)`).run(id, syncedAt, profile.entryYear, profile.departmentId, Number(profile.honors), name)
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
    grades?.forEach((row, index) => insertGrade.run(
      id, index, row.term, row.code, row.courseName, row.score, Number(row.passed), row.credits, row.note,
    ))

    writeStudent(db, {
      ...profile, id: String(existing?.id ?? id), name, importId: id,
      syncedAt, gradesAvailable: grades !== null,
    }, token, data.number, summarize)
    db.exec('COMMIT')
    return true
  } finally {
    db.close()
  }
}
