-- FlowState Supabase Schema (Auth + Postgres + Realtime)
-- Run this entire script in your Supabase Dashboard -> SQL Editor.

-- 1. Profiles (settings, coins, streak, unlocked species)
create table if not exists public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  default_pomodoro_minutes integer not null default 25,
  short_break_minutes integer not null default 5,
  long_break_minutes integer not null default 15,
  sessions_before_long_break integer not null default 4,
  auto_start_breaks boolean not null default false,
  auto_start_focus boolean not null default false,
  daily_goal_pomodoros integer not null default 4,
  selected_tree_species_id text not null default 'pine',
  unlocked_species_ids text[] not null default array['pine', 'oak'],
  focus_coins integer not null default 0,
  current_streak integer not null default 0,
  longest_streak integer not null default 0,
  active_dates text[] not null default array[]::text[],
  updated_at timestamptz not null default now()
);

-- 2. Projects
create table if not exists public.projects (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  name text not null,
  color bigint not null,
  is_deleted boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- 3. Tasks
create table if not exists public.tasks (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  project_id text not null default '',
  title text not null,
  duration_minutes integer not null default 25,
  priority text not null default 'Medium',
  due_date timestamptz,
  reminder_time text,
  repeat_frequency text not null default 'Never',
  repeat_days text[],
  enable_notification boolean not null default true,
  is_completed boolean not null default false,
  completed_at timestamptz,
  time_spent_seconds integer not null default 0,
  estimated_pomodoros integer not null default 1,
  completed_pomodoros double precision not null default 0,
  interrupted_pomodoros integer not null default 0,
  is_deleted boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- 4. Focus Sessions (every completed or withered tree)
create table if not exists public.focus_sessions (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  task_id text,
  task_title text not null default 'Deep Focus',
  project_id text,
  duration_minutes integer not null default 25,
  started_at timestamptz not null,
  completed_at timestamptz not null,
  tree_species_id text not null default 'pine',
  is_completed boolean not null default true,
  coins_earned integer not null default 0,
  source text not null default 'android',
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- 5. Active Timer (live sync between Android and Chrome Extension)
create table if not exists public.active_timer (
  user_id uuid primary key references auth.users (id) on delete cascade,
  is_running boolean not null default false,
  mode text not null default 'focus',
  total_seconds integer not null default 1500,
  seconds_left integer not null default 1500,
  target_end_time timestamptz,
  started_at timestamptz,
  task_id text,
  task_title text,
  tree_species_id text not null default 'pine',
  source text not null default 'android',
  updated_at timestamptz not null default now()
);

-- Indexes for faster queries
create index if not exists idx_tasks_user_updated on public.tasks (user_id, updated_at desc);
create index if not exists idx_projects_user_updated on public.projects (user_id, updated_at desc);
create index if not exists idx_sessions_user_completed on public.focus_sessions (user_id, completed_at desc);

-- Row Level Security (each user accesses ONLY their own rows)
alter table public.profiles enable row level security;
alter table public.projects enable row level security;
alter table public.tasks enable row level security;
alter table public.focus_sessions enable row level security;
alter table public.active_timer enable row level security;

-- Explicit Data API grants (defense-in-depth alongside strict RLS below)
revoke all on public.profiles from anon, public;
revoke all on public.projects from anon, public;
revoke all on public.tasks from anon, public;
revoke all on public.focus_sessions from anon, public;
revoke all on public.active_timer from anon, public;

grant usage on schema public to authenticated;
grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.projects to authenticated;
grant select, insert, update, delete on public.tasks to authenticated;
grant select, insert, update, delete on public.focus_sessions to authenticated;
grant select, insert, update, delete on public.active_timer to authenticated;

drop policy if exists "profiles_own_all" on public.profiles;
create policy "profiles_own_all" on public.profiles
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "projects_own_all" on public.projects;
create policy "projects_own_all" on public.projects
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "tasks_own_all" on public.tasks;
create policy "tasks_own_all" on public.tasks
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "focus_sessions_own_all" on public.focus_sessions;
create policy "focus_sessions_own_all" on public.focus_sessions
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "active_timer_own_all" on public.active_timer;
create policy "active_timer_own_all" on public.active_timer
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Enable Realtime broadcasts for all FlowState tables
do $$
begin
  alter publication supabase_realtime add table public.profiles;
exception when duplicate_object then null;
end $$;
do $$
begin
  alter publication supabase_realtime add table public.projects;
exception when duplicate_object then null;
end $$;
do $$
begin
  alter publication supabase_realtime add table public.tasks;
exception when duplicate_object then null;
end $$;
do $$
begin
  alter publication supabase_realtime add table public.focus_sessions;
exception when duplicate_object then null;
end $$;
do $$
begin
  alter publication supabase_realtime add table public.active_timer;
exception when duplicate_object then null;
end $$;
