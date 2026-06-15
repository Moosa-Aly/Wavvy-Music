import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import 'material-symbols/outlined.css'
import './index.css'
import App from './App.jsx'

// Tag body so CSS can adapt for Electron's frameless window
if (window.wavvyElectron) {
  document.body.classList.add('is-electron');
  document.body.setAttribute('data-ui-scale-mode', 'fill');
}

createRoot(document.getElementById('root')).render(
  <StrictMode>
    <App />
  </StrictMode>,
)
