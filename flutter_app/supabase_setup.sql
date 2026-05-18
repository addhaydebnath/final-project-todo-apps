-- ─────────────────────────────────────────────
-- TaskFlow – Supabase setup
-- Run this in the Supabase SQL editor
-- ─────────────────────────────────────────────

-- 1. Create todos table
create table if not exists public.todos (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  title       text not null,
  description text not null default '',
  priority    int  not null default 1,   -- 0=low 1=medium 2=high
  is_done     boolean not null default false,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- 2. Enable Row Level Security
alter table public.todos enable row level security;

-- 3. RLS policies – users only see their own todos
create policy "Users can view their own todos"
  on public.todos for select
  using (auth.uid() = user_id);

create policy "Users can insert their own todos"
  on public.todos for insert
  with check (auth.uid() = user_id);

create policy "Users can update their own todos"
  on public.todos for update
  using (auth.uid() = user_id);

create policy "Users can delete their own todos"
  on public.todos for delete
  using (auth.uid() = user_id);

-- 4. Index for faster per-user queries
create index if not exists todos_user_id_idx on public.todos(user_id);
