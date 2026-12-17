import { useState } from 'react'
import { X } from 'lucide-react'

export default function CreateProjectModal({ onClose, onCreate }) {
  const [form, setForm] = useState({ title: '', description: '', category: 'Community', problem: '', visibility: 'private' })
  const submit = e => { e.preventDefault(); if (form.title.trim()) onCreate(form) }
  return <div className="modal-backdrop" onMouseDown={e => e.target === e.currentTarget && onClose()}><form className="modal" onSubmit={submit}>
    <button type="button" className="modal-close" onClick={onClose}><X size={19}/></button><div className="eyebrow">A new beginning</div><h2>Create a project</h2><p className="modal-intro">Start with a challenge you care about. You can shape the rest as you go.</p>
    <label>Project name<input required maxLength="90" placeholder="e.g. A greener school lunch" value={form.title} onChange={e => setForm({...form,title:e.target.value})}/></label>
    <label>What problem are you exploring?<textarea rows="3" placeholder="Who is affected, and what would you like to understand?" value={form.problem} onChange={e => setForm({...form,problem:e.target.value})}/></label>
    <div className="form-row"><label>Domain<select value={form.category} onChange={e => setForm({...form,category:e.target.value})}>{['Community','Sustainability','Wellbeing','Education','Food systems','Technology','Other'].map(x=><option key={x}>{x}</option>)}</select></label><label>Visibility<select value={form.visibility} onChange={e => setForm({...form,visibility:e.target.value})}><option value="private">Private</option><option value="public">Public</option></select></label></div>
    <label>Short description<textarea rows="2" placeholder="A sentence about the project" value={form.description} onChange={e => setForm({...form,description:e.target.value})}/></label>
    <div className="modal-actions"><button type="button" className="btn-secondary" onClick={onClose}>Cancel</button><button type="submit" className="btn-primary">Create project <span>→</span></button></div>
  </form></div>
}
