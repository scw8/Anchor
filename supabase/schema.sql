-- Anchor — core schema (Sprint 0)
-- F2: profile, F3: goals/sessions, F9: premium flag

create table public.users (
  id uuid primary key references auth.users (id) on delete cascade,
  nickname text,
  work_type text,
  preferred_time_of_day text,
  is_premium boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.goals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  title text not null,
  created_at timestamptz not null default now()
);

create table public.sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  goal_id uuid references public.goals (id) on delete set null,
  planned_minutes integer not null,
  actual_minutes integer,
  status text not null default 'in_progress'
    check (status in ('in_progress', 'completed', 'cancelled')),
  achieved boolean,
  reflection text,
  started_at timestamptz not null default now(),
  ended_at timestamptz
);

create index sessions_user_id_started_at_idx
  on public.sessions (user_id, started_at desc);

create index goals_user_id_idx on public.goals (user_id);

-- 신규 가입 시 public.users row 자동 생성
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.users (id)
  values (new.id);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Row Level Security: 본인 데이터만 접근 가능
alter table public.users enable row level security;
alter table public.goals enable row level security;
alter table public.sessions enable row level security;

create policy "Users can view own profile"
  on public.users for select using (auth.uid() = id);
create policy "Users can update own profile"
  on public.users for update using (auth.uid() = id);

create policy "Users can view own goals"
  on public.goals for select using (auth.uid() = user_id);
create policy "Users can insert own goals"
  on public.goals for insert with check (auth.uid() = user_id);
create policy "Users can update own goals"
  on public.goals for update using (auth.uid() = user_id);
create policy "Users can delete own goals"
  on public.goals for delete using (auth.uid() = user_id);

create policy "Users can view own sessions"
  on public.sessions for select using (auth.uid() = user_id);
create policy "Users can insert own sessions"
  on public.sessions for insert with check (auth.uid() = user_id);
create policy "Users can update own sessions"
  on public.sessions for update using (auth.uid() = user_id);
create policy "Users can delete own sessions"
  on public.sessions for delete using (auth.uid() = user_id);
