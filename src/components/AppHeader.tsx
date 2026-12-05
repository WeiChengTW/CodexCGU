import { useState } from 'react'
import { CalendarDays, GraduationCap, LogIn, LogOut, RefreshCw, UserRound } from 'lucide-react'

async function logout() {
  if (!window.confirm('登出會清除登入狀態，已儲存的修課與學分資料會留在本機。確定要登出嗎？')) return false
  const response = await fetch('/api/auth/logout', { method: 'POST' })
  if (!response.ok) {
    window.alert((await response.json().catch(() => ({}))).error ?? '登出失敗，請再試一次。')
    return false
  }
  try {
    localStorage.removeItem('cgu-include-current')
    localStorage.removeItem('cgu-domain-overrides')
    localStorage.removeItem('cgu-plan')
  } catch { /* 瀏覽器偏好無法清除時，後端登入仍已撤銷 */ }
  window.location.assign('/')
  return true
}

export default function AppHeader({ name }: { name?: string }) {
  const [pending, setPending] = useState(false)
  const onPlan = /^\/plan/.test(window.location.pathname)
  const tabs = [
    { href: '/', current: !onPlan, icon: name === undefined ? LogIn : GraduationCap, label: name === undefined ? '登入同步' : '畢業檢核', hint: name === undefined ? '匯入修課紀錄' : '還缺哪些學分' },
    { href: '/plan', current: onPlan, icon: CalendarDays, label: '選課模擬', hint: '排課表、查衝堂' },
  ]
  return (
    <>
    <header className="app-header">
      <a className="brand" href="/" aria-label="CGU 選課規劃首頁">
        <span className="brand-mark" aria-hidden="true">CGU</span>
        <span><strong>選課規劃</strong><small>長庚大學</small></span>
      </a>
      <div className="header-status">
        {name !== undefined && (<>
          <span className="header-user"><UserRound size={16} aria-hidden="true" />{name || '已登入'}</span>
          <a className="header-login" href="/login"><RefreshCw size={15} aria-hidden="true" />重新同步</a>
          <button className="header-login header-logout" type="button" disabled={pending}
            onClick={() => {
              setPending(true)
              void logout().catch(() => window.alert('登出失敗，請再試一次。')).finally(() => setPending(false))
            }}>
            <LogOut size={15} aria-hidden="true" />登出
          </button>
        </>)}
      </div>
    </header>
    <nav className="app-tabs" aria-label="主要頁面">
      {tabs.map(({ href, current, icon: Icon, label, hint }) => (
        <a key={href} href={href} aria-current={current ? 'page' : undefined}>
          <Icon size={20} aria-hidden="true" />
          <span><strong>{label}</strong><small>{hint}</small></span>
        </a>
      ))}
    </nav>
    </>
  )
}
