import { ArrowUpRight, Bookmark, Heart, MoreHorizontal, Users } from 'lucide-react'
import { useState } from 'react'

export default function ProjectCard({ project, onOpen, community = false }) {
  const phases = ['Empathize', 'Define', 'Ideate', 'Prototype']
  const [liked,setLiked]=useState(()=>JSON.parse(localStorage.getItem(`prospace-like-${project.id}`)||'false'))
  const [saved,setSaved]=useState(()=>JSON.parse(localStorage.getItem(`prospace-save-${project.id}`)||'false'))
  const [likes,setLikes]=useState(project.likes||12)
  const toggleLike=e=>{e.stopPropagation();const next=!liked;setLiked(next);setLikes(n=>n+(next?1:-1));localStorage.setItem(`prospace-like-${project.id}`,JSON.stringify(next))}
  const toggleSave=e=>{e.stopPropagation();const next=!saved;setSaved(next);localStorage.setItem(`prospace-save-${project.id}`,JSON.stringify(next))}
  return <article className="project-card" onClick={() => onOpen(project)} role="button" tabIndex="0" onKeyDown={e => e.key === 'Enter' && onOpen(project)}>
    <div className="project-cover" style={{ backgroundImage: `linear-gradient(180deg,rgba(20,28,46,.04),rgba(20,28,46,.48)),url(https://images.unsplash.com/${project.image}?auto=format&fit=crop&w=920&q=80)` }}>
      <span className={`category-pill ${project.accent}`}>{project.category}</span><button className="cover-menu" aria-label="Project options" onClick={e => e.stopPropagation()}><MoreHorizontal size={19}/></button>
    </div>
    <div className="project-body"><div className="project-heading"><h3>{project.title}</h3><span className={`status-dot ${project.status === 'Completed' ? 'done' : ''}`} title={project.status}/></div>
      <p>{project.description}</p><div className="project-meta"><span><Users size={14}/>{project.team?.length || 1} members</span><span>{project.updated}</span></div>
      <div className="project-progress"><div className="progress-label"><span>{phases[project.phase - 1]}</span><span>{project.progress}%</span></div><div className="progress-track"><div style={{ width: `${project.progress}%` }}/></div></div>
      <div className="card-bottom"><button className="open-link" onClick={e => {e.stopPropagation(); onOpen(project)}}>Open workspace <ArrowUpRight size={15}/></button>{community&&<div className="community-actions"><button className={liked?'liked':''} onClick={toggleLike} aria-label={liked?'Unlike project':'Like project'}><Heart size={14} fill={liked?'currentColor':'none'}/><span>{likes}</span></button><button className={saved?'saved':''} onClick={toggleSave} aria-label={saved?'Remove bookmark':'Bookmark project'}><Bookmark size={14} fill={saved?'currentColor':'none'}/></button></div>}</div>
    </div>
  </article>
}
