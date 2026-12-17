import React from 'react'
import { createRoot } from 'react-dom/client'
import App from './App.jsx'
import './styles.css'
import './extras.css'
import './polish.css'
import './palette.css'
import './auth.css'
import './reference-palette.css'

createRoot(document.getElementById('root')).render(<React.StrictMode><App /></React.StrictMode>)
