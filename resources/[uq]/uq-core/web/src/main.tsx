import React from 'react'
import ReactDOM from 'react-dom/client'
import '@uq/kit/fonts'
import '@uq/kit/styles.css'
import '@fontsource/material-icons' // Config.Notify variants may use Material Icons names (icon = 'check_circle') ...
import '@fortawesome/fontawesome-free/css/fontawesome.min.css' // ... or Font Awesome classes (icon = 'fas fa-ambulance')
import '@fortawesome/fontawesome-free/css/solid.min.css'
import './index.css'
import App from './App'

ReactDOM.createRoot(document.getElementById('root')!).render(<React.StrictMode><App /></React.StrictMode>)
