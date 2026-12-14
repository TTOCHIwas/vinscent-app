create table private.recording_slot_rewards (
  couple_id uuid not null references public.couples(id) on delete cascade,
  milestone integer not null,
  achieved_on date not null,
  slot_granted boolean not null,
  primary key (couple_id, milestone)
);

revoke all on private.recording_slot_rewards from public, anon, authenticated;

create function private.recording_slot_milestones()
returns integer[]
language sql immutable
set search_path = ''
as $$ select array[100, 365, 730] $$;

create function private.apply_recording_slot_rewards(target_id uuid, completion_date date)
returns void
language plpgsql
set search_path = ''
as $$
declare
  total bigint;
  goal integer;
  slots integer;
  earned_on date;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtext('couple_recording_slot_settings'),
    pg_catalog.hashtext(target_id::text)
  );
  select count(*) into total from private.couple_completed_days where couple_id = target_id;

  foreach goal in array private.recording_slot_milestones() loop
    exit when goal > total;
    continue when exists (
      select 1 from private.recording_slot_rewards
      where couple_id = target_id and milestone = goal
    );

    earned_on := completion_date;
    if earned_on is null then
      -- 도입 이전 기록에는 실제 완료 시각이 없어 누적 순서에 해당하는 기록일을 사용한다.
      select couple_date into earned_on from private.couple_completed_days
      where couple_id = target_id order by couple_date offset (goal - 1) limit 1;
    end if;

    perform private.get_or_create_couple_recording_slot_settings(target_id);
    select slot_limit into strict slots from public.couple_recording_slot_settings
    where couple_id = target_id for update;

    insert into private.recording_slot_rewards (couple_id, milestone, achieved_on, slot_granted)
    values (target_id, goal, earned_on, slots < 10)
    on conflict do nothing;
    if found and slots < 10 then
      update public.couple_recording_slot_settings
      set slot_limit = slot_limit + 1 where couple_id = target_id;
    end if;
  end loop;
end;
$$;

create function private.award_recording_slots_on_completion()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  perform private.apply_recording_slot_rewards(
    new.couple_id, private.current_date_in_timezone(c.timezone)
  ) from public.couples c where c.id = new.couple_id;
  return new;
end;
$$;

revoke execute on function private.recording_slot_milestones(),
  private.apply_recording_slot_rewards(uuid, date),
  private.award_recording_slots_on_completion() from public, anon, authenticated;

create trigger award_recording_slots_on_completion
  after insert on private.couple_completed_days
  for each row execute function private.award_recording_slots_on_completion();

do $$
declare
  pair_id uuid;
begin
  for pair_id in
    select couple_id from private.couple_completed_days
    group by couple_id having count(*) >= (private.recording_slot_milestones())[1]
  loop
    perform private.apply_recording_slot_rewards(pair_id, null);
  end loop;
end;
$$;

create function public.get_recording_slot_progress()
returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  pair public.couples%rowtype := private.get_active_couple_for_current_user();
begin
  return jsonb_build_object(
    'couple_id', pair.id,
    'completed_days', (select count(*) from private.couple_completed_days where couple_id = pair.id),
    'slot_limit', coalesce((select slot_limit from public.couple_recording_slot_settings where couple_id = pair.id), 0),
    'milestones', (
      select jsonb_agg(jsonb_build_object(
        'days', goal, 'achieved_on', r.achieved_on, 'slot_granted', r.slot_granted
      ) order by goal)
      from unnest(private.recording_slot_milestones()) as goals(goal)
      left join private.recording_slot_rewards r on r.couple_id = pair.id and r.milestone = goal
    )
  );
end;
$$;

revoke execute on function public.get_recording_slot_progress() from public, anon, authenticated;
grant execute on function public.get_recording_slot_progress() to authenticated;
