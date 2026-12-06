-- PerilWatch backend: shared death / close-call entries and public aggregated stats.
-- The raw table is not readable by the public; the site only calls two functions:
--   public.pw_submit_log(entries jsonb)  -> inserts validated entries
--   public.pw_get_stats()                -> aggregated JSON for the "Deadliest" page

create schema if not exists perilwatch;

create table if not exists perilwatch.entries (
  id          bigint generated always as identity primary key,
  created_at  timestamptz not null default now(),
  submission  uuid not null,
  kind        char(1) not null check (kind in ('D', 'C')),
  ts          bigint not null,
  addon_ver   text,
  zone        text not null,
  subzone     text,
  map_id      int,
  x           int,
  y           int,
  lvl         int,
  class       text,
  race        text,
  src         text,
  npc_id      int,
  src_lvl     int,
  spell       text,
  env         text,
  grp         int,
  min_hp      int,
  dedup_key   text not null unique
);
create index if not exists entries_kind_idx on perilwatch.entries (kind);

alter table perilwatch.entries enable row level security;
-- No policies: anon/authenticated cannot read or write the table directly.
revoke all on perilwatch.entries from anon, authenticated;

create or replace function public.pw_submit_log(entries jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e jsonb;
  sub uuid := gen_random_uuid();
  inserted int := 0;
  n int;
  t text;
begin
  if jsonb_typeof(entries) <> 'array' then
    raise exception 'entries must be an array';
  end if;
  if jsonb_array_length(entries) = 0 or jsonb_array_length(entries) > 500 then
    raise exception 'between 1 and 500 entries allowed';
  end if;

  for e in select * from jsonb_array_elements(entries) loop
    t := e->>'k';
    continue when t is null or t not in ('D', 'C');
    continue when coalesce(e->>'zone', '') = '';
    -- reject obviously bogus timestamps (before 2026-09-01 or in the future)
    continue when (e->>'ts') is null or (e->>'ts') !~ '^\d{9,11}$'
      or (e->>'ts')::bigint < 1788220800
      or (e->>'ts')::bigint > extract(epoch from now())::bigint + 86400;

    insert into perilwatch.entries (submission, kind, ts, addon_ver, zone, subzone, map_id, x, y,
      lvl, class, race, src, npc_id, src_lvl, spell, env, grp, min_hp, dedup_key)
    values (
      sub, t, (e->>'ts')::bigint,
      left(e->>'v', 16), left(e->>'zone', 80), left(e->>'sub', 80),
      case when (e->>'map') ~ '^\d{1,6}$' then (e->>'map')::int end,
      case when (e->>'x') ~ '^\d{1,4}$' then (e->>'x')::int end,
      case when (e->>'y') ~ '^\d{1,4}$' then (e->>'y')::int end,
      case when (e->>'lvl') ~ '^\d{1,3}$' and (e->>'lvl')::int between 1 and 100 then (e->>'lvl')::int end,
      left(e->>'class', 20), left(e->>'race', 20), left(e->>'src', 80),
      case when (e->>'npc') ~ '^\d{1,9}$' then (e->>'npc')::int end,
      case when (e->>'srcLvl') ~ '^-?\d{1,3}$' then (e->>'srcLvl')::int end,
      left(e->>'spell', 80), left(e->>'env', 30),
      case when (e->>'grp') ~ '^\d{1,2}$' then (e->>'grp')::int end,
      case when (e->>'minHp') ~ '^\d{1,3}$' then (e->>'minHp')::int end,
      md5(concat_ws('|', t, e->>'ts', e->>'map', e->>'x', e->>'y', e->>'lvl', e->>'class',
        e->>'race', e->>'src', e->>'env', e->>'spell', e->>'zone'))
    )
    on conflict (dedup_key) do nothing;
    get diagnostics n = row_count;
    inserted := inserted + n;
  end loop;

  return jsonb_build_object('inserted', inserted);
end;
$$;

create or replace function public.pw_get_stats()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with d as (select * from perilwatch.entries where kind = 'D'),
       c as (select * from perilwatch.entries where kind = 'C'),
       ranked as (
         select 'byKiller' as k, coalesce(src, '[' || env || ']') as label, count(*) as n
           from d where coalesce(src, env) is not null group by 2
         union all
         select 'byZone', zone, count(*) from d group by 2
         union all
         select 'byBand', ((lvl - 1) / 10 * 10 + 1) || '-' || ((lvl - 1) / 10 * 10 + 10), count(*)
           from d where lvl is not null group by 2
         union all
         select 'closeCallZones', zone, count(*) from c group by 2
       ),
       lists as (
         select k, jsonb_agg(jsonb_build_array(label, n) order by n desc, label) as items
         from (
           select *, row_number() over (partition by k order by n desc, label) as rn from ranked
         ) r
         where rn <= 50
         group by k
       )
  select jsonb_build_object(
    'updated', (select max(created_at) from perilwatch.entries),
    'submissions', (select count(distinct submission) from perilwatch.entries),
    'deaths', (select count(*) from d),
    'closeCalls', (select count(*) from c),
    'byKiller', coalesce((select items from lists where k = 'byKiller'), '[]'::jsonb),
    'byZone', coalesce((select items from lists where k = 'byZone'), '[]'::jsonb),
    'byBand', coalesce((select items from lists where k = 'byBand'), '[]'::jsonb),
    'closeCallZones', coalesce((select items from lists where k = 'closeCallZones'), '[]'::jsonb)
  );
$$;

revoke all on function public.pw_submit_log(jsonb) from public;
revoke all on function public.pw_get_stats() from public;

grant execute on function public.pw_submit_log(jsonb) to anon, authenticated;
grant execute on function public.pw_get_stats() to anon, authenticated;
