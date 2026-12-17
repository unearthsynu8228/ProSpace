# ProSpace

A responsive design thinking workspace for students and tutors, built with React, Vite, Tailwind CSS, Lucide, and Supabase.

## Start the app

1. Install Node.js 20 or newer.
2. Run `npm install`.
3. Copy `.env.example` to `.env.local` and add your Supabase project URL and publishable key.
4. Run `npm run dev` and open the local address Vite prints.

With no Supabase environment configured, the interface uses demonstration projects and saves new projects and notes in this browser. No account or secret is needed to explore the demo.

## Supabase setup

In a new Supabase project, open the SQL editor and run `supabase/schema.sql`. This creates profiles, projects, memberships, phase documents, resources, ideas, milestones, tutor assignments, feedback, comments, likes, bookmarks, notifications, and activity logs with RLS policies and a private `project-resources` bucket. The signup trigger creates profile rows. Assign tutor roles through a trusted admin workflow. Use project UUIDs as the first folder segment for uploaded storage objects.

The client only uses the public publishable key (or the legacy anon key on older projects). Never put a Supabase secret/service-role key or Gemini API key in a `VITE_` environment variable. Deploy `supabase/functions/project-assistant` and set `GEMINI_API_KEY` (and optionally `GEMINI_MODEL`) as Edge Function secrets. The assistant sends project context only when the student checks “Include project context”; suggestions remain suggestions until the student adds them to their work.

## Current product surface

- Landing page, responsive student dashboard, project discovery, searchable cards, and project creation.
- Supabase email/password sign-up and sign-in, project creation, phase completion, and secure resource upload/download/delete when configured.
- Four-phase workspace, browser-saved notes and milestones, tutor-feedback sample screens, profile form, and a contextual assistant panel.
- Supabase relational schema and RLS policies, plus a server-side Gemini Interactions API function. The function keeps project context out of the request unless the student opts in.

The no-credentials demo stores projects, notes, milestones, and resource filenames in this browser; uploaded file contents are not stored in demo mode. Tutor assignment/review, editable documentation sections, team management, community comments/likes/bookmarks, live notifications, and profile image upload still need their UI workflows connected to the schema. Tutor feedback shown in the demo is sample content. Generated assistant replies require Supabase and a Gemini secret.
