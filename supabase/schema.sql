-- ============================================================================
-- Rijalul Fajr — Complete Supabase PostgreSQL Schema, RLS, Realtime & RPCs
-- 100% Idempotent — Paste entire script in Supabase Dashboard -> SQL Editor -> Run
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. CORE TABLES
-- ----------------------------------------------------------------------------

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null default '',
  phone text,
  mosque_id uuid,
  gender text not null default 'male' check (gender in ('male', 'female')),
  is_available_for_call boolean not null default false,
  is_awake_today boolean not null default false,
  last_awake_date date,
  call_window_start time not null default '04:30:00',
  call_window_end time not null default '06:00:00',
  last_called_at timestamptz,
  current_streak integer not null default 0 check (current_streak >= 0),
  best_streak integer not null default 0 check (best_streak >= 0),
  total_fajr_days integer not null default 0 check (total_fajr_days >= 0),
  total_points integer not null default 0 check (total_points >= 0),
  wakeup_calls_count integer not null default 0 check (wakeup_calls_count >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Additive migrations for existing installations
alter table public.profiles add column if not exists gender text not null default 'male';
alter table public.profiles add column if not exists last_awake_date date;
alter table public.profiles add column if not exists call_window_start time not null default '04:30:00';
alter table public.profiles add column if not exists call_window_end time not null default '06:00:00';
alter table public.profiles add column if not exists last_called_at timestamptz;
alter table public.profiles add column if not exists best_streak integer not null default 0;
alter table public.profiles add column if not exists total_fajr_days integer not null default 0;
alter table public.profiles add column if not exists total_points integer not null default 0;

create table if not exists public.mosques (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  area text not null,
  latitude double precision not null,
  longitude double precision not null,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'profiles_mosque_id_fkey'
  ) then
    alter table public.profiles
      add constraint profiles_mosque_id_fkey
      foreign key (mosque_id) references public.mosques(id) on delete set null;
  end if;
end $$;

create table if not exists public.attendances (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  mosque_id uuid not null references public.mosques(id) on delete cascade,
  date date not null default current_date,
  created_at timestamptz not null default now(),
  constraint attendances_user_id_date_key unique (user_id, date)
);

create table if not exists public.call_logs (
  id uuid primary key default gen_random_uuid(),
  caller_id uuid not null references public.profiles(id) on delete cascade,
  caller_name text not null,
  receiver_id uuid not null references public.profiles(id) on delete cascade,
  date date not null default current_date,
  status text not null default 'initiated'
    check (status in ('initiated', 'ringing', 'answered', 'missed', 'declined', 'completed')),
  created_at timestamptz not null default now(),
  constraint call_logs_no_self_call check (caller_id <> receiver_id)
);

-- Public & Private Fajr Communities (Mosque circles, Family, Friends, Campus)
create table if not exists public.communities (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text not null default '',
  is_public boolean not null default true,
  invite_code text not null unique default upper(substring(replace(gen_random_uuid()::text, '-', '') from 1 for 6)),
  created_by uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.community_members (
  community_id uuid not null references public.communities(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member' check (role in ('admin', 'member')),
  joined_at timestamptz not null default now(),
  primary key (community_id, user_id)
);

-- ----------------------------------------------------------------------------
-- 2. INDEXES
-- ----------------------------------------------------------------------------

create index if not exists idx_profiles_mosque_id on public.profiles(mosque_id);
create index if not exists idx_profiles_call_availability
  on public.profiles(mosque_id, gender, is_available_for_call, is_awake_today);
create index if not exists idx_profiles_phone on public.profiles(phone);
create index if not exists idx_mosques_area on public.mosques(area);
create index if not exists idx_attendances_mosque_date on public.attendances(mosque_id, date);
create index if not exists idx_attendances_user_date on public.attendances(user_id, date);
create index if not exists idx_call_logs_caller_date on public.call_logs(caller_id, date);
create index if not exists idx_call_logs_receiver_date on public.call_logs(receiver_id, date);
create index if not exists idx_call_logs_date on public.call_logs(date);
create index if not exists idx_communities_public on public.communities(is_public, created_at desc);
create index if not exists idx_community_members_user on public.community_members(user_id);

-- ----------------------------------------------------------------------------
-- 3. TRIGGERS & BACKFILL
-- ----------------------------------------------------------------------------

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, name, phone)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name', ''),
    coalesce(new.phone, new.raw_user_meta_data->>'phone')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

insert into public.profiles (id, name, phone)
select
  u.id,
  coalesce(u.raw_user_meta_data->>'full_name', u.raw_user_meta_data->>'name', ''),
  coalesce(u.phone, u.raw_user_meta_data->>'phone')
from auth.users u
on conflict (id) do nothing;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists set_profiles_updated_at on public.profiles;
create trigger set_profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Auto-add creator as admin of newly created community
create or replace function public.handle_new_community()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.community_members (community_id, user_id, role)
  values (new.id, new.created_by, 'admin')
  on conflict (community_id, user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_community_created on public.communities;
create trigger on_community_created
  after insert on public.communities
  for each row execute function public.handle_new_community();

-- ----------------------------------------------------------------------------
-- 4. ROW LEVEL SECURITY (RLS)
-- ----------------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.mosques enable row level security;
alter table public.attendances enable row level security;
alter table public.call_logs enable row level security;
alter table public.communities enable row level security;
alter table public.community_members enable row level security;

-- Helper function to avoid recursive RLS lookups on community_members
create or replace function public.is_community_member(p_community_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.community_members
    where community_id = p_community_id
      and user_id = auth.uid()
  );
$$;

-- Profiles
drop policy if exists "Profiles are viewable by authenticated users" on public.profiles;
create policy "Profiles are viewable by authenticated users"
  on public.profiles for select to authenticated using (true);

drop policy if exists "Users can insert their own profile" on public.profiles;
create policy "Users can insert their own profile"
  on public.profiles for insert to authenticated with check (auth.uid() = id);

drop policy if exists "Users can update their own profile" on public.profiles;
create policy "Users can update their own profile"
  on public.profiles for update to authenticated
  using (auth.uid() = id) with check (auth.uid() = id);

-- Mosques
drop policy if exists "Mosques are viewable by authenticated users" on public.mosques;
create policy "Mosques are viewable by authenticated users"
  on public.mosques for select to authenticated using (true);

drop policy if exists "Authenticated users can create mosques" on public.mosques;
create policy "Authenticated users can create mosques"
  on public.mosques for insert to authenticated with check (auth.uid() = created_by);

drop policy if exists "Creators can update their mosques" on public.mosques;
create policy "Creators can update their mosques"
  on public.mosques for update to authenticated
  using (auth.uid() = created_by) with check (auth.uid() = created_by);

drop policy if exists "Creators can delete their mosques" on public.mosques;
create policy "Creators can delete their mosques"
  on public.mosques for delete to authenticated using (auth.uid() = created_by);

-- Attendances
drop policy if exists "Attendances are viewable by authenticated users" on public.attendances;
create policy "Attendances are viewable by authenticated users"
  on public.attendances for select to authenticated using (true);

drop policy if exists "Users can insert their own attendance" on public.attendances;
create policy "Users can insert their own attendance"
  on public.attendances for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists "Users can update their own attendance" on public.attendances;
create policy "Users can update their own attendance"
  on public.attendances for update to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "Users can delete their own attendance" on public.attendances;
create policy "Users can delete their own attendance"
  on public.attendances for delete to authenticated using (auth.uid() = user_id);

-- Call Logs
drop policy if exists "Participants can view their call logs" on public.call_logs;
create policy "Participants can view their call logs"
  on public.call_logs for select to authenticated
  using (auth.uid() = caller_id or auth.uid() = receiver_id);

drop policy if exists "Callers can insert call logs" on public.call_logs;
create policy "Callers can insert call logs"
  on public.call_logs for insert to authenticated with check (auth.uid() = caller_id);

drop policy if exists "Participants can update their call logs" on public.call_logs;
create policy "Participants can update their call logs"
  on public.call_logs for update to authenticated
  using (auth.uid() = caller_id or auth.uid() = receiver_id)
  with check (auth.uid() = caller_id or auth.uid() = receiver_id);

drop policy if exists "Callers can delete their call logs" on public.call_logs;
create policy "Callers can delete their call logs"
  on public.call_logs for delete to authenticated using (auth.uid() = caller_id);

-- Communities
drop policy if exists "Communities viewable if public or member" on public.communities;
create policy "Communities viewable if public or member"
  on public.communities for select to authenticated
  using (is_public = true or created_by = auth.uid() or public.is_community_member(id));

drop policy if exists "Authenticated users can create communities" on public.communities;
create policy "Authenticated users can create communities"
  on public.communities for insert to authenticated with check (auth.uid() = created_by);

drop policy if exists "Creators can update their communities" on public.communities;
create policy "Creators can update their communities"
  on public.communities for update to authenticated
  using (auth.uid() = created_by) with check (auth.uid() = created_by);

drop policy if exists "Creators can delete their communities" on public.communities;
create policy "Creators can delete their communities"
  on public.communities for delete to authenticated using (auth.uid() = created_by);

-- Community Members
drop policy if exists "Members viewable for visible communities" on public.community_members;
create policy "Members viewable for visible communities"
  on public.community_members for select to authenticated
  using (
    user_id = auth.uid()
    or public.is_community_member(community_id)
    or exists (
      select 1 from public.communities c
      where c.id = community_id and c.is_public = true
    )
  );

drop policy if exists "Users can join public communities" on public.community_members;
create policy "Users can join public communities"
  on public.community_members for insert to authenticated
  with check (
    user_id = auth.uid()
    and role = 'member'
    and exists (
      select 1 from public.communities c
      where c.id = community_id and c.is_public = true
    )
  );

drop policy if exists "Users can leave or admins can remove members" on public.community_members;
create policy "Users can leave or admins can remove members"
  on public.community_members for delete to authenticated
  using (
    user_id = auth.uid()
    or exists (
      select 1 from public.communities c
      where c.id = community_id and c.created_by = auth.uid()
    )
  );

-- ----------------------------------------------------------------------------
-- 5. REALTIME PUBLICATION (idempotent)
-- ----------------------------------------------------------------------------

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'profiles'
  ) then
    alter publication supabase_realtime add table public.profiles;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'call_logs'
  ) then
    alter publication supabase_realtime add table public.call_logs;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'community_members'
  ) then
    alter publication supabase_realtime add table public.community_members;
  end if;
