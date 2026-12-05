import { useEffect, useRef, useState } from 'react'
import { ArrowLeft, ExternalLink, X } from 'lucide-react'
import type { CourseSection } from '../sync-types.ts'

export type CourseTarget = { section: string } | { name: string; codes?: string[]; providers?: string[] }

type Loaded =
  | { kind: 'loading' }
  | { kind: 'error'; message: string }
  | { kind: 'detail'; section: CourseSection; back?: Extract<Loaded, { kind: 'list' }> }
  | { kind: 'list'; term: string; latestTerm: string; approximate: boolean; sections: CourseSection[] }

const syllabus: [keyof CourseSection, string][] = [
  ['intro', '課程簡介'], ['objective', '教學目標'], ['pedagogy', '教學方法'], ['scoring', '評分方式'],
  ['textbook', '教科書'], ['reference', '參考書目'], ['lecture', '上課平台'], ['officeHour', 'Office hour'], ['annotation', '備註'],
]

async function load(target: CourseTarget): Promise<Loaded> {
  const query = 'section' in target ? new URLSearchParams({ section: target.section }) : new URLSearchParams({ name: target.name })
  if ('name' in target) {
    for (const code of target.codes ?? []) query.append('code', code)
    for (const provider of target.providers ?? []) query.append('provider', provider)
  }
  const response = await fetch(`/api/course?${query}`)
  const data = await response.json()
  if (!response.ok) return { kind: 'error', message: data.error ?? '無法載入課程資料。' }
  if ('section' in target) return { kind: 'detail', section: data as CourseSection }
  const list = { kind: 'list' as const, ...(data as { term: string; latestTerm: string; approximate: boolean; sections: CourseSection[] }) }
  // 只有最新學期、名稱完全相同、只開一班時才直接顯示詳細資料，其他情況先說明再讓使用者選
  return list.sections.length === 1 && !list.approximate && list.term === list.latestTerm ? { kind: 'detail', section: list.sections[0] } : list
}

// 課程詳細資料：內容即時取自 iCGU 官方課程查詢 API，只是用本站版面呈現
export default function CourseDialog({ target, onClose }: { target: CourseTarget | null; onClose: () => void }) {
  const dialog = useRef<HTMLDialogElement>(null)
  const [state, setState] = useState<Loaded>({ kind: 'loading' })

  useEffect(() => {
    if (!target) return
    let current = true
    setState({ kind: 'loading' })
    dialog.current?.showModal()
    load(target).then((result) => { if (current) setState(result) })
      .catch(() => { if (current) setState({ kind: 'error', message: '無法連線到校方課程查詢，請稍後再試。' }) })
    return () => { current = false }
  }, [target])

  const title = state.kind === 'detail' ? state.section.name : target && 'name' in target ? target.name : '課程詳細資料'

  return (
    <dialog ref={dialog} className="course-dialog" aria-labelledby="course-dialog-title" onClose={onClose}
      onClick={(event) => { if (event.target === dialog.current) dialog.current.close() }}>
      <div className="course-dialog-inner">
        <header className="course-dialog-head">
          <div>
            <h2 id="course-dialog-title">{title}</h2>
            {state.kind === 'detail' && <p>{state.section.englishName}</p>}
          </div>
          <button type="button" className="clear-search" aria-label="關閉" onClick={() => dialog.current?.close()}><X size={18} aria-hidden="true" /></button>
        </header>

        {state.kind === 'loading' && <p role="status">正在向校方查詢…</p>}
        {state.kind === 'error' && <p role="alert">{state.message}</p>}

        {state.kind === 'list' && (state.sections.length === 0
          ? <p>{state.latestTerm} 與前一學期都查不到這門課。也可能是開課名稱和科目表不同，可到 iCGU 用關鍵字查詢。</p>
          : (
            <>
              {state.term !== state.latestTerm && <p className="course-notice">最新學期 {state.latestTerm} 沒有開這門課。以下是 {state.term} 的開課，供安排下學期參考。</p>}
              {state.approximate && <p className="course-notice">找不到名稱完全相同的課，以下是名稱相近的課程，請確認是否為同一門。</p>}
              <p className="audit-note">{state.term} 學期共 {state.sections.length} 班，選一班看詳細資料。</p>
              <ul className="section-list">
                {state.sections.map((section) => (
                  <li key={section.sectionId}>
                    <button type="button" onClick={() => setState({ kind: 'detail', section, back: state })}>
                      <strong>{state.approximate ? `${section.name}・` : ''}{section.instructor || '未定'}</strong>
                      <span>{section.time || '時間未定'}</span>
                      <small>{section.sectionId}・{section.department}・{section.enrolled}/{section.maxEnrollment} 人</small>
                    </button>
                  </li>
                ))}
              </ul>
            </>
          ))}

        {state.kind === 'detail' && (
          <>
            {state.back && (
              <button type="button" className="planning-filter-toggle" onClick={() => setState(state.back!)}>
                <ArrowLeft size={15} aria-hidden="true" />其他班級
              </button>
            )}
            <dl className="course-facts">
              <div><dt>學年/學期</dt><dd>{state.section.term.replace('-', ' / ')}</dd></div>
              <div><dt>開課序號</dt><dd>{state.section.sectionId}</dd></div>
              <div><dt>科目代號（學分）</dt><dd>{state.section.code}（{state.section.credits}）</dd></div>
              <div><dt>授課教師</dt><dd>{state.section.instructor || '未定'}</dd></div>
              <div><dt>開課單位</dt><dd>{state.section.department}</dd></div>
              <div><dt>年級</dt><dd>{state.section.year || '—'}</dd></div>
              <div><dt>上課時間</dt><dd>{state.section.time || '未定'}</dd></div>
              <div><dt>修課人數</dt><dd>{state.section.enrolled} 人（限 {state.section.minEnrollment}~{state.section.maxEnrollment}）</dd></div>
              {state.section.category && <div><dt>類別</dt><dd>{state.section.category}</dd></div>}
              {state.section.language && <div><dt>授課語言</dt><dd>{state.section.language}</dd></div>}
            </dl>
            {syllabus.filter(([key]) => state.section[key]).map(([key, label]) => (
              <section key={key} className="course-syllabus">
                <h3>{label}</h3>
                <p>{String(state.section[key])}</p>
              </section>
            ))}
            {state.section.instructor && (
              <a className="course-official" href={`https://catalog.cgu.edu.tw/course?t=${btoa(encodeURIComponent(state.section.instructor))}`} target="_blank" rel="noopener noreferrer">
                在 iCGU 查看這位老師的開課<ExternalLink size={14} aria-hidden="true" /><span className="sr-only">（另開分頁）</span>
              </a>
            )}
          </>
        )}
      </div>
    </dialog>
  )
}
