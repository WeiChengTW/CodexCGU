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

export default function Login({ signedIn = false, canRestore = false }: { signedIn?: boolean; canRestore?: boolean }) {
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
        if (state.status === 'restored') return window.location.assign('/')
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
      if (action === 'profile' || action === 'restore') return window.location.assign('/')
      setSync(state)
    } catch (cause) {
      setError(cause instanceof Error && cause.name !== 'SyntaxError' ? cause.message : '同步服務無法使用。請用 npm run dev 開啟本機網站。')
    } finally {
      setPending(false)
    }
  }

  function saveProfile(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    const fields = new FormData(event.currentTarget)
    const profile: StudentProfile = {
      entryYear: Number(fields.get('year')),
      departmentId: Number(fields.get('department')),
      honors: fields.has('honors'),
    }
    void submit('profile', profile)
  }

  return (
    <div className="app-shell">
      <AppHeader />
      <main className="login-main">
        <section className="login-panel" aria-labelledby="login-title">
          <h1 id="login-title">登入並同步修課紀錄</h1>
          <p>開始同步後，請在開啟的 Chrome 視窗登入校方 iCGU，並停留在修課紀錄頁。匯入的紀錄會儲存在本機。</p>
          {sync?.status !== 'waiting_for_login' && sync?.status !== 'complete' && (
            <>
              {canRestore && sync?.status === 'idle' && (
                <button className="login-primary" type="button" disabled={pending} onClick={() => void submit('restore')}>
                  使用上次儲存的資料
                </button>
              )}
              <button className={canRestore ? 'filter-toggle' : 'login-primary'} type="button" disabled={pending || !sync}
                onClick={() => void submit('start', { refresh: signedIn })}>
                <LogIn size={17} aria-hidden="true" />{pending ? '處理中…' : signedIn ? '重新同步 iCGU' : '使用 iCGU 登入'}
              </button>
            </>
          )}
          {sync?.status === 'waiting_for_login' && (
            <button type="button" className="filter-toggle" disabled={pending} onClick={() => void submit('cancel')}>取消同步</button>
          )}
          {sync?.message && <p role={sync.status === 'error' ? 'alert' : 'status'}>{sync.message}</p>}
          {sync?.status === 'complete' && (options ? (
            <form className="profile-form" onSubmit={saveProfile}>
              <h2>確認學籍條件</h2>
              <p>請確認入學年度及系所，有誤時可直接更改。</p>
              <label>入學年度<select name="year" required defaultValue={sync.profile?.entryYear ?? sync.suggestedProfile?.entryYear ?? ''}>
                <option value="">請選擇入學年度</option>
                {options.years.map((year) => <option key={year} value={year}>{year} 學年度</option>)}
              </select></label>
              <label>系所<select name="department" required defaultValue={sync.profile?.departmentId ?? sync.suggestedProfile?.departmentId ?? ''}>
                <option value="">請選擇系所</option>
                {options.departments.map(({ id, name }) => <option key={id} value={id}>{name}</option>)}
              </select></label>
              <label className="profile-checkbox"><input name="honors" type="checkbox" defaultChecked={sync.profile?.honors} />有修讀榮譽學程</label>
              <button className="login-primary" type="submit" disabled={pending}>儲存學籍條件</button>
              {sync.profile && sync.importedFromYear && sync.profile.entryYear !== sync.importedFromYear && (
                <button className="filter-toggle" type="button" disabled={pending}
                  onClick={() => void submit('start', { entryYear: sync.profile?.entryYear })}>
                  依更正後的入學年度重新同步
                </button>
              )}
            </form>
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
