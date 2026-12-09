import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { App } from './App'
import { migrateLegacyStorage } from './lib/migrateStorage'
import { initDensity } from './state/layout'
import { initTheme } from './state/theme'
import './styles/app.css'
import './styles/features.css'

migrateLegacyStorage() // before anything reads stored preferences
initTheme()
initDensity()
createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
  </StrictMode>,
)
