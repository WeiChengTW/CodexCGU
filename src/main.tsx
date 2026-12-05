import { StrictMode, useEffect, useState } from 'react'
import { createRoot } from 'react-dom/client'
import Audit from './pages/audit.tsx'
import CourseSelector from './pages/course-selector.tsx'
import Login from './pages/login.tsx'
import './App.css'

function App() {
  const [me, setMe] = useState<{ name: string; loggedIn: boolean; canRestore?: boolean } | null>(null)
  useEffect(() => {
    fetch('/api/me').then((response) => response.json()).then(setMe).catch(() => setMe({ name: '', loggedIn: false }))
  }, [])
  if (/^\/login\/?$/.test(window.location.pathname)) return <Login signedIn={me?.loggedIn} canRestore={me?.canRestore} />
  if (!me) return null
  // 排課表不需要修課紀錄，沒登入也能用；登入後才會標出畢業還缺的課
  if (/^\/plan\/?$/.test(window.location.pathname)) return <CourseSelector name={me.loggedIn ? me.name : undefined} />
  return me.loggedIn ? <Audit name={me.name} /> : <Login canRestore={me.canRestore} />
}

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
  </StrictMode>,
)
