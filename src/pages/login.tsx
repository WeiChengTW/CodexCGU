import { useEffect, useState, type FormEvent } from 'react'
import { ExternalLink, LogIn } from 'lucide-react'
import AppHeader from '../components/AppHeader.tsx'
import type { ProfileOptions, StudentProfile, SyncState } from '../sync-types.ts'

async function request<T>(action: string, body?: Record<string, unknown>): Promise<T> {
  const response = await fetch(`/api/auth/${action}`, body && {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(body),
  })
  const data = await response.json()
  if (!response.ok) throw new Error(data.error ?? '操作失敗，請再試一次。')
  return data as T
}

function ProfileForm({ sync, options, pending, onSave, onResync }: {
  sync: SyncState; options: ProfileOptions; pending: boolean
  onSave: (profile: StudentProfile) => void; onResync: (entryYear: number) => void
}) {
  const [departmentId, setDepartmentId] = useState(sync.profile?.departmentId ?? sync.suggestedProfile?.departmentId ?? 0)
  const [entryYear, setEntryYear] = useState(sync.profile?.entryYear ?? sync.suggestedProfile?.entryYear ?? 0)
  const years = options.departments.find(({ id }) => id === departmentId)?.years ?? []
  const selectedYear = years.includes(entryYear) ? entryYear : 0
  const needsEarlierTerms = selectedYear > 0 && sync.importedFromYear !== undefined && selectedYear < sync.importedFromYear

  function saveProfile(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    const fields = new FormData(event.currentTarget)
    onSave({ entryYear: selectedYear, departmentId, honors: fields.has('honors') })
  }

  return (
    <form className="profile-form" onSubmit={saveProfile}>
      <h2>確認學籍條件</h2>
      <p>畢業檢核依系所與入學年度套用該年度簡章。請確認下方資料。</p>
      <label>系所<select name="department" required value={departmentId || ''} onChange={(event) => setDepartmentId(Number(event.target.value))}>
        <option value="">請選擇系所</option>
        {options.departments.map(({ id, name }) => <option key={id} value={id}>{name}</option>)}
      </select></label>
      <label>入學年度<select name="year" required disabled={!departmentId} value={selectedYear || ''} onChange={(event) => setEntryYear(Number(event.target.value))}>
        <option value="">{departmentId ? '請選擇入學年度' : '請先選擇系所'}</option>
        {years.map((year) => <option key={year} value={year}>{year} 學年度</option>)}
      </select></label>
      <label className="profile-checkbox"><input name="honors" type="checkbox" defaultChecked={sync.profile?.honors} />有修讀榮譽學程</label>
      {needsEarlierTerms ? (
        <>
          <p role="status">目前紀錄從 {sync.importedFromYear} 學年度開始。請先補同步較早學期。</p>
          <button className="login-primary" type="button" disabled={pending} onClick={() => onResync(selectedYear)}>依更正後的入學年度重新同步</button>
        </>
      ) : (
        <button className="login-primary" type="submit" disabled={pending || !departmentId || !selectedYear}>儲存學籍條件</button>
      )}
    </form>
  )
}

export default function Login() {
  const [sync, setSync] = useState<SyncState | null>(null)
  const [options, setOptions] = useState<ProfileOptions | null>(null)
  const [pending, setPending] = useState(false)
  const [error, setError] = useState('')
  const waiting = sync?.status === 'waiting_for_login'

  useEffect(() => {
    let current = true
    void request<ProfileOptions>('options').then((result) => {
      if (current) setOptions(result)
    }).catch(() => {})
    return () => { current = false }
  }, [])

  useEffect(() => {
    if (pending) return
    let current = true
    let timer: number
    const load = async () => {
      try {
        const state = await request<SyncState>('status')
        if (!current) return
        setSync(state)
        if (state.status === 'waiting_for_login') timer = window.setTimeout(load, 1000)
      } catch {
        if (current) setError('無法取得同步狀態，請重新整理後再試。')
      }
    }
    void load()
    return () => { current = false; window.clearTimeout(timer) }
  }, [waiting, pending])

  async function submit(action: string, body: Record<string, unknown> = {}) {
    setPending(true)
    setError('')
    try {
      const state = await request<SyncState>(action, body)
      // 學籍條件存好就算登入完成，回首頁
      if (action === 'profile') return window.location.assign('/')
      setSync(state)
    } catch (cause) {
      setError(cause instanceof Error && cause.name !== 'SyntaxError' ? cause.message : '同步服務無法使用。請用 npm run dev 開啟本機網站。')
    } finally {
      setPending(false)
    }
  }

  return (
    <div className="app-shell">
      <AppHeader />
      <main className="login-main">
        <section className="login-panel" aria-labelledby="login-title">
          <h1 id="login-title">登入並同步修課紀錄</h1>
          <p>開始同步後，請在開啟的 Chrome 視窗登入校方 iCGU，並停留在修課紀錄頁。匯入的紀錄會儲存在本機。</p>
          {sync?.status !== 'waiting_for_login' && sync?.status !== 'complete' && (
            <button className="login-primary" type="button" disabled={pending || !sync}
              onClick={() => void submit('start')}>
              <LogIn size={17} aria-hidden="true" />{pending ? '處理中…' : '使用 iCGU 登入'}
            </button>
          )}
          {sync?.status === 'waiting_for_login' && (
            <button type="button" className="filter-toggle" disabled={pending} onClick={() => void submit('cancel')}>取消同步</button>
          )}
          {sync?.message && <p role={sync.status === 'error' ? 'alert' : 'status'}>{sync.message}</p>}
          {sync?.status === 'complete' && (options ? (
            <ProfileForm sync={sync} options={options} pending={pending}
              onSave={(profile) => void submit('profile', profile)}
              onResync={(entryYear) => void submit('start', { entryYear })} />
          ) : <p role="alert">無法載入學籍選項。請確認課程資料庫已放入專案，然後重新整理。</p>)}
          {error && <p role="alert">{error}</p>}
          <div className="login-demo">
            <a href="/plan">不登入，先排課表、模擬選課</a>
            <a href="https://catalog.cgu.edu.tw/stucourse" target="_blank" rel="noopener noreferrer">直接查看校方修課頁<ExternalLink size={15} aria-hidden="true" /><span className="sr-only">（另開分頁）</span></a>
          </div>
        </section>
      </main>
    </div>
  )
}
