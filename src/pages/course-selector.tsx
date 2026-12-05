import { useRef, useState } from 'react'
import { CalendarDays, ExternalLink, LogIn, Plus, Search, TriangleAlert, X } from 'lucide-react'
import { courses } from '../data/courses.ts'
import { filterCourses, getConflicts, getCourseConflicts, type CourseFilters } from '../lib/schedule.ts'
import PlanningPanel from '../components/PlanningPanel.tsx'
import type { Course, TimeSlot } from '../types.ts'

const emptyFilters: CourseFilters = {
  query: '',
  department: '',
  category: '',
  year: '',
  credits: '',
  day: '',
  period: '',
}

const weekdays = ['一', '二', '三', '四', '五', '六', '日']

const filterOptions = [
  { key: 'department', label: '系所', options: [...new Set(courses.map((course) => course.department))] },
  { key: 'category', label: '類別', options: [...new Set(courses.map((course) => course.category))] },
  { key: 'year', label: '年級', options: [...new Set(courses.map((course) => course.year))].sort().map((year) => `${year} 年級`) },
  { key: 'credits', label: '學分', options: [...new Set(courses.map((course) => course.credits))].sort().map((credits) => `${credits} 學分`) },
  { key: 'day', label: '星期', options: weekdays.map((day) => `星期${day}`) },
  { key: 'period', label: '節次', options: Array.from({ length: Math.max(...courses.flatMap((course) => course.slots.map((slot) => slot.end))) }, (_, i) => `第 ${i + 1} 節`) },
] as const

function formatSlot({ day, start, end }: TimeSlot) {
  return `週${weekdays[day - 1]} ${start === end ? start : `${start}–${end}`} 節`
}

function getCourseById(id: string) {
  return courses.find((course) => course.id === id)
}

