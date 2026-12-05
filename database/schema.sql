PRAGMA foreign_keys = ON;
CREATE TABLE IF NOT EXISTS source_documents (
  id INTEGER PRIMARY KEY,
  path TEXT NOT NULL UNIQUE,
  file_name TEXT NOT NULL,
  document_kind TEXT NOT NULL,
  department_id INTEGER,
  applicable_entry_year INTEGER,
  academic_year INTEGER,
  semester TEXT,
  sha256 TEXT NOT NULL,
  byte_size INTEGER NOT NULL,
  extracted_text TEXT,
  extraction_status TEXT NOT NULL,
  extraction_error TEXT,
  FOREIGN KEY (department_id) REFERENCES departments(id)
);
CREATE TABLE IF NOT EXISTS departments (
  id INTEGER PRIMARY KEY,
  college TEXT NOT NULL,
  name TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  source_dir TEXT NOT NULL UNIQUE
);
CREATE TABLE IF NOT EXISTS curricula (
  id INTEGER PRIMARY KEY,
  department_id INTEGER NOT NULL,
  program_name TEXT NOT NULL DEFAULT '大學部',
  applicable_entry_year INTEGER,
  source_document_id INTEGER,
  graduation_credits REAL,
  required_credits REAL,
  elective_credits REAL,
  general_education_credits REAL,
  thresholds_json TEXT NOT NULL DEFAULT '{}',
  notes TEXT,
  UNIQUE(department_id, program_name, applicable_entry_year, source_document_id),
  FOREIGN KEY (department_id) REFERENCES departments(id),
  FOREIGN KEY (source_document_id) REFERENCES source_documents(id)
);
CREATE TABLE IF NOT EXISTS courses (
  id INTEGER PRIMARY KEY,
  course_code TEXT,
  name TEXT NOT NULL,
  credits REAL,
  provider_unit_type TEXT NOT NULL CHECK(provider_unit_type IN ('department','general_center','honors')),
  provider_name TEXT NOT NULL,
  category TEXT NOT NULL,
  UNIQUE(course_code, name, provider_name, provider_unit_type)
);
CREATE TABLE IF NOT EXISTS course_offerings (
  id INTEGER PRIMARY KEY,
  course_id INTEGER NOT NULL,
  department_id INTEGER,
  curriculum_id INTEGER,
  source_document_id INTEGER NOT NULL,
  source_page INTEGER CHECK(source_page > 0),
  academic_year INTEGER,
  applicable_entry_year INTEGER,
  semester TEXT,
  grade_year TEXT,
  credits REAL,
  requirement TEXT,
  category TEXT,
  instructor TEXT,
  notes TEXT,
  raw_text TEXT,
  extraction_confidence TEXT NOT NULL DEFAULT 'high',
  UNIQUE(course_id, source_document_id, raw_text),
  FOREIGN KEY (course_id) REFERENCES courses(id),
  FOREIGN KEY (department_id) REFERENCES departments(id),
  FOREIGN KEY (curriculum_id) REFERENCES curricula(id),
  FOREIGN KEY (source_document_id) REFERENCES source_documents(id)
);
CREATE TABLE IF NOT EXISTS program_requirements (
  id INTEGER PRIMARY KEY,
  department_id INTEGER NOT NULL,
  curriculum_id INTEGER REFERENCES curricula(id),
  applicable_entry_year INTEGER,
  requirement_type TEXT NOT NULL,
  required_credits REAL,
  threshold_value TEXT,
  unit TEXT,
  description TEXT NOT NULL,
  source_document_id INTEGER,
  source_page INTEGER CHECK(source_page > 0),
  FOREIGN KEY (department_id) REFERENCES departments(id),
  FOREIGN KEY (source_document_id) REFERENCES source_documents(id)
);
CREATE TABLE IF NOT EXISTS general_requirements (
  id INTEGER PRIMARY KEY,
  academic_year INTEGER NOT NULL,
  requirement_type TEXT NOT NULL,
  required_credits REAL,
  threshold_value TEXT,
  description TEXT NOT NULL,
  source_document_id INTEGER NOT NULL,
  FOREIGN KEY (source_document_id) REFERENCES source_documents(id)
);
CREATE TABLE IF NOT EXISTS honors_programs (
  id INTEGER PRIMARY KEY,
  academic_year INTEGER NOT NULL UNIQUE,
  program_name TEXT NOT NULL,
  source_document_id INTEGER NOT NULL,
  notes TEXT,
  FOREIGN KEY (source_document_id) REFERENCES source_documents(id)
);
CREATE TABLE IF NOT EXISTS honors_requirements (
  id INTEGER PRIMARY KEY,
  honors_program_id INTEGER NOT NULL,
  requirement_type TEXT NOT NULL,
  required_credits REAL,
  threshold_value TEXT,
  description TEXT NOT NULL,
  FOREIGN KEY (honors_program_id) REFERENCES honors_programs(id)
);
CREATE TABLE IF NOT EXISTS extraction_issues (
  id INTEGER PRIMARY KEY,
  source_document_id INTEGER NOT NULL,
  severity TEXT NOT NULL,
  issue TEXT NOT NULL,
  FOREIGN KEY (source_document_id) REFERENCES source_documents(id)
);
CREATE INDEX IF NOT EXISTS idx_course_offerings_year ON course_offerings(academic_year, applicable_entry_year);
CREATE INDEX IF NOT EXISTS idx_course_offerings_department ON course_offerings(department_id);
CREATE INDEX IF NOT EXISTS idx_program_requirements_department ON program_requirements(department_id, applicable_entry_year);
CREATE INDEX IF NOT EXISTS idx_program_requirements_curriculum ON program_requirements(curriculum_id);
CREATE INDEX IF NOT EXISTS idx_courses_provider ON courses(provider_unit_type, provider_name);
