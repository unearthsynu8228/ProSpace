-- ProSpace starter schema. Enable Row Level Security on every user-owned table.
create extension if not exists pgcrypto;
create type public.user_role as enum ('student','tutor');
create type public.phase_status as enum ('not_started','in_progress','completed');
create type public.review_status as enum ('submitted','in_review','approved','needs_improvement');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '', avatar_url text, institution text, department text,
  role public.user_role not null default 'student', created_at timestamptz not null default now()
);
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path=public as $$
begin
  insert into public.profiles(id,full_name,role)
  values(new.id,coalesce(new.raw_user_meta_data->>'full_name',''),'student')
  on conflict(id) do nothing;
  return new;
end;
$$;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();
create or replace function public.prevent_self_role_change()
returns trigger language plpgsql security definer set search_path=public as $$
begin
  if new.role <> old.role and coalesce(auth.jwt()->>'role','') <> 'service_role' then
    raise exception 'Profile roles can only be changed by an administrator';
  end if;
  return new;
end;
$$;
create trigger profiles_role_guard before update on public.profiles
for each row execute procedure public.prevent_self_role_change();
create table public.projects (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references public.profiles(id) on delete cascade,
  title text not null, problem_statement text default '', description text default '', category text default 'Other',
  thumbnail_url text, visibility text not null default 'private' check (visibility in ('private','public')),
  status text not null default 'active' check (status in ('active','completed','archived')),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.project_members (
  project_id uuid references public.projects(id) on delete cascade, user_id uuid references public.profiles(id) on delete cascade,
  member_role text not null default 'editor' check (member_role in ('owner','editor','viewer')), added_at timestamptz not null default now(),
  primary key(project_id,user_id)
);
create table public.project_phases (
  id uuid primary key default gen_random_uuid(), project_id uuid not null references public.projects(id) on delete cascade,
  phase text not null check (phase in ('empathize','define','ideate','prototype')), status public.phase_status not null default 'not_started',
  submitted_at timestamptz, completed_at timestamptz, unique(project_id,phase)
);
create table public.phase_documentation (
  id uuid primary key default gen_random_uuid(), phase_id uuid not null references public.project_phases(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade, section text not null, title text not null default '', content text not null default '',
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.resources (
  id uuid primary key default gen_random_uuid(), project_id uuid not null references public.projects(id) on delete cascade,
  phase_id uuid references public.project_phases(id) on delete set null, uploader_id uuid not null references public.profiles(id) on delete cascade,
  storage_path text not null, filename text not null, mime_type text, description text default '', created_at timestamptz not null default now()
);
create table public.ideas (
  id uuid primary key default gen_random_uuid(), phase_id uuid not null references public.project_phases(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade, title text not null, description text default '', selected boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.milestones (
  id uuid primary key default gen_random_uuid(), project_id uuid not null references public.projects(id) on delete cascade,
  phase text not null check (phase in ('empathize','define','ideate','prototype')), title text not null, due_at timestamptz,
  completed_at timestamptz, created_by uuid not null references public.profiles(id) on delete cascade, created_at timestamptz not null default now()
);
create table public.tutor_assignments (
  project_id uuid references public.projects(id) on delete cascade, tutor_id uuid not null references public.profiles(id) on delete cascade,
  assigned_at timestamptz not null default now(), primary key(project_id,tutor_id)
);
create table public.feedback (
  id uuid primary key default gen_random_uuid(), phase_id uuid not null references public.project_phases(id) on delete cascade,
  tutor_id uuid not null references public.profiles(id) on delete cascade, body text not null,
  status public.review_status not null default 'in_review', created_at timestamptz not null default now()
);
create table public.comments (
  id uuid primary key default gen_random_uuid(), project_id uuid not null references public.projects(id) on delete cascade,
  phase_id uuid references public.project_phases(id) on delete cascade, parent_id uuid references public.comments(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade, body text not null, created_at timestamptz not null default now()
);
create table public.likes (project_id uuid references public.projects(id) on delete cascade, user_id uuid references public.profiles(id) on delete cascade, created_at timestamptz not null default now(), primary key(project_id,user_id));
create table public.bookmarks (project_id uuid references public.projects(id) on delete cascade, user_id uuid references public.profiles(id) on delete cascade, created_at timestamptz not null default now(), primary key(project_id,user_id));
create table public.notifications (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  project_id uuid references public.projects(id) on delete cascade, kind text not null, payload jsonb not null default '{}', read_at timestamptz, created_at timestamptz not null default now()
);
create table public.activity_logs (
  id uuid primary key default gen_random_uuid(), project_id uuid not null references public.projects(id) on delete cascade,
  actor_id uuid not null references public.profiles(id) on delete cascade, action text not null, detail jsonb not null default '{}', created_at timestamptz not null default now()
);
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$ begin new.updated_at=now(); return new; end; $$;
create trigger projects_touch_updated_at before update on public.projects
for each row execute procedure public.touch_updated_at();
create trigger phase_documentation_touch_updated_at before update on public.phase_documentation
for each row execute procedure public.touch_updated_at();

create or replace function public.can_access_project(pid uuid)
returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from projects p where p.id=pid and (p.owner_id=auth.uid() or p.visibility='public'
   or exists(select 1 from project_members pm where pm.project_id=p.id and pm.user_id=auth.uid())
   or exists(select 1 from tutor_assignments ta where ta.project_id=p.id and ta.tutor_id=auth.uid())));
$$;
create or replace function public.can_edit_project(pid uuid)
returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from projects p where p.id=pid and (p.owner_id=auth.uid()
   or exists(select 1 from project_members pm where pm.project_id=p.id and pm.user_id=auth.uid() and pm.member_role in ('owner','editor'))));
$$;

alter table public.profiles enable row level security;
alter table public.projects enable row level security;
alter table public.project_members enable row level security;
alter table public.project_phases enable row level security;
alter table public.phase_documentation enable row level security;
alter table public.resources enable row level security;
alter table public.ideas enable row level security;
alter table public.milestones enable row level security;
alter table public.tutor_assignments enable row level security;
alter table public.feedback enable row level security;
alter table public.comments enable row level security;
alter table public.likes enable row level security;
alter table public.bookmarks enable row level security;
alter table public.notifications enable row level security;
alter table public.activity_logs enable row level security;

create policy "Profiles visible to signed in users" on profiles for select to authenticated using (true);
create policy "Users update own profile" on profiles for update to authenticated using(id=auth.uid()) with check(id=auth.uid());
create policy "Users create own profile" on profiles for insert to authenticated with check(id=auth.uid());
create policy "Public or project members read projects" on projects for select to authenticated using (visibility='public' or public.can_access_project(id));
create policy "Owner creates project" on projects for insert to authenticated with check(owner_id=auth.uid());
create policy "Editors update project" on projects for update to authenticated using(public.can_edit_project(id)) with check(public.can_edit_project(id));
create policy "Owner deletes project" on projects for delete to authenticated using(owner_id=auth.uid());
create policy "Project members readable by project members" on project_members for select to authenticated using(public.can_access_project(project_id));
create policy "Project owner manages members" on project_members for all to authenticated using(exists(select 1 from projects p where p.id=project_id and p.owner_id=auth.uid())) with check(exists(select 1 from projects p where p.id=project_id and p.owner_id=auth.uid()));
create policy "Project phases readable" on project_phases for select to authenticated using(public.can_access_project(project_id));
create policy "Project editors manage phases" on project_phases for all to authenticated using(public.can_edit_project(project_id)) with check(public.can_edit_project(project_id));
create policy "Documentation readable within project" on phase_documentation for select to authenticated using(exists(select 1 from project_phases ph where ph.id=phase_id and public.can_access_project(ph.project_id)));
create policy "Editors manage documentation" on phase_documentation for all to authenticated using(exists(select 1 from project_phases ph where ph.id=phase_id and public.can_edit_project(ph.project_id))) with check(author_id=auth.uid() and exists(select 1 from project_phases ph where ph.id=phase_id and public.can_edit_project(ph.project_id)));
create policy "Resources readable within project" on resources for select to authenticated using(public.can_access_project(project_id));
create policy "Editors manage resources" on resources for all to authenticated using(public.can_edit_project(project_id)) with check(uploader_id=auth.uid() and public.can_edit_project(project_id));
create policy "Ideas readable within project" on ideas for select to authenticated using(exists(select 1 from project_phases ph where ph.id=phase_id and public.can_access_project(ph.project_id)));
create policy "Editors manage ideas" on ideas for all to authenticated using(exists(select 1 from project_phases ph where ph.id=phase_id and public.can_edit_project(ph.project_id))) with check(author_id=auth.uid() and exists(select 1 from project_phases ph where ph.id=phase_id and public.can_edit_project(ph.project_id)));
create policy "Milestones readable" on milestones for select to authenticated using(public.can_access_project(project_id));
create policy "Editors manage milestones" on milestones for all to authenticated using(public.can_edit_project(project_id)) with check(created_by=auth.uid() and public.can_edit_project(project_id));
create policy "Assignments visible to project users or assigned tutor" on tutor_assignments for select to authenticated using(public.can_access_project(project_id));
create policy "Project owner assigns tutor" on tutor_assignments for insert to authenticated with check(exists(select 1 from projects p where p.id=project_id and p.owner_id=auth.uid()));
create policy "Feedback visible to project users" on feedback for select to authenticated using(exists(select 1 from project_phases ph where ph.id=phase_id and public.can_access_project(ph.project_id)));
create policy "Assigned tutors add feedback" on feedback for insert to authenticated with check(tutor_id=auth.uid() and exists(select 1 from project_phases ph join tutor_assignments ta on ta.project_id=ph.project_id where ph.id=phase_id and ta.tutor_id=auth.uid()));
create policy "Feedback author updates feedback" on feedback for update to authenticated using(tutor_id=auth.uid()) with check(tutor_id=auth.uid());
create policy "Comments readable on accessible project" on comments for select to authenticated using(public.can_access_project(project_id));
create policy "Signed in users comment on public or accessible projects" on comments for insert to authenticated with check(author_id=auth.uid() and public.can_access_project(project_id));
create policy "Comment author manages comment" on comments for delete to authenticated using(author_id=auth.uid());
create policy "Likes visible on public projects" on likes for select to authenticated using(public.can_access_project(project_id));
create policy "Users manage own likes" on likes for all to authenticated using(user_id=auth.uid() and public.can_access_project(project_id)) with check(user_id=auth.uid() and public.can_access_project(project_id));
create policy "Users manage own bookmarks" on bookmarks for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid() and public.can_access_project(project_id));
create policy "Users read own notifications" on notifications for select to authenticated using(user_id=auth.uid());
create policy "Users update own notifications" on notifications for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy "Activity visible within project" on activity_logs for select to authenticated using(public.can_access_project(project_id));
create policy "Editors create activity" on activity_logs for insert to authenticated with check(actor_id=auth.uid() and public.can_edit_project(project_id));

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
 ('project-resources','project-resources',false,52428800,array['application/pdf','image/jpeg','image/png','image/webp','application/msword','application/vnd.openxmlformats-officedocument.wordprocessingml.document','application/vnd.ms-powerpoint','application/vnd.openxmlformats-officedocument.presentationml.presentation','video/mp4','text/plain'])
on conflict(id) do nothing;
create policy "Project members read project files" on storage.objects for select to authenticated using(bucket_id='project-resources' and public.can_access_project((storage.foldername(name))[1]::uuid));
create policy "Project editors upload files" on storage.objects for insert to authenticated with check(bucket_id='project-resources' and public.can_edit_project((storage.foldername(name))[1]::uuid));
create policy "Project editors delete files" on storage.objects for delete to authenticated using(bucket_id='project-resources' and public.can_edit_project((storage.foldername(name))[1]::uuid));
