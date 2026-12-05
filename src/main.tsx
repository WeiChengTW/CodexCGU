import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import CourseSelector from './pages/course-selector.tsx'
import Login from './pages/login.tsx'
import './App.css'

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    {/^\/login\/?$/.test(window.location.pathname) ? <Login /> : <CourseSelector />}
  </StrictMode>,
)
