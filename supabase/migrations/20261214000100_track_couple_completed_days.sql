create table private.couple_completed_days (
  couple_id uuid not null references public.couples(id) on delete cascade,
  couple_date date not null,
  primary key (couple_id, couple_date)
);

revoke all on private.couple_completed_days from public, anon, authenticated;

create view private.qualifying_couple_days as
select q.couple_id, q.assigned_date as couple_date
from public.daily_questions q
join public.couples c on c.id = q.couple_id
where exists (
  select 1 from public.daily_question_answers a
  where a.daily_question_id = q.id and a.user_id = c.user_a_id
) and exists (
  select 1 from public.daily_question_answers a
  where a.daily_question_id = q.id and a.user_id = c.user_b_id
) and exists (
  select 1 from public.story_loop_cards s
  where s.couple_id = q.couple_id and s.couple_date = q.assigned_date
    and s.author_user_id = c.user_a_id
) and exists (
  select 1 from public.story_loop_cards s
  where s.couple_id = q.couple_id and s.couple_date = q.assigned_date
    and s.author_user_id = c.user_b_id
);

revoke all on private.qualifying_couple_days from public, anon, authenticated;

create function private.record_couple_completed_day()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_couple uuid;
  target_date date;
begin
  if tg_table_name = 'story_loop_cards' then
    target_couple := new.couple_id;
    target_date := new.couple_date;
  else
    select q.couple_id, q.assigned_date into strict target_couple, target_date
    from public.daily_questions q where q.id = new.daily_question_id;
  end if;

  -- 마지막 카드와 답변이 동시에 저장돼도 뒤에서 확인하는 쪽이 앞선 커밋을 볼 수 있게 한다.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtext('completed_day:' || target_couple::text),
    target_date - date '2000-01-01'
  );

  insert into private.couple_completed_days (couple_id, couple_date)
  select d.couple_id, d.couple_date
  from private.qualifying_couple_days d
  where d.couple_id = target_couple and d.couple_date = target_date
  on conflict do nothing;
  return new;
end;
$$;

revoke execute on function private.record_couple_completed_day()
  from public, anon, authenticated;

create trigger record_completed_day_after_card
  after insert on public.story_loop_cards
  for each row execute function private.record_couple_completed_day();

create trigger record_completed_day_after_answer
  after insert on public.daily_question_answers
  for each row execute function private.record_couple_completed_day();

insert into private.couple_completed_days (couple_id, couple_date)
select couple_id, couple_date from private.qualifying_couple_days
on conflict do nothing;

create function public.get_couple_completed_day_count()
returns bigint
language sql
security definer
set search_path = ''
as $$
  select count(*) from private.couple_completed_days
  where couple_id = (select (private.get_active_couple_for_current_user()).id);
$$;

revoke execute on function public.get_couple_completed_day_count()
  from public, anon, authenticated;
grant execute on function public.get_couple_completed_day_count() to authenticated;
