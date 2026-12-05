import { useEffect, useMemo, useRef, useState } from 'react'
import { CalendarDays, ExternalLink, Plus, Search, TriangleAlert, X } from 'lucide-react'
import AppHeader from '../components/AppHeader.tsx'
import CourseDialog, { type CourseTarget } from '../components/CourseDialog.tsx'
import type { AuditResult } from '../sync-types.ts'
import { periodEnd, periodStart, filterCourses, getConflicts, getCourseConflicts, type CourseFilters } from '../lib/schedule.ts'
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

const getFilterOptions = (courses: Course[]) => [
  { key: 'department', label: '系所', options: [...new Set(courses.map((course) => course.department))].sort((a, b) => a.localeCompare(b, 'zh-TW')) },
  { key: 'category', label: '類別', options: [...new Set(courses.map((course) => course.category))] },
  { key: 'year', label: '年級', options: [...new Set(courses.map((course) => course.year))].sort().map((year) => `${year} 年級`) },
  { key: 'credits', label: '學分', options: [...new Set(courses.map((course) => course.credits))].sort().map((credits) => `${credits} 學分`) },
  { key: 'day', label: '星期', options: weekdays.map((day) => `星期${day}`) },
  { key: 'period', label: '節次', options: Array.from({ length: Math.max(...courses.flatMap((course) => course.slots.map((slot) => slot.end))) }, (_, i) => `第 ${i + 1} 節`) },
] as const

function formatSlot({ day, start, end }: TimeSlot) {
  return `週${weekdays[day - 1]} ${start === end ? start : `${start}–${end}`} 節 ${periodStart(start)}–${periodEnd(end)}`
}

const loadPlan = () => {
  try { return JSON.parse(localStorage.getItem('cgu-plan') ?? '[]') as string[] } catch { return [] }
}

// iCGU 半形括號、規則庫全形，比對課名前統一
const normalizeName = (name: string) => name.normalize('NFKC').replace(/\s+/g, '').replace(/台/g, '臺')

