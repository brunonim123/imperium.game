-- IMPERIUM.GAME foundation: accounts, persistent worlds, nations and authoritative policy actions.
-- Apply in Supabase SQL Editor. This migration is designed for a fresh project.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null check (char_length(username) between 3 and 24),
  display_name text not null default 'Player' check (char_length(display_name) between 1 and 40),
  created_at timestamptz not null default now()
);

create table if not exists public.worlds (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 3 and 48),
  join_code text not null unique default upper(substr(encode(gen_random_bytes(8),'hex'),1,8)),
  status text not null default 'lobby' check (status in ('lobby','active','paused','archived')),
  turn_number integer not null default 1 check (turn_number > 0),
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.world_members (
  world_id uuid not null references public.worlds(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'player' check (role in ('owner','player')),
  joined_at timestamptz not null default now(),
  primary key (world_id,user_id)
);

create table if not exists public.nations (
  id uuid primary key default gen_random_uuid(),
  world_id uuid not null references public.worlds(id) on delete cascade,
  name text not null check (char_length(name) between 2 and 48),
  archetype text not null check (archetype in ('balanced','industry','research','trade')),
  government text not null default 'Parliamentary Republic',
  leader_id uuid references public.profiles(id) on delete set null,
  confidence integer not null default 60 check (confidence between 0 and 100),
  economy integer not null default 55 check (economy between 0 and 100),
  infrastructure integer not null default 45 check (infrastructure between 0 and 100),
  research integer not null default 40 check (research between 0 and 100),
  diplomacy integer not null default 50 check (diplomacy between 0 and 100),
  treasury bigint not null default 1000 check (treasury >= 0),
  nation_turn integer not null default 1 check (nation_turn > 0),
  created_at timestamptz not null default now(),
  unique(world_id,name)
);

create table if not exists public.policy_actions (
  id uuid primary key default gen_random_uuid(),
  world_id uuid not null references public.worlds(id) on delete cascade,
  nation_id uuid not null references public.nations(id) on delete cascade,
  player_id uuid not null references public.profiles(id),
  turn_number integer not null,
  policy text not null check (policy in ('services','infrastructure','education','research','trade','diplomacy')),
  cost bigint not null check (cost >= 0),
  result jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  unique(nation_id,turn_number)
);

create table if not exists public.world_events (
  id uuid primary key default gen_random_uuid(),
  world_id uuid not null references public.worlds(id) on delete cascade,
  turn_number integer not null,
  category text not null default 'news' check (category in ('news','event','announcement')),
  headline text not null check (char_length(headline) between 3 and 120),
  body text not null check (char_length(body) between 3 and 2000),
  created_at timestamptz not null default now()
);

create index if not exists idx_world_members_user on public.world_members(user_id);
create index if not exists idx_nations_world on public.nations(world_id);
create index if not exists idx_policy_actions_world_turn on public.policy_actions(world_id,turn_number);
create index if not exists idx_world_events_world_turn on public.world_events(world_id,turn_number);

-- Create a profile automatically when a user registers.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  chosen_username text;
begin
  chosen_username := coalesce(nullif(new.raw_user_meta_data ->> 'username',''), 'player_' || substr(new.id::text,1,8));
  insert into public.profiles(id,username,display_name)
  values(new.id, chosen_username, coalesce(nullif(new.raw_user_meta_data ->> 'display_name',''),'Player'))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_world_member(target_world uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists(select 1 from public.world_members m where m.world_id=target_world and m.user_id=(select auth.uid()));
$$;

alter table public.profiles enable row level security;
alter table public.worlds enable row level security;
alter table public.world_members enable row level security;
alter table public.nations enable row level security;
alter table public.policy_actions enable row level security;
alter table public.world_events enable row level security;

create policy "Profiles are visible to signed-in users" on public.profiles for select to authenticated using (true);
create policy "Users can update their own profile" on public.profiles for update to authenticated using (id=(select auth.uid())) with check (id=(select auth.uid()));
create policy "Members can view their worlds" on public.worlds for select to authenticated using (public.is_world_member(id));
create policy "Members can view world membership" on public.world_members for select to authenticated using (public.is_world_member(world_id));
create policy "Members can view nations" on public.nations for select to authenticated using (public.is_world_member(world_id));
create policy "Members can view policy history" on public.policy_actions for select to authenticated using (public.is_world_member(world_id));
create policy "Members can view world events" on public.world_events for select to authenticated using (public.is_world_member(world_id));

-- No direct client writes to world state. Mutations go through validated RPC functions.
revoke insert, update, delete on public.worlds, public.world_members, public.nations, public.policy_actions, public.world_events from anon, authenticated;
grant select on public.profiles, public.worlds, public.world_members, public.nations, public.policy_actions, public.world_events to authenticated;
grant update(display_name) on public.profiles to authenticated;

create or replace function public.create_world(world_name text, nation_name text, nation_type text default 'balanced')
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  new_world public.worlds;
  new_nation public.nations;
begin
  if uid is null then raise exception 'You must sign in first'; end if;
  if char_length(trim(world_name)) not between 3 and 48 then raise exception 'World name must be 3–48 characters'; end if;
  if char_length(trim(nation_name)) not between 2 and 48 then raise exception 'Nation name must be 2–48 characters'; end if;
  if nation_type not in ('balanced','industry','research','trade') then raise exception 'Invalid nation type'; end if;
  insert into public.worlds(name,created_by) values(trim(world_name),uid) returning * into new_world;
  insert into public.world_members(world_id,user_id,role) values(new_world.id,uid,'owner');
  insert into public.nations(world_id,name,archetype,leader_id,confidence,economy,infrastructure,research,diplomacy,treasury)
  values(new_world.id,trim(nation_name),nation_type,uid,
    case nation_type when 'industry' then 55 when 'research' then 59 when 'trade' then 61 else 64 end,
    case nation_type when 'industry' then 68 when 'research' then 48 when 'trade' then 62 else 58 end,
    case nation_type when 'industry' then 59 when 'research' then 42 when 'trade' then 48 else 46 end,
    case nation_type when 'industry' then 32 when 'research' then 72 when 'trade' then 40 else 38 end,
    case nation_type when 'industry' then 43 when 'research' then 55 when 'trade' then 68 else 52 end,
    case nation_type when 'industry' then 1100 when 'research' then 950 when 'trade' then 1050 else 1000 end)
  returning * into new_nation;
  insert into public.nations(world_id,name,archetype,government,confidence,economy,infrastructure,research,diplomacy,treasury)
  values
    (new_world.id,'Vesper','industry','Industrial Federation',55,68,59,32,43,1100),
    (new_world.id,'Caelus','research','Research Commonwealth',59,48,42,72,55,950),
    (new_world.id,'Meridian','trade','Maritime Union',61,62,48,40,68,1050);
  return jsonb_build_object('world_id',new_world.id,'join_code',new_world.join_code,'nation_id',new_nation.id);
end;
$$;

create or replace function public.join_world(code text)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  target public.worlds;
begin
  if uid is null then raise exception 'You must sign in first'; end if;
  select * into target from public.worlds where join_code=upper(trim(code)) and status in ('lobby','active');
  if not found then raise exception 'World not found or unavailable'; end if;
  insert into public.world_members(world_id,user_id) values(target.id,uid) on conflict do nothing;
  return jsonb_build_object('world_id',target.id,'world_name',target.name);
end;
$$;

create or replace function public.claim_nation(target_nation uuid)
returns void language plpgsql security definer set search_path = ''
as $$
declare uid uuid := (select auth.uid()); n public.nations;
begin
  if uid is null then raise exception 'You must sign in first'; end if;
  select * into n from public.nations where id=target_nation for update;
  if not found then raise exception 'Nation not found'; end if;
  if not public.is_world_member(n.world_id) then raise exception 'Join this world first'; end if;
  if n.leader_id is not null then raise exception 'Nation is already governed'; end if;
  update public.nations set leader_id=uid where id=target_nation and leader_id is null;
  if not found then raise exception 'Nation was just claimed by another player'; end if;
end;
$$;

create or replace function public.submit_policy_action(target_nation uuid, chosen_policy text)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  n public.nations;
  w public.worlds;
  cost bigint;
  effects jsonb;
  new_treasury bigint;
  new_turn integer;
begin
  if uid is null then raise exception 'You must sign in first'; end if;
  select * into n from public.nations where id=target_nation for update;
  if not found then raise exception 'Nation not found'; end if;
  if n.leader_id <> uid then raise exception 'Only the nation leader can issue policy'; end if;
  if not public.is_world_member(n.world_id) then raise exception 'You are not a member of this world'; end if;
  select * into w from public.worlds where id=n.world_id;
  if w.status <> 'active' then raise exception 'This world is not active'; end if;
  cost := case chosen_policy when 'services' then 180 when 'infrastructure' then 220 when 'education' then 200 when 'research' then 240 when 'trade' then 160 when 'diplomacy' then 140 else null end;
  if cost is null then raise exception 'Unknown policy'; end if;
  if n.treasury < cost then raise exception 'Insufficient national reserve'; end if;
  new_treasury := n.treasury - cost + round(90 + n.economy * 0.8)::bigint;
  new_turn := n.nation_turn + 1;
  effects := case chosen_policy
    when 'services' then jsonb_build_object('confidence',7,'economy',1)
    when 'infrastructure' then jsonb_build_object('infrastructure',8,'economy',4,'confidence',1)
    when 'education' then jsonb_build_object('research',5,'confidence',3)
    when 'research' then jsonb_build_object('research',9,'economy',2)
    when 'trade' then jsonb_build_object('economy',5,'diplomacy',3)
    when 'diplomacy' then jsonb_build_object('diplomacy',8,'confidence',1)
  end;
  insert into public.policy_actions(world_id,nation_id,player_id,turn_number,policy,cost,result)
  values(n.world_id,n.id,uid,n.nation_turn,chosen_policy,cost,effects);
  update public.worlds set turn_number=greatest(turn_number,new_turn) where id=n.world_id;
  update public.nations set
    confidence=least(100,confidence+coalesce((effects->>'confidence')::integer,0)),
    economy=least(100,economy+coalesce((effects->>'economy')::integer,0)),
    infrastructure=least(100,infrastructure+coalesce((effects->>'infrastructure')::integer,0)),
    research=least(100,research+coalesce((effects->>'research')::integer,0)),
    diplomacy=least(100,diplomacy+coalesce((effects->>'diplomacy')::integer,0)),
    treasury=new_treasury,nation_turn=new_turn
  where id=n.id;
  insert into public.world_events(world_id,turn_number,category,headline,body)
  values(n.world_id,n.nation_turn,'news','Policy enacted: '||chosen_policy,
    'A national policy was enacted in '||n.name||'. The simulation recorded its fictional budget cost and policy effects.');
  return jsonb_build_object('nation_id',n.id,'turn',new_turn,'treasury',new_treasury,'effects',effects);
end;
$$;

revoke all on function public.create_world(text,text,text) from public;
revoke all on function public.join_world(text) from public;
revoke all on function public.claim_nation(uuid) from public;
revoke all on function public.submit_policy_action(uuid,text) from public;
grant execute on function public.create_world(text,text,text) to authenticated;
grant execute on function public.join_world(text) to authenticated;
grant execute on function public.claim_nation(uuid) to authenticated;
grant execute on function public.submit_policy_action(uuid,text) to authenticated;

-- Enable realtime publication for shared world data. If the publication already exists,
-- the guarded DO block avoids duplicate table membership.
do $$
declare t text;
begin
  foreach t in array array['worlds','world_members','nations','policy_actions','world_events'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname='supabase_realtime' and schemaname='public' and tablename=t
    ) then
      execute format('alter publication supabase_realtime add table public.%I',t);
    end if;
  end loop;
end $$;


create or replace function public.start_world(target_world uuid)
returns void language plpgsql security definer set search_path = ''
as $$
declare uid uuid := (select auth.uid());
begin
  if uid is null then raise exception 'You must sign in first'; end if;
  if not exists(select 1 from public.worlds where id=target_world and created_by=uid and status='lobby') then
    raise exception 'Only the world creator can start a lobby world';
  end if;
  update public.worlds set status='active' where id=target_world;
end;
$$;
revoke all on function public.start_world(uuid) from public;
grant execute on function public.start_world(uuid) to authenticated;