end $$;

-- ----------------------------------------------------------------------------
-- 6. RPC FUNCTIONS
-- ----------------------------------------------------------------------------

-- 6.1 Mark Awake Today (+5 pts once per day, auto-resets via last_awake_date)
create or replace function public.mark_awake_today(p_is_awake boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_prev_date date;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select last_awake_date into v_prev_date from public.profiles where id = v_uid;

  if p_is_awake then
    update public.profiles
    set
      is_awake_today = true,
      last_awake_date = current_date,
      total_points = case
        when v_prev_date is distinct from current_date then total_points + 5
        else total_points
      end
    where id = v_uid;
  else
    update public.profiles
    set
      is_awake_today = false,
      last_awake_date = case
        when last_awake_date = current_date then null
        else last_awake_date
      end
    where id = v_uid;
  end if;
end;
$$;
grant execute on function public.mark_awake_today(boolean) to authenticated;

-- 6.2 Record Mosque Check-in (+15 pts, streak & best_streak & total_fajr_days)
create or replace function public.record_mosque_checkin(p_mosque_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_prev_streak integer;
  v_new_streak integer;
  v_had_yesterday boolean;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  insert into public.attendances (user_id, mosque_id, date)
  values (v_uid, p_mosque_id, current_date)
  on conflict (user_id, date) do nothing;

  if not found then
    return false;
  end if;

  select exists (
    select 1 from public.attendances
    where user_id = v_uid and date = current_date - 1
  ) into v_had_yesterday;

  select current_streak into v_prev_streak from public.profiles where id = v_uid;
  v_new_streak := case when v_had_yesterday then coalesce(v_prev_streak, 0) + 1 else 1 end;

  update public.profiles
  set
    is_awake_today = true,
    last_awake_date = current_date,
    current_streak = v_new_streak,
    best_streak = greatest(best_streak, v_new_streak),
    total_fajr_days = total_fajr_days + 1,
    total_points = total_points + 15
  where id = v_uid;

  return true;
end;
$$;
grant execute on function public.record_mosque_checkin(uuid) to authenticated;

-- 6.3 Complete Wake-up Call (supports same mosque OR shared community)
create or replace function public.complete_wakeup_call(
  p_call_log_id uuid,
  p_receiver_id uuid,
  p_did_wake_up boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_caller_id uuid := auth.uid();
  v_same_mosque boolean;
  v_shared_community boolean;
begin
  if v_caller_id is null then
    raise exception 'Authentication required';
  end if;

  if v_caller_id = p_receiver_id then
    raise exception 'Caller and receiver cannot be the same user';
  end if;

  select (c.mosque_id is not null and c.mosque_id = r.mosque_id)
  into v_same_mosque
  from public.profiles c, public.profiles r
  where c.id = v_caller_id and r.id = p_receiver_id;

  select exists (
    select 1
    from public.community_members cm1
    join public.community_members cm2 on cm1.community_id = cm2.community_id
    where cm1.user_id = v_caller_id and cm2.user_id = p_receiver_id
  ) into v_shared_community;

  if not coalesce(v_same_mosque, false) and not coalesce(v_shared_community, false) then
    raise exception 'Cannot update wake-up status outside your mosque or community';
  end if;

  update public.call_logs
  set status = case when p_did_wake_up then 'answered' else 'missed' end
  where id = p_call_log_id
    and caller_id = v_caller_id
    and receiver_id = p_receiver_id;

  if not found then
    raise exception 'Matching call log not found for caller';
  end if;

  update public.profiles
  set
    last_called_at = now(),
    is_awake_today = case when p_did_wake_up then true else is_awake_today end,
    last_awake_date = case when p_did_wake_up then current_date else last_awake_date end
  where id = p_receiver_id;

  if p_did_wake_up then
    update public.profiles
    set
      wakeup_calls_count = wakeup_calls_count + 1,
      total_points = total_points + 10
    where id = v_caller_id;
  end if;
end;
$$;
grant execute on function public.complete_wakeup_call(uuid, uuid, boolean) to authenticated;

-- 6.4 Today's Community/Global Live Stats (for Home Dashboard)
create or replace function public.get_today_community_stats(p_mosque_id uuid default null)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_awake_count integer;
  v_total_calls integer;
  v_answered_calls integer;
  v_my_calls_today integer;
begin
  select count(*) into v_awake_count
  from public.profiles
  where is_awake_today = true
    and (last_awake_date = current_date or last_awake_date is null)
    and (p_mosque_id is null or mosque_id = p_mosque_id);

  select
    count(*),
    count(*) filter (where status in ('answered', 'completed'))
  into v_total_calls, v_answered_calls
  from public.call_logs cl
  left join public.profiles p on p.id = cl.caller_id
  where cl.date = current_date
    and (p_mosque_id is null or p.mosque_id = p_mosque_id);

  select count(*) into v_my_calls_today
  from public.call_logs
  where caller_id = auth.uid()
    and date = current_date;

  return jsonb_build_object(
    'awake_today', coalesce(v_awake_count, 0),
    'total_calls_today', coalesce(v_total_calls, 0),
    'answered_calls_today', coalesce(v_answered_calls, 0),
    'my_calls_today', coalesce(v_my_calls_today, 0)
  );
end;
$$;
grant execute on function public.get_today_community_stats(uuid) to authenticated;

-- 6.5 Add Community Member by Phone Number (Admin only)
create or replace function public.add_community_member_by_phone(
  p_community_id uuid,
  p_phone text
)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_clean_input text;
  v_target_id uuid;
  v_target_name text;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  if not exists (
    select 1 from public.communities
    where id = p_community_id and created_by = v_uid
  ) then
    raise exception 'Only the community admin can add members directly';
  end if;

  v_clean_input := regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g');
  if length(v_clean_input) < 7 then
    raise exception 'Please enter a valid phone number';
  end if;

  select id, name
  into v_target_id, v_target_name
  from public.profiles
  where right(regexp_replace(coalesce(phone, ''), '[^0-9]', '', 'g'), 10) = right(v_clean_input, 10)
  limit 1;

  if v_target_id is null then
    raise exception 'No registered Rijalul Fajr member found with this phone number. Share your invite link instead.';
  end if;

  insert into public.community_members (community_id, user_id, role)
  values (p_community_id, v_target_id, 'member')
  on conflict (community_id, user_id) do nothing;

  return coalesce(nullif(v_target_name, ''), 'Member');
end;
$$;
grant execute on function public.add_community_member_by_phone(uuid, text) to authenticated;

-- 6.6 Join Any Community by 6-Character Invite Code
create or replace function public.join_community_by_invite_code(p_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_comm_id uuid;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select id into v_comm_id
  from public.communities
  where upper(invite_code) = upper(trim(coalesce(p_code, '')))
  limit 1;

  if v_comm_id is null then
    raise exception 'Invalid invite code. Please check the code and try again.';
  end if;

  insert into public.community_members (community_id, user_id, role)
  values (v_comm_id, v_uid, 'member')
  on conflict (community_id, user_id) do nothing;

  return v_comm_id;
end;
$$;
grant execute on function public.join_community_by_invite_code(text) to authenticated;

-- 6.7 Flexible Leaderboard RPC (period: 'today' | 'month' | 'all', scope: 'mosque' | 'global')
create or replace function public.fetch_leaderboard(
  p_scope text default 'mosque',
  p_period text default 'month',
  p_mosque_id uuid default null
)
returns table (
  user_id uuid,
  name text,
  current_streak integer,
  wakeup_calls_count integer,
  points integer,
  fajr_days integer
)
language plpgsql
security definer
set search_path = public
as $$
#variable_conflict use_column
declare
  v_start_date date;
begin
  if p_period = 'today' then
    v_start_date := current_date;
  elsif p_period = 'month' then
    v_start_date := date_trunc('month', current_date)::date;
  else
    v_start_date := null;
  end if;

  if v_start_date is null then
    return query
    select
      p.id as user_id,
      p.name,
      p.current_streak,
      p.wakeup_calls_count,
      p.total_points as points,
      p.total_fajr_days as fajr_days
    from public.profiles p
    where (p_scope <> 'mosque' or p.mosque_id = p_mosque_id)
      and p.name <> ''
    order by 5 desc, 3 desc, 4 desc, 2 asc
    limit 50;
  else
    return query
    with period_att as (
      select a.user_id, count(*)::integer as cnt
      from public.attendances a
      where a.date >= v_start_date
      group by a.user_id
    ),
    period_calls as (
      select cl.caller_id as user_id, count(*)::integer as cnt
      from public.call_logs cl
      where cl.date >= v_start_date
        and cl.status in ('answered', 'completed')
      group by cl.caller_id
    )
    select
      p.id as user_id,
      p.name,
      p.current_streak,
      coalesce(pc.cnt, 0) as wakeup_calls_count,
      (
        coalesce(pa.cnt, 0) * 15
        + coalesce(pc.cnt, 0) * 10
        + case
            when p.is_awake_today and p.last_awake_date >= v_start_date then 5
            else 0
          end
      )::integer as points,
      coalesce(pa.cnt, 0) as fajr_days
    from public.profiles p
    left join period_att pa on pa.user_id = p.id
    left join period_calls pc on pc.user_id = p.id
    where (p_scope <> 'mosque' or p.mosque_id = p_mosque_id)
      and p.name <> ''
    order by 5 desc, 3 desc, 4 desc, 2 asc
    limit 50;
  end if;
end;
$$;
grant execute on function public.fetch_leaderboard(text, text, uuid) to authenticated;

-- 6.8 Self-service Account Deletion (App Store & Play Store compliance)
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;
  delete from auth.users where id = v_uid;
end;
$$;
grant execute on function public.delete_my_account() to authenticated;

-- 7. GRANTS & RELOAD POSTGREST SCHEMA CACHE
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
notify pgrst, 'reload schema';
