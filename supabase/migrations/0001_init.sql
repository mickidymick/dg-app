-- KDGA Dubs — initial schema
-- Apply via: Supabase Dashboard → SQL Editor → paste + run
-- Or via CLI:  supabase db push  (after linking with `supabase link --project-ref <ref>`)

-- =============================================================================
-- Extensions
-- =============================================================================
create extension if not exists "pgcrypto";

-- =============================================================================
-- Enums
-- =============================================================================
create type role_t as enum ('player', 'organizer', 'admin');
create type pool_t as enum ('A', 'B');
create type weekday_t as enum ('MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN');
create type event_status_t as enum ('signup_open', 'in_progress', 'complete', 'cancelled');
create type ace_reason_t as enum ('buyin', 'ace_claimed', 'manual_adjust', 'reset');

-- =============================================================================
-- Users metadata (extends auth.users)
-- =============================================================================
create table users_meta (
  id            uuid primary key references auth.users(id) on delete cascade,
  display_name  text,
  role          role_t not null default 'player',
  created_at    timestamptz not null default now()
);

-- Auto-create a users_meta row for every new auth user.
-- Admin whitelist promotes them to organizer/admin.
create function handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public, auth
as $$
declare
  desired_role role_t := 'player';
begin
  if exists (select 1 from organizer_whitelist where lower(email) = lower(new.email)) then
    desired_role := 'organizer';
  end if;
  if exists (select 1 from admin_whitelist where lower(email) = lower(new.email)) then
    desired_role := 'admin';
  end if;

  insert into users_meta (id, display_name, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)), desired_role)
  on conflict (id) do nothing;

  return new;
end;
$$;

-- Trigger installed below, after whitelist tables exist.

-- =============================================================================
-- Whitelists (admin-managed, drive role assignment)
-- =============================================================================
create table admin_whitelist (
  email       text primary key,
  added_by    uuid references users_meta(id),
  created_at  timestamptz not null default now()
);

create table organizer_whitelist (
  email       text primary key,
  added_by    uuid references users_meta(id),
  created_at  timestamptz not null default now()
);

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();

-- =============================================================================
-- Courses
-- =============================================================================
create table courses (
  id             uuid primary key default gen_random_uuid(),
  name           text not null unique,
  hole_count     int  not null check (hole_count between 1 and 36),
  hole_priority  int[] not null default '{}',   -- preferred starting-hole order
  created_by     uuid references users_meta(id),
  created_at     timestamptz not null default now()
);

-- =============================================================================
-- Ace pots — one row per weekday, single source of truth for balance
-- =============================================================================
create table ace_pots (
  weekday        weekday_t primary key,
  balance_cents  int not null default 0 check (balance_cents >= 0),
  updated_at     timestamptz not null default now()
);

insert into ace_pots (weekday) values
  ('MON'), ('TUE'), ('WED'), ('THU'), ('FRI'), ('SAT'), ('SUN')
on conflict do nothing;

create table ace_pot_txns (
  id             uuid primary key default gen_random_uuid(),
  weekday        weekday_t not null references ace_pots(weekday),
  event_id       uuid,                          -- FK added after events table
  delta_cents    int not null,
  reason         ace_reason_t not null,
  actor_id       uuid references users_meta(id),
  note           text,
  created_at     timestamptz not null default now()
);