export default function CourseSelector() {
  const [filters, setFilters] = useState<CourseFilters>(emptyFilters)
  const [selectedIds, setSelectedIds] = useState<string[]>([])
  const [activeId, setActiveId] = useState<string | null>(null)
  const [notice, setNotice] = useState('')
  const [view, setView] = useState<'catalog' | 'plan'>('catalog')
  const [filterByTimetable, setFilterByTimetable] = useState(false)
  const resultsHeading = useRef<HTMLHeadingElement>(null)

  const selectedCourses = selectedIds.map(getCourseById).filter((course): course is Course => course !== undefined)
  const visibleCourses = filterCourses(courses, filters)
  const conflicts = getConflicts(selectedCourses)
  const selectedIdSet = new Set(selectedIds)

  const updateFilter = (name: keyof CourseFilters, value: string) => {
    setFilters((current) => ({ ...current, [name]: value }))
  }

  const addCourse = (course: Course) => {
    setActiveId(course.id)
    setSelectedIds((current) => current.includes(course.id) ? current : [...current, course.id])
    const newConflicts = getCourseConflicts(course, selectedCourses)
    setNotice(newConflicts.length
      ? `${course.name} 已加入規劃，發現 ${newConflicts.length} 組時段衝突。`
      : `${course.name} 已加入規劃。`)
  }

  const removeCourse = (id: string) => {
    const course = getCourseById(id)
    setSelectedIds((current) => current.filter((courseId) => courseId !== id))
    if (activeId === id) setActiveId(null)
    if (course) setNotice(`${course.name} 已從規劃移除。`)
  }

  const resetFilters = () => setFilters(emptyFilters)

  const selectTime = (day: number, period: number) => {
    const dayValue = String(day)
    const periodValue = String(period)
    const clear = filters.day === dayValue && filters.period === periodValue
    setFilters((current) => ({ ...current, day: clear ? '' : dayValue, period: clear ? '' : periodValue }))
    setNotice(clear ? '已清除時間篩選。' : `已篩選週${weekdays[day - 1]}第 ${period} 節。`)
    if (window.matchMedia('(max-width: 920px)').matches) {
      setView('catalog')
      requestAnimationFrame(() => resultsHeading.current?.focus())
    }
  }

  return (
    <div className="app-shell">
      <header className="app-header">
        <a className="brand" href="/" aria-label="CGU 選課規劃首頁">
          <span className="brand-mark" aria-hidden="true">CGU</span>
          <span>
            <strong>選課規劃</strong>
            <small>長庚大學</small>
          </span>
        </a>
        <div className="header-status">
          <a className="header-login" href="/login"><LogIn size={16} aria-hidden="true" />登入與修課紀錄</a>
          <span>示範資料</span>
          <span className="term-label"><CalendarDays size={16} aria-hidden="true" />114 學年下學期</span>
        </div>
      </header>

      <main className="app-main" data-view={view}>
        <nav className="mobile-views" aria-label="規劃檢視">
          <button type="button" aria-pressed={view === 'catalog'} onClick={() => setView('catalog')}>課程探索</button>
          <button type="button" aria-pressed={view === 'plan'} onClick={() => setView('plan')}>我的規劃（{selectedCourses.length}）</button>
        </nav>
        <section className="course-workspace" aria-labelledby="page-title">
          <div className="page-heading">
            <div>
              <h1 id="page-title">課程探索</h1>
              <p className="page-lede">選擇要規劃的課程，加入後就能在週課表檢查衝堂。</p>
            </div>
            <div className="heading-count" aria-label={`目前規劃 ${selectedCourses.length} 門課程`}>
              <strong>{selectedCourses.length}</strong>
              <span>門規劃中</span>
            </div>
          </div>

          <section className="search-panel" aria-label="搜尋與篩選課程">
            <div className="search-row">
              <div className="search-field">
                <Search size={18} aria-hidden="true" />
                <input
                  type="search"
                  aria-label="搜尋課程名稱、課號或教師"
                  value={filters.query}
                  onChange={(event) => updateFilter('query', event.target.value)}
                  placeholder="搜尋課程名稱、課號或教師"
                />
                {filters.query && <button type="button" className="clear-search" onClick={() => updateFilter('query', '')} aria-label="清除搜尋"><X size={17} aria-hidden="true" /></button>}
              </div>
              <button type="button" className="filter-toggle" onClick={resetFilters}>清除篩選</button>
            </div>
            <div className="filter-row">
              {filterOptions.map(({ key, label, options }) => (
                <label key={key}>{label}
                  <select value={filters[key]} onChange={(event) => updateFilter(key, event.target.value)}>
                    <option value="">不限{label}</option>
                    {options.map((option, index) => {
                      const value = key === 'day' || key === 'period' ? index + 1 : key === 'year' || key === 'credits' ? option.split(' ')[0] : option
                      return <option key={value} value={value}>{option}</option>
                    })}
                  </select>
                </label>
              ))}
            </div>
            <div className="catalog-time-actions">
              <button type="button" className="catalog-timetable-filter" onClick={() => {
                setFilterByTimetable(true)
                setView('plan')
                requestAnimationFrame(() => document.getElementById('planning-timetable-title')?.focus())
              }}><CalendarDays size={16} aria-hidden="true" />按課表篩選</button>
              {(filters.day || filters.period) && (
                <button type="button" onClick={() => setFilters((current) => ({ ...current, day: '', period: '' }))}>
                  <X size={16} aria-hidden="true" />清除時間篩選
                </button>
              )}
            </div>
          </section>

          <div className="results-toolbar">
            <div><h2 ref={resultsHeading} tabIndex={-1}>開課課程</h2><span>{visibleCourses.length} 門符合條件</span></div>
            <span className="toolbar-note">資料來源：示範課程目錄</span>
          </div>

          <section className="course-table" aria-labelledby="course-table-title">
            <h2 id="course-table-title" className="sr-only">開課課程列表</h2>
            <div className="course-table-head" aria-hidden="true"><span>課程</span><span>類別</span><span>學分</span><span>上課時間</span><span>操作</span></div>
            {visibleCourses.length ? visibleCourses.map((course) => {
              const isSelected = selectedIdSet.has(course.id)
              const isActive = activeId === course.id
              const courseConflicts = getCourseConflicts(course, selectedCourses)
              return (
                <article className={`course-row ${isActive ? 'is-active' : ''} ${courseConflicts.length ? 'has-conflict' : ''}`} key={course.id}>
                  <button type="button" className="course-main" onClick={() => setActiveId(course.id)} aria-pressed={isActive}>
                    <span className="course-code">{course.code}</span>
                    <span className="course-name"><strong>{course.name}</strong><small>{course.instructor} · {course.department}</small><small>{course.location}</small></span>
                  </button>
                  <span className="category-badge">{course.category}</span>
                  <span className="credits-value">{course.credits}<span className="mobile-credit-label"> 學分</span></span>
                  <div className="course-time">
                    {course.slots.length ? course.slots.map((slot) => <span key={`${slot.day}-${slot.start}-${slot.end}`}>{formatSlot(slot)}</span>) : <span>時間未定</span>}
                    {courseConflicts.map(({ second, overlap }) => (
                      <em key={`${second.id}-${overlap.day}-${overlap.start}-${overlap.end}`}><TriangleAlert size={13} aria-hidden="true" />{formatSlot(overlap)}與{second.name}衝堂</em>
                    ))}
                  </div>
                  <div className="course-actions">
                    <a href={`https://www.dcard.tw/search?query=${encodeURIComponent(`長庚 ${course.name}`)}`} target="_blank" rel="noreferrer" className="discussion-link" aria-label={`在 Dcard 搜尋${course.name}（另開分頁）`}>Dcard <ExternalLink size={12} aria-hidden="true" /></a>
                    <button
                      type="button"
                      className={`plan-button ${isSelected ? 'is-added' : ''}`}
                      aria-label={`${isSelected ? '取消規劃' : '加入規劃'}${course.name}`}
                      onClick={() => isSelected ? removeCourse(course.id) : addCourse(course)}
                    >
                      {isSelected ? <X size={14} aria-hidden="true" /> : <Plus size={14} aria-hidden="true" />}
                      {isSelected ? '取消規劃' : '加入規劃'}
                    </button>
                  </div>
                </article>
              )
            }) : (
              <div className="empty-results"><strong>找不到符合的課程</strong><p>試著放寬系所或類別篩選，看看其他開課選項。</p><button type="button" onClick={resetFilters}>清除所有篩選</button></div>
            )}
          </section>
        </section>

        <PlanningPanel
          courses={selectedCourses}
          activeId={activeId}
          onSelect={setActiveId}
          onRemove={removeCourse}
          conflicts={conflicts}
          timeFilter={filterByTimetable ? { day: filters.day, period: filters.period } : null}
          onToggleTimeFilter={() => setFilterByTimetable((current) => !current)}
          onSelectTime={selectTime}
        />
        <p className="sr-only" role="status">{notice}</p>
      </main>
    </div>
  )
}
