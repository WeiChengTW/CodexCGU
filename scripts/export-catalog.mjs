import { mkdir, writeFile } from 'node:fs/promises'
import { dirname, resolve } from 'node:path'
import { DatabaseSync } from 'node:sqlite'

const databasePath = process.argv[2] ?? 'cgu_courses.db'
const outputPath = process.argv[3] ?? 'public/catalog.json'
const database = new DatabaseSync(databasePath, { readOnly: true })

const departments = database.prepare(`
  SELECT id, name, college
  FROM departments
  ORDER BY college, name
`).all()

const offerings = database.prepare(`
  SELECT
    o.id,
    c.course_code AS code,
    c.name,
    c.provider_name AS provider,
    o.department_id AS departmentId,
    d.name AS department,
    o.academic_year AS academicYear,
    o.semester,
    o.grade_year AS gradeYear,
    COALESCE(o.credits, c.credits) AS credits,
    o.requirement,
    o.category,
    o.instructor
  FROM course_offerings o
  JOIN courses c ON c.id = o.course_id
  LEFT JOIN departments d ON d.id = o.department_id
  ORDER BY o.academic_year DESC, o.semester, c.course_code, c.name
`).all()

const generalRequirements = database.prepare(`
  SELECT academic_year AS academicYear, requirement_type AS type, required_credits AS credits, description
  FROM general_requirements
  ORDER BY academic_year DESC, id
`).all()

const catalog = {
  source: 'cgu_courses.db',
  generatedAt: new Date().toISOString(),
  departments,
  offerings,
  generalRequirements,
}

database.close()

const absoluteOutputPath = resolve(outputPath)
await mkdir(dirname(absoluteOutputPath), { recursive: true })
await writeFile(absoluteOutputPath, `${JSON.stringify(catalog, null, 2)}\n`)
console.log(`Exported ${offerings.length} offerings to ${outputPath}`)