-- =============================================================================
-- Events
-- =============================================================================
create table events (
  id              uuid primary key default gen_random_uuid(),
  weekday         weekday_t not null,
  event_date      date not null,
  course_id       uuid not null references courses(id),
  organizer_id    uuid not null references users_meta(id),
  status          event_status_t not null default 'signup_open',
  buyin_cents     int not null default 500,
  ace_buyin_cents int not null default 100,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

alter table ace_pot_txns
  add constraint ace_pot_txns_event_fk
  foreign key (event_id) references events(id) on delete set null;

create index events_date_idx on events (event_date desc);
create index events_status_idx on events (status);

-- =============================================================================
-- Event players (join: which players are in tonight's event)
-- =============================================================================
create table event_players (
  id           uuid primary key default gen_random_uuid(),
  event_id     uuid not null references events(id) on delete cascade,
  player_id    uuid not null references users_meta(id),
  pool         pool_t,             -- null until organizer confirms
  in_ace_pot   boolean,            -- null until organizer confirms
  confirmed    boolean not null default false,
  created_at   timestamptz not null default now(),
  unique (event_id, player_id)
);

create index event_players_event_idx on event_players (event_id);

-- =============================================================================
-- Teams
-- =============================================================================
create table teams (
  id           uuid primary key default gen_random_uuid(),
  event_id     uuid not null references events(id) on delete cascade,
  is_clint     boolean not null default false,
  final_score  int,
  placement    int check (placement between 1 and 99),
  aced         boolean not null default false,
  created_at   timestamptz not null default now()
);

create table team_members (
  team_id      uuid not null references teams(id) on delete cascade,
  player_id    uuid not null references users_meta(id),
  primary key (team_id, player_id)
);

create index teams_event_idx on teams (event_id);

-- =============================================================================
-- Cards (on-course groupings)
-- =============================================================================
create table cards (
  id             uuid primary key default gen_random_uuid(),
  event_id       uuid not null references events(id) on delete cascade,
  starting_hole  int,
  position       int not null,
  created_at     timestamptz not null default now()
);

create table card_teams (
  card_id      uuid not null references cards(id) on delete cascade,
  team_id      uuid not null references teams(id) on delete cascade,
  position     int not null,
  primary key (card_id, team_id)
);

create index cards_event_idx on cards (event_id);

-- =============================================================================
-- Helpers for RLS policies
-- =============================================================================
create function is_admin()
returns boolean
language sql
stable
as $$
  select exists (
    select 1 from users_meta where id = auth.uid() and role = 'admin'
  );
$$;

create function is_organizer_or_admin()
returns boolean
language sql
stable
as $$
  select exists (
    select 1 from users_meta where id = auth.uid() and role in ('organizer', 'admin')
  );
$$;

-- =============================================================================
-- Row-level security
-- =============================================================================
alter table users_meta          enable row level security;
alter table admin_whitelist     enable row level security;
alter table organizer_whitelist enable row level security;
alter table courses             enable row level security;
alter table ace_pots            enable row level security;
alter table ace_pot_txns        enable row level security;
alter table events              enable row level security;
alter table event_players       enable row level security;
alter table teams               enable row level security;
alter table team_members        enable row level security;
alter table cards               enable row level security;
alter table card_teams          enable row level security;

-- --- users_meta ---
create policy users_meta_select_self_or_organizer on users_meta
  for select using (auth.uid() = id or is_organizer_or_admin());
create policy users_meta_update_self on users_meta
  for update using (auth.uid() = id)
  with check (auth.uid() = id and role = (select role from users_meta where id = auth.uid()));
create policy users_meta_admin_all on users_meta
  for all using (is_admin()) with check (is_admin());

-- --- whitelists (admin only) ---
create policy admin_whitelist_admin_all on admin_whitelist
  for all using (is_admin()) with check (is_admin());
create policy organizer_whitelist_admin_all on organizer_whitelist
  for all using (is_admin()) with check (is_admin());

-- --- courses (public read, organizer write) ---
create policy courses_public_read on courses
  for select using (true);
create policy courses_organizer_write on courses
  for all using (is_organizer_or_admin()) with check (is_organizer_or_admin());

-- --- ace_pots (public read, organizer write) ---
create policy ace_pots_public_read on ace_pots
  for select using (true);
create policy ace_pots_organizer_write on ace_pots
  for all using (is_organizer_or_admin()) with check (is_organizer_or_admin());
create policy ace_pot_txns_organizer_read on ace_pot_txns
  for select using (is_organizer_or_admin());
create policy ace_pot_txns_organizer_write on ace_pot_txns
  for all using (is_organizer_or_admin()) with check (is_organizer_or_admin());

-- --- events (public read, organizer write) ---
create policy events_public_read on events
  for select using (true);
create policy events_organizer_write on events
  for all using (is_organizer_or_admin()) with check (is_organizer_or_admin());

-- --- event_players (public read, player self-insert, organizer manage) ---
create policy event_players_public_read on event_players
  for select using (true);
create policy event_players_self_insert on event_players
  for insert with check (auth.uid() = player_id);
create policy event_players_organizer_write on event_players
  for all using (is_organizer_or_admin()) with check (is_organizer_or_admin());

-- --- teams / team_members / cards / card_teams (public read, organizer write) ---
create policy teams_public_read on teams
  for select using (true);
create policy teams_organizer_write on teams
  for all using (is_organizer_or_admin()) with check (is_organizer_or_admin());

create policy team_members_public_read on team_members
  for select using (true);
create policy team_members_organizer_write on team_members
  for all using (is_organizer_or_admin()) with check (is_organizer_or_admin());

create policy cards_public_read on cards
  for select using (true);
create policy cards_organizer_write on cards
  for all using (is_organizer_or_admin()) with check (is_organizer_or_admin());

create policy card_teams_public_read on card_teams
  for select using (true);
create policy card_teams_organizer_write on card_teams
  for all using (is_organizer_or_admin()) with check (is_organizer_or_admin());

-- =============================================================================
-- Realtime — publish tables the public view subscribes to
-- =============================================================================
alter publication supabase_realtime add table
  events, event_players, teams, team_members, cards, card_teams, ace_pots;
