-- 全球累積人數 Visitors (27 Nov 2026)
-- Adds "visitors" to gs_board: it starts at 310 (the count chosen on 27 Nov 2026, 20:45 Bangkok time) and goes up by one
-- for every new person who goes up the mountain after that (each person gets one row in gs_users the first time they enter,
-- whether or not they ever sit; coming back again does not add). Nothing else changes; nobody's hours are touched.
-- Run once in Supabase → SQL Editor → New query → paste → Run.

create or replace function public.gs_board(p_id uuid default null, p_limit integer default 10) returns json
language plpgsql stable security definer set search_path = public as $$
declare v_top json; v_me json; v_total bigint; v_people integer; v_mine integer; v_free bigint; v_visitors integer;
begin
  select coalesce(json_agg(json_build_object('n', name, 'c', country, 't', total_seconds, 'me', id = p_id) order by total_seconds desc, created_at), '[]'::json)
    into v_top
    from (select * from gs_users where total_seconds > 0 order by total_seconds desc, created_at limit least(greatest(coalesce(p_limit,10),1),50)) x;
  select coalesce(sum(total_seconds),0), count(*) filter (where total_seconds > 0),
         310 + count(*) filter (where created_at >= timestamptz '2026-11-27 20:45:00+07')
    into v_total, v_people, v_visitors from gs_users;
  select coalesce(sum(seconds),0) into v_free from gs_free;
  if p_id is not null then
    select total_seconds into v_mine from gs_users where id = p_id;
    if found then
      v_me := json_build_object('t', v_mine, 'rank', (select count(*) + 1 from gs_users where total_seconds > v_mine));
    end if;
  end if;
  return json_build_object('top', v_top, 'me', v_me, 'total', v_total + v_free, 'free', v_free, 'people', v_people, 'visitors', v_visitors);
end $$;

grant execute on function public.gs_board(uuid,integer) to anon, authenticated;