export default function CourseSelector({ name }: { name?: string }) {
  const [courses, setCourses] = useState<Course[]>([])
  const [term, setTerm] = useState('')
  const [loadError, setLoadError] = useState('')
  // 畢業檢核還缺的課：缺修必修＋各類建議，用課名對開課
  const [needs, setNeeds] = useState<Map<string, { label: string; ownDept: boolean }>>(new Map())
  const [ownDept, setOwnDept] = useState('')
  const [auditLoaded, setAuditLoaded] = useState(false)
  const [baseline, setBaseline] = useState<AuditResult | null>(null)
  const [projected, setProjected] = useState<AuditResult | null>(null)
  const [taken, setTaken] = useState<Map<string, { term: string; status: string }>>(new Map())
  const [onlyNeeded, setOnlyNeeded] = useState(false)
  const [dialog, setDialog] = useState<CourseTarget | null>(null)

  useEffect(() => {
    fetch('/api/sections').then(async (response) => {
      const data = await response.json()
      if (!response.ok) throw new Error(data.error)
      setCourses(data.courses)
      setTerm(data.term)
    }).catch((error: Error) => setLoadError(error.message || '無法載入開課資料。'))
    if (name === undefined) return
    fetch('/api/audit?current=1').then((response) => response.ok ? response.json() : null).then((audit: AuditResult | null) => {
      if (!audit) return
      const map = new Map<string, { label: string; ownDept: boolean }>()
      for (const course of audit.missingRequired) map.set(normalizeName(course.name), { label: '缺修必修', ownDept: true })
      for (const group of audit.suggestions) for (const course of group.courses) {
        if (!map.has(normalizeName(course.name))) map.set(normalizeName(course.name), { label: group.label, ownDept: /^(本)?系/.test(group.label) })
      }
      setNeeds(map)
      // 修過、修課中、沒過的課：加入規劃時提醒
      const history = new Map<string, { term: string; status: string }>()
      for (const course of audit.failed) history.set(normalizeName(course.name), { term: course.term, status: 'failed' })
      for (const bucket of audit.buckets) for (const item of bucket.items) history.set(normalizeName(item.name), { term: item.term, status: item.status })
      setTaken(history)
      setOwnDept(audit.profile.departmentShort)
      setAuditLoaded(true)
      setBaseline(audit)
    }).catch(() => {})
  }, [name])

  const filterOptions = useMemo(() => getFilterOptions(courses), [courses])
  const courseById = useMemo(() => new Map(courses.map((course) => [course.id, course])), [courses])
  const getCourseById = (id: string) => courseById.get(id)
  // 修課紀錄的開課單位名稱若對不上開課資料，就不限制系所，寧可多標
  const deptKnown = useMemo(() => !!ownDept && courses.some((course) => course.department === ownDept), [courses, ownDept])
  // 同名課可能是別系或研究所開的：系上的課只認本系開的班，通識類排除研究所
  const need = (course: Course) => {
    const found = needs.get(normalizeName(course.name))
    if (!found || /碩士|博士/.test(course.department)) return undefined
    return found.ownDept && deptKnown && course.department !== ownDept ? undefined : found.label
  }
  const remind = (course: Course) => {
    const record = taken.get(normalizeName(course.name))
    if (!record) return undefined
    if (record.status === 'failed') return `${record.term} 未通過，這次是重修`
    if (record.status === 'in_progress') return `${record.term} 已在修，不用再選`
    return `${record.term} 已修過，重複修不會再算學分`
  }
  const [filters, setFilters] = useState<CourseFilters>(emptyFilters)
  const [selectedIds, setSelectedIds] = useState<string[]>(loadPlan)
  useEffect(() => { try { localStorage.setItem('cgu-plan', JSON.stringify(selectedIds)) } catch { /* 存不了就只存在這次 */ } }, [selectedIds])
  const [activeId, setActiveId] = useState<string | null>(null)
  const [notice, setNotice] = useState('')
  const [view, setView] = useState<'catalog' | 'plan'>('catalog')
  const [filterByTimetable, setFilterByTimetable] = useState(false)
  const resultsHeading = useRef<HTMLHeadingElement>(null)

  const selectedCourses = selectedIds.map(getCourseById).filter((course): course is Course => course !== undefined)
  const visibleCourses = filterCourses(courses, filters).filter((course) => !onlyNeeded || need(course))
  const conflicts = getConflicts(selectedCourses)

  // 規劃的課當成修課中，重算一次畢業檢核，跟目前比較
  const planKey = JSON.stringify(selectedCourses.map(({ id, code, name, credits }) => ({ sectionId: id, code, name, credits })))
  useEffect(() => {
    if (!baseline || planKey === '[]') { setProjected(null); return }
    let domains = '{}'
    try { domains = localStorage.getItem('cgu-domain-overrides') ?? '{}' } catch { /* 用自動分配 */ }
    const controller = new AbortController()
    fetch(`/api/audit?current=1&domains=${encodeURIComponent(domains)}&plan=${encodeURIComponent(planKey)}`, { signal: controller.signal })
      .then((response) => response.ok ? response.json() : null).then(setProjected).catch(() => {})
    return () => controller.abort()
  }, [baseline, planKey])
  const selectedIdSet = new Set(selectedIds)

  const updateFilter = (name: keyof CourseFilters, value: string) => {
    setFilters((current) => ({ ...current, [name]: value }))
  }

  const addCourse = (course: Course) => {
    setActiveId(course.id)
    setSelectedIds((current) => current.includes(course.id) ? current : [...current, course.id])
    const newConflicts = getCourseConflicts(course, selectedCourses)
    setNotice([`${course.name} 已加入規劃。`, newConflicts.length ? `發現 ${newConflicts.length} 組時段衝突。` : '', remind(course) ?? ''].filter(Boolean).join(''))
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
      <AppHeader name={name} />

      <main className="app-main" data-view={view}>
        <nav className="mobile-views" aria-label="規劃檢視">
          <button type="button" aria-pressed={view === 'catalog'} onClick={() => setView('catalog')}>課程探索</button>
          <button type="button" aria-pressed={view === 'plan'} onClick={() => setView('plan')}>我的規劃（{selectedCourses.length}）</button>
        </nav>
        <section className="course-workspace" aria-labelledby="page-title">
          <div className="page-heading">
            <div>
              <h1 id="page-title">課程探索{term && <small className="term-label"><CalendarDays size={16} aria-hidden="true" />{term} 學期</small>}</h1>
              <p className="page-lede">資料即時取自 iCGU 開課查詢。{name === undefined ? '登入同步後，會標出你畢業還缺的課。' : '標有紫色標籤的是畢業檢核顯示你還需要的課。'}</p>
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
              {name !== undefined && (
                <button type="button" className="catalog-timetable-filter" aria-pressed={onlyNeeded} onClick={() => setOnlyNeeded((value) => !value)}>
                  只看我需要的課{!auditLoaded ? '（畢業檢核載入中）' : needs.size ? '' : '（學分已修滿）'}
                </button>
              )}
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

          {name !== undefined && auditLoaded && (() => {
            // ponytail: 每學期 25 學分上限寫死（校規，榮譽學程 HN 課不受限）；規則庫有這條再改讀資料庫
            const limitedCredits = selectedCourses.filter((course) => !course.code.startsWith('HN')).reduce((sum, course) => sum + course.credits, 0)
            const plannedNames = new Set(selectedCourses.map((course) => normalizeName(course.name)))
            const openRequired = [...new Set(courses.filter((course) => need(course) === '缺修必修' && !plannedNames.has(normalizeName(course.name))).map((course) => course.name))]
            const repeated = selectedCourses.filter((course) => remind(course) && taken.get(normalizeName(course.name))?.status !== 'failed')
            const items = [
              limitedCredits > 25 && <li key="limit">規劃 {limitedCredits} 學分，超過每學期 25 學分上限（榮譽學程課程不計）。</li>,
              repeated.length > 0 && <li key="repeat">{repeated.map((course) => course.name).join('、')} 已修過或正在修。</li>,
              openRequired.length > 0 && (
                <li key="required">這學期有開、你還缺的必修：{openRequired.map((courseName, index) => (
                  <span key={courseName}>{index ? '、' : ''}<button type="button" className="link-button" onClick={() => updateFilter('query', courseName)}>{courseName}</button></span>
                ))}</li>
              ),
            ].filter(Boolean)
            return (
              <section className="plan-reminders" aria-labelledby="plan-reminders-title">
                <h2 id="plan-reminders-title">依你的修課紀錄</h2>
                {items.length ? <ul>{items}</ul> : <p>目前沒有需要注意的地方。紫色標籤是畢業還需要的課。</p>}
              </section>
            )
          })()}

          <div className="results-toolbar">
            <div><h2 ref={resultsHeading} tabIndex={-1}>開課課程</h2><span>{visibleCourses.length} 門符合條件</span></div>
            <span className="toolbar-note">資料來源：iCGU 開課查詢</span>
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
                  <button type="button" className="course-main" onClick={() => { setActiveId(course.id); setDialog({ section: course.id }) }} aria-label={`查看${course.name}詳細資料`}>
                    <span className="course-code">{course.code}</span>
                    <span className="course-name"><strong>{course.name}{need(course) && <span className="need-badge">{need(course)}</span>}</strong><small>{course.instructor || '教師未定'} · {course.department}</small></span>
                  </button>
                  <span className="category-badge">{course.category}</span>
                  <span className="credits-value">{course.credits}<span className="mobile-credit-label"> 學分</span></span>
                  <div className="course-time">
                    {course.slots.length ? course.slots.map((slot) => <span key={`${slot.day}-${slot.start}-${slot.end}`}>{formatSlot(slot)}</span>) : <span>時間未定</span>}
                    {remind(course) && <em className="course-remind"><TriangleAlert size={13} aria-hidden="true" />{remind(course)}</em>}
                    {courseConflicts.map(({ second, overlap }) => (
                      <em key={`${second.id}-${overlap.day}-${overlap.start}-${overlap.end}`}><TriangleAlert size={13} aria-hidden="true" />{formatSlot(overlap)}與{second.name}衝堂</em>
                    ))}
                  </div>
                  <div className="course-actions">
                    <a href={`https://www.google.com/search?q=${encodeURIComponent(`site:dcard.tw/f/cgu ${course.name}`)}`} target="_blank" rel="noreferrer" className="discussion-link" title="用 Google 只搜 Dcard 長庚板（Dcard 站內搜尋無法限定看板）" aria-label={`在 Dcard 長庚板搜尋${course.name}（另開分頁）`}>Dcard 長庚板 <ExternalLink size={12} aria-hidden="true" /></a>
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
              loadError ? <div className="empty-results"><strong>{loadError}</strong></div> : !courses.length ? <div className="empty-results"><strong>正在向校方載入開課資料…</strong></div> : <div className="empty-results"><strong>找不到符合的課程</strong><p>試著放寬系所或類別篩選，看看其他開課選項。</p><button type="button" onClick={resetFilters}>清除所有篩選</button></div>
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
          summary={baseline ? <PlanImpact before={baseline} after={projected} planned={selectedCourses.length} /> : undefined}
        />
        <p className="sr-only" role="status">{notice}</p>
        <CourseDialog target={dialog} onClose={() => setDialog(null)} />
      </main>
    </div>
  )
}

