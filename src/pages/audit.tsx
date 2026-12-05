import { useEffect, useState } from 'react'
import { ChevronRight, CircleAlert, CircleCheck, Lightbulb } from 'lucide-react'
import AppHeader from '../components/AppHeader.tsx'
import CourseDialog, { type CourseTarget } from '../components/CourseDialog.tsx'
import type { AuditResult } from '../sync-types.ts'

// 個人偏好（是否納入當期、領域手動歸類）只存在這台瀏覽器
function stored<T>(key: string, fallback: T): T {
  try {
    const value = localStorage.getItem(key)
    return value ? JSON.parse(value) as T : fallback
  } catch {
    return fallback
  }
}
function store(key: string, value: unknown) {
  try { localStorage.setItem(key, JSON.stringify(value)) } catch { /* 無痕模式等情況存不了，不影響使用 */ }
}

export default function Audit({ name }: { name: string }) {
  const [includeCurrent, setIncludeCurrent] = useState(() => stored('cgu-include-current', false))
  const [overrides, setOverrides] = useState<Record<string, string>>(() => stored('cgu-domain-overrides', {}))
  const [audit, setAudit] = useState<AuditResult | null>(null)
  const [error, setError] = useState('')
  const [course, setCourse] = useState<CourseTarget | null>(null)
  const courseLink = (name: string, target: CourseTarget) => (
    <button type="button" className="course-link" onClick={() => setCourse(target)}>{name}</button>
  )

  useEffect(() => {
    let current = true
    const query = new URLSearchParams({ current: includeCurrent ? '1' : '0', domains: JSON.stringify(overrides) })
    fetch(`/api/audit?${query}`)
      .then(async (response) => {
        const data = await response.json()
        if (!response.ok) throw new Error(data.error ?? '無法計算畢業學分。')
        if (current) { setAudit(data as AuditResult); setError('') }
      })
      .catch((cause: unknown) => { if (current) setError(cause instanceof Error ? cause.message : '無法計算畢業學分。') })
    return () => { current = false }
  }, [includeCurrent, overrides])

  const toggleCurrent = (value: boolean) => { setIncludeCurrent(value); store('cgu-include-current', value) }
  const chooseDomain = (key: string, domain: string) => {
    const next = { ...overrides }
    if (domain) next[key] = domain
    else delete next[key]
    setOverrides(next)
    store('cgu-domain-overrides', next)
  }

  const progress = audit ? Math.min(100, Math.round(audit.graduation.counted / audit.graduation.required * 100)) : 0

  return (
    <div className="app-shell">
      <AppHeader name={name} />
      <main className="audit-main">
        {error && <p className="audit-error" role="alert">{error} <a href="/login">前往同步</a></p>}
        {!audit && !error && <p role="status">正在計算畢業學分…</p>}
        {audit && (
          <>
            <section className="audit-summary" aria-labelledby="audit-title">
              <div>
                <h1 id="audit-title">畢業學分進度</h1>
                <p className="page-lede">
                  {audit.profile.departmentName}・{audit.profile.entryYear} 學年度入學{audit.profile.honors ? '・榮譽學程' : ''}
                </p>
              </div>
              <div className="audit-total">
                <strong>{audit.graduation.counted}<span> / {audit.graduation.required}</span></strong>
                <span>已採計學分{audit.graduation.inProgress ? `（含修課中 ${audit.graduation.inProgress}）` : ''}</span>
                <div className="audit-bar" role="progressbar" aria-label="畢業學分進度" aria-valuenow={progress} aria-valuemin={0} aria-valuemax={100}><span style={{ width: `${progress}%` }} /></div>
              </div>
              {audit.currentTerm && (
                <label className="profile-checkbox audit-toggle">
                  <input type="checkbox" checked={includeCurrent} onChange={(event) => toggleCurrent(event.target.checked)} />
                  把 {audit.currentTerm} 修課中的課程也算進去（假設都會通過）
                </label>
              )}
            </section>

            <div className="audit-grid">
              <section className="audit-card" aria-labelledby="bucket-title">
                <h2 id="bucket-title">各類學分</h2>
                <p className="audit-note bucket-hint">點類別可展開計算明細。</p>
                <div className="bucket-list">
                  {audit.buckets.map((bucket) => {
                    const percent = bucket.required ? Math.min(100, Math.round(bucket.counted / bucket.required * 100)) : 100
                    const overflow = Math.round(bucket.items.filter((item) => item.overflow).reduce((sum, item) => sum + item.credits, 0) * 100) / 100
                    const missing = bucket.key === 'required' ? audit.missingRequired : []
                    return (
                      <details key={bucket.key} className={bucket.key === 'external' ? 'bucket is-sub' : 'bucket'}>
                        <summary>
                          <ChevronRight size={16} aria-hidden="true" className="bucket-chevron" />
                          <span className="bucket-label">{bucket.label}</span>
                          <span className="bucket-figure">
                            <strong>{bucket.counted}</strong> / {bucket.required}
                          </span>
                          <span className="bucket-state">
                            {bucket.key === 'external'
                              ? <span className="bucket-cap">上限</span>
                              : bucket.remaining || bucket.pendingRequirement || bucket.ownElective?.remaining
                              ? <span className="audit-missing">{bucket.remaining ? `缺 ${bucket.remaining}` : bucket.ownElective?.remaining ? '本系選修不足' : '缺必修領域'}</span>
                              : <CircleCheck size={16} aria-label="已完成" className="audit-ok" />}
                          </span>
                          <span className="bucket-bar" aria-hidden="true"><span style={{ width: `${percent}%` }} /></span>
                        </summary>
                        <div className="bucket-body">
                          {bucket.ownElective && (
                            <p className="audit-note">
                              本系選修 {bucket.ownElective.counted} / {bucket.ownElective.required} 學分
                              {bucket.ownElective.remaining > 0 && `，還缺 ${bucket.ownElective.remaining} 學分`}
                            </p>
                          )}
                          {bucket.pendingRequirement && <p className="audit-note">尚需修習 {bucket.pendingRequirement}，各至少一門。</p>}
                          {bucket.items.length === 0 && missing.length === 0
                            ? <p className="audit-note">還沒有課程採計在這一類。</p>
                            : (
                              <table className="audit-table bucket-table">
                                <caption className="sr-only">{bucket.label}計算明細</caption>
                                <thead><tr><th scope="col">學期</th><th scope="col">課程</th><th scope="col">採計</th><th scope="col">說明</th></tr></thead>
                                <tbody>
                                  {bucket.items.map((item, index) => (
                                    <tr key={`${item.term}-${item.name}-${index}`} className={item.overflow ? 'is-overflow' : item.status === 'in_progress' ? 'is-current' : undefined}>
                                      <td className="bucket-term">{item.term}</td>
                                      <th scope="row">{courseLink(item.name, item.sectionId ? { section: item.sectionId } : { name: item.name })}</th>
                                      <td className="bucket-credits">{item.overflow ? <s>{item.credits}</s> : item.credits}</td>
                                      <td>
                                        {item.status === 'in_progress' && <span className="tag tag-current">修課中</span>}
                                        {item.note && <span className={item.overflow ? 'tag tag-overflow' : 'tag'}>{item.note}</span>}
                                      </td>
                                    </tr>
                                  ))}
                                  {missing.map((course) => (
                                    <tr key={course.name} className="is-missing">
                                      <td className="bucket-term">大{course.gradeYear}{course.semester}</td>
                                      <th scope="row">{courseLink(course.name, course)}</th>
                                      <td className="bucket-credits">{course.credits}</td>
                                      <td><span className="tag tag-overflow">尚未修</span></td>
                                    </tr>
                                  ))}
                                </tbody>
                                <tfoot>
                                  <tr>
                                    <td />
                                    <th scope="row">合計採計</th>
                                    <td className="bucket-credits">{bucket.counted}</td>
                                    <td>
                                      上限 {bucket.required}
                                      {bucket.inProgress ? `・含修課中 ${bucket.inProgress}` : ''}
                                      {overflow ? `・超修 ${overflow} 不計` : ''}
                                    </td>
                                  </tr>
                                </tfoot>
                              </table>
                            )}
                        </div>
                      </details>
                    )
                  })}
                </div>
                {audit.missingRequired.length > 0 && (
                  <p className="audit-note"><strong>尚未修的必修：</strong>{audit.missingRequired.map((course) => `${course.name}（大${course.gradeYear}${course.semester}）`).join('、')}</p>
                )}
                <p className="audit-note"><strong>通識多元領域：</strong>已修 {audit.multiDomains.taken.length} 個（至少 {audit.multiDomains.needed} 個）：{audit.multiDomains.taken.join('、') || '尚無'}</p>
              </section>

              {audit.domains && (
                <section className="audit-card" aria-labelledby="domain-title">
                  <h2 id="domain-title">系選修領域</h2>
                  <p className="audit-note">
                    至少 {audit.domains.minCount} 個領域、每個領域 {audit.domains.minCredits} 學分。跨領域的課只能算一個領域，系統已自動配成最容易達標的組合，你也可以自己改。
                  </p>
                  <ul className="domain-totals">
                    {audit.domains.totals.map(({ domain, credits }) => (
                      <li key={domain} className={credits >= audit.domains!.minCredits ? 'is-done' : undefined}>
                        <span>{domain}</span><strong>{credits}<small> / {audit.domains!.minCredits}</small></strong>
                      </li>
                    ))}
                  </ul>
                  <p className={audit.domains.satisfied ? 'audit-status is-done' : 'audit-status'}>
                    {audit.domains.satisfied ? <CircleCheck size={16} aria-hidden="true" /> : <CircleAlert size={16} aria-hidden="true" />}
                    {audit.domains.satisfied ? '領域要求已達成' : '領域要求尚未達成'}
                  </p>
                  <table className="audit-table">
                    <thead><tr><th scope="col">課程</th><th scope="col">學分</th><th scope="col">歸入領域</th></tr></thead>
                    <tbody>
                      {audit.domains.courses.map((course) => (
                        <tr key={`${course.term}-${course.key}`}>
                          <th scope="row">{course.name}<small>{course.term}{course.status === 'in_progress' ? '・修課中' : ''}</small></th>
                          <td>{course.credits}</td>
                          <td>
                            {course.options.length > 1 ? (
                              <select aria-label={`${course.name} 歸入領域`} value={course.source === 'user' ? course.domain : ''}
                                onChange={(event) => chooseDomain(course.key, event.target.value)}>
                                <option value="">自動（{course.source === 'auto' ? course.domain : '最佳配置'}）</option>
                                {course.options.map((domain) => <option key={domain} value={domain}>{domain}</option>)}
                              </select>
                            ) : course.domain}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </section>
              )}

              <section className="audit-card audit-wide" aria-labelledby="suggest-title">
                <h2 id="suggest-title"><Lightbulb size={18} aria-hidden="true" />選課建議</h2>
                <p className="audit-note"><a href="/plan">到選課模擬排課表</a>：會標出這些課這學期有沒有開，並提醒衝堂與重複修課。</p>
                {audit.suggestions.length === 0 && audit.missingRequired.length === 0 && <p className="audit-note">依目前規則，學分都已修滿。</p>}
                {audit.missingRequired.length > 0 && (
                  <div className="suggest-group">
                    <h3>先修完必修</h3>
                    <ul>{audit.missingRequired.map((course) => <li key={`${course.name}-${course.gradeYear}-${course.semester}`}>{courseLink(course.name, course)}<small>{course.credits} 學分・大{course.gradeYear}{course.semester}</small></li>)}</ul>
                  </div>
                )}
                {audit.suggestions.map((group) => (
                  <div className="suggest-group" key={group.label}>
                    <h3>{group.label}{group.remaining ? <small>還缺 {group.remaining} 學分</small> : null}</h3>
                    <ul>{group.courses.map((course) => <li key={course.name}>{courseLink(course.name, course)}<small>{course.credits ? `${course.credits} 學分` : ''}{course.note ? `・${course.note}` : ''}</small></li>)}</ul>
                  </div>
                ))}
                <p className="audit-note">建議課程來自科目表；點課名可查本學期是否開課與詳細資料（資料來自 iCGU）。</p>
              </section>

              {(audit.overflow.length > 0 || audit.unclassified.length > 0 || audit.failed.length > 0 || audit.possibleMatches.length > 0) && (
                <section className="audit-card" aria-labelledby="warn-title">
                  <h2 id="warn-title">注意</h2>
                  {audit.possibleMatches.length > 0 && (
                    <div className="suggest-group">
                      <h3>可能是同一門課，請確認</h3>
                      <p className="audit-note">科目表的必修名稱和你修過的課不同，系統沒有算成必修。若是同一門，實際上不用再修。</p>
                      <ul>{audit.possibleMatches.map((match, index) => <li key={index}>{match.taken}<small>{match.term}・{match.credits} 學分・可能就是必修「{match.required}」</small></li>)}</ul>
                    </div>
                  )}
                  {audit.overflow.length > 0 && (
                    <div className="suggest-group">
                      <h3>超修、不計入畢業學分</h3>
                      <ul>{audit.overflow.map((item, index) => <li key={index}>{item.name}<small>{item.term}・{item.credits} 學分超出「{item.bucket}」上限</small></li>)}</ul>
                    </div>
                  )}
                  {audit.unclassified.length > 0 && (
                    <div className="suggest-group">
                      <h3>規則庫找不到、暫不計入</h3>
                      <ul>{audit.unclassified.map((course, index) => <li key={index}>{course.name}<small>{course.term}・{course.credits} 學分</small></li>)}</ul>
                    </div>
                  )}
                  {audit.failed.length > 0 && (
                    <div className="suggest-group">
                      <h3>未通過</h3>
                      <ul>{audit.failed.map((course, index) => <li key={index}>{course.name}<small>{course.term}</small></li>)}</ul>
                    </div>
                  )}
                </section>
              )}

              {audit.notes.length > 0 && (
                <section className="audit-card" aria-labelledby="notes-title">
                  <h2 id="notes-title">需要自行確認的規定</h2>
                  <ul className="audit-notes">{audit.notes.map((note) => <li key={note}>{note}</li>)}</ul>
                </section>
              )}
            </div>
          </>
        )}
      </main>
      <CourseDialog target={course} onClose={() => setCourse(null)} />
    </div>
  )
}
