import { useState } from 'react'
import { Sparkles, X } from 'lucide-react'
import { hasSupabase, supabase } from '../lib/supabase.js'

export default function AuthModal({ onClose, onMessage }) {
  const [mode, setMode] = useState('sign in'), [email, setEmail] = useState(''), [password, setPassword] = useState(''), [name, setName] = useState(''), [busy, setBusy] = useState(false), [error, setError] = useState('')
  const submit = async e => {
    e.preventDefault(); setBusy(true); setError('')
    try {
      const result = mode === 'sign in'
        ? await supabase.auth.signInWithPassword({ email, password })
        : await supabase.auth.signUp({ email, password, options: { data: { full_name: name, role: 'student' } } })
      if (result.error) throw result.error
      onMessage(mode === 'sign in' ? 'Welcome back to ProSpace.' : 'Check your inbox to confirm your account.')
      if (mode === 'sign in') onClose()
    } catch (err) { setError(err.message || 'Something went wrong. Try again.') } finally { setBusy(false) }
  }
  return <div className="modal-backdrop" onMouseDown={e=>e.target===e.currentTarget&&onClose()}><div className="modal auth-modal"><button className="modal-close" onClick={onClose}><X size={19}/></button><div className="auth-mark"><Sparkles size={19}/></div><div className="eyebrow">A SPACE TO THINK, MAKE, AND GROW</div><h2>{mode==='sign in'?'Welcome back.':'Let’s get started.'}</h2><p className="modal-intro">{mode==='sign in'?'Pick up where your curiosity left off.':'Create a student account and start your design journey.'}</p>{!hasSupabase?<div className="auth-demo"><b>Demo workspace</b><span>Connect your Supabase project in <code>.env.local</code> to enable account sign in.</span><button className="btn-primary" onClick={()=>{onMessage('You’re already exploring the ProSpace demo.');onClose()}}>Continue exploring</button></div>:<form onSubmit={submit}>{mode==='sign up'&&<label>Your name<input required value={name} onChange={e=>setName(e.target.value)} placeholder="Name"/></label>}<label>Email address<input type="email" required value={email} onChange={e=>setEmail(e.target.value)} placeholder="you@example.com" autoComplete="email"/></label><label>Password<input type="password" required minLength="8" value={password} onChange={e=>setPassword(e.target.value)} placeholder="At least 8 characters" autoComplete={mode==='sign in'?'current-password':'new-password'}/></label>{error&&<p className="auth-error">{error}</p>}<button className="btn-primary auth-submit" disabled={busy}>{busy?'One moment…':mode==='sign in'?'Sign in':'Create account'}</button><p className="auth-terms">By continuing, you agree to follow your school’s guidelines for using ProSpace.</p></form>}<div className="auth-switch">{mode==='sign in'?<>New to ProSpace? <button onClick={()=>setMode('sign up')}>Create an account</button></>:<>Already have an account? <button onClick={()=>setMode('sign in')}>Sign in</button></>}</div></div></div>
}