// 選完後的畢業進度：只列會變的類別，另外列出規劃中不會算進畢業學分的課
function PlanImpact({ before, after, planned }: { before: AuditResult; after: AuditResult | null; planned: number }) {
  if (!planned) return <p className="planning-empty">加入課程後，這裡會顯示選完後畢業學分變成多少。目前已修（含本學期修課中）{before.graduation.counted} / {before.graduation.required} 學分。</p>
  if (!after) return <p className="planning-empty">計算中…</p>
  const changed = after.buckets.filter((bucket) => bucket.key !== 'external')
    .map((bucket) => ({ bucket, previous: before.buckets.find((item) => item.key === bucket.key) }))
    .filter(({ bucket, previous }) => bucket.counted !== (previous?.counted ?? 0)
      || bucket.pendingRequirement !== previous?.pendingRequirement || bucket.ownElective?.counted !== previous?.ownElective?.counted)
  const wasted = [
    ...after.buckets.flatMap((bucket) => bucket.items.filter((item) => item.term === '規劃中' && item.overflow).map((item) => `${item.name}（${item.credits} 學分超出「${bucket.label}」上限）`)),
    ...after.unclassified.filter((course) => course.term === '規劃中').map((course) => `${course.name}（規則庫找不到，不確定算哪類）`),
  ]
  const total = after.graduation
  const hasRemainingRequirements = after.missingRequired.length > 0
    || after.buckets.some((bucket) => bucket.remaining > 0 || !!bucket.pendingRequirement || !!bucket.ownElective?.remaining)
    || after.domains?.satisfied === false || after.multiDomains.taken.length < after.multiDomains.needed
  return (
    <div className="plan-impact">
      <p className="plan-impact-total">
        <span>畢業學分</span>
        <span><strong>{before.graduation.counted} → {total.counted}</strong> / {total.required}</span>
        <small>{total.counted < total.required ? `選完總學分還差 ${Math.round((total.required - total.counted) * 100) / 100} 學分`
          : hasRemainingRequirements ? '總學分達標，仍有必修或類別缺口' : '選完可達總學分門檻'}</small>
      </p>
      {changed.length > 0 && (
        <ul>
          {changed.map(({ bucket, previous }) => (
            <li key={bucket.key}>
              <span>{bucket.label}{bucket.ownElective && `（本系選修 ${bucket.ownElective.counted} / ${bucket.ownElective.required}）`}</span>
              <span>{previous?.counted ?? 0} → <strong>{bucket.counted}</strong> / {bucket.required}
                {bucket.remaining ? `，還缺 ${bucket.remaining}` : bucket.ownElective?.remaining ? '，本系選修不足' : bucket.pendingRequirement ? '，尚缺必修領域' : ' ✓'}
              </span>
            </li>
          ))}
        </ul>
      )}
      {wasted.length > 0 && <p className="plan-impact-warn">不會增加畢業學分：{wasted.join('、')}</p>}
      <p className="planning-empty">已把本學期修課中的課算進去。領域歸類沿用畢業檢核頁的設定。</p>
    </div>
  )
}
