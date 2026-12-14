alter table public.app_notification_events drop constraint app_notification_events_type_check;
alter table public.app_notification_events add constraint app_notification_events_type_check
  check (event_type in (
    'couple_setup_started', 'couple_setup_completed', 'couple_character_updated',
    'couple_reconnected', 'ai_feedback_ready', 'ai_memory_review_ready',
    'ai_personalization_activated', 'ai_direct_answer_ready', 'ai_direct_answer_failed',
    'ai_focused_partner_waiting', 'service_notice', 'recording_slot_reward'
  ));

create table private.service_notices (
  notice_key text primary key check (notice_key ~ '^[a-zA-Z0-9_-]{1,100}$'),
  title text not null check (char_length(btrim(title)) between 1 and 80),
  body text not null check (char_length(btrim(body)) between 1 and 3000),
  expires_at timestamptz not null,
  published_at timestamptz not null default now(),
  check (expires_at > published_at)
);
revoke all on private.service_notices from public, anon, authenticated;

create table public.home_letters (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples(id) on delete cascade,
  receiver_user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('service_notice', 'recording_slot_reward')),
  source_key text not null,
  title text not null,
  body text not null,
  created_at timestamptz not null default now(),
  expires_at timestamptz,
  read_at timestamptz,
  unique (couple_id, receiver_user_id, kind, source_key)
);
create index home_letters_unread_idx on public.home_letters
  (receiver_user_id, couple_id, created_at desc) where read_at is null;
alter table public.home_letters enable row level security;
revoke all on public.home_letters from public, anon, authenticated;
grant select on public.home_letters to authenticated, service_role;
create policy home_letters_receiver on public.home_letters for select to authenticated
  using (
    receiver_user_id = (select auth.uid())
    and (expires_at is null or expires_at > now())
    and exists (
      select 1 from public.couples c where c.id = home_letters.couple_id
        and c.status = 'active' and home_letters.receiver_user_id in (c.user_a_id, c.user_b_id)
    )
  );

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime' and not puballtables)
    and not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime'
      and schemaname = 'public' and tablename = 'home_letters') then
    alter publication supabase_realtime add table public.home_letters;
  end if;
end;
$$;

create function public.mark_home_letter_read(letter_id uuid)
returns boolean
language plpgsql security definer
set search_path = ''
as $$
begin
  update public.home_letters l set read_at = coalesce(l.read_at, now())
  where l.id = letter_id and l.receiver_user_id = auth.uid()
    and l.couple_id = (select (private.get_active_couple_for_current_user()).id);
  return found;
end;
$$;
revoke execute on function public.mark_home_letter_read(uuid) from public, anon, authenticated;
grant execute on function public.mark_home_letter_read(uuid) to authenticated;

create function public.publish_service_notice(
  requested_key text, requested_title text, requested_body text,
  requested_expires_at timestamptz, target_couple_id uuid default null
)
returns integer
language plpgsql security definer
set search_path = ''
as $$
declare
  recipients integer;
begin
  insert into private.service_notices (notice_key, title, body, expires_at)
  values (requested_key, btrim(requested_title), btrim(requested_body), requested_expires_at)
  on conflict do nothing;
  if not found then return 0; end if;

  insert into public.home_letters (couple_id, receiver_user_id, kind, source_key, title, body, expires_at)
  select c.id, member_id, 'service_notice', requested_key,
    btrim(requested_title), btrim(requested_body), requested_expires_at
  from public.couples c
  cross join lateral unnest(array[c.user_a_id,c.user_b_id]) as members(member_id)
  where c.status = 'active' and member_id is not null
    and (target_couple_id is null or c.id = target_couple_id);
  get diagnostics recipients = row_count;
  return recipients;
end;
$$;
revoke execute on function public.publish_service_notice(text,text,text,timestamptz,uuid)
  from public, anon, authenticated;
grant execute on function public.publish_service_notice(text,text,text,timestamptz,uuid) to service_role;

create function private.create_slot_reward_letters(pair_id uuid, goal integer)
returns void
language sql
set search_path = ''
as $$
  insert into public.home_letters (couple_id, receiver_user_id, kind, source_key, title, body)
  select c.id, member_id, 'recording_slot_reward', goal::text,
    '함께 기록한 ' || goal || '일을 축하해요!',
    '두 사람이 카드와 답변을 남긴 날이 ' || goal || '일이 됐어요. 둘이 쓰는 녹음 보관함이 한 칸 더 열렸어요.'
  from public.couples c
  cross join lateral unnest(array[c.user_a_id,c.user_b_id]) as members(member_id)
  where c.id = pair_id and c.status = 'active' and member_id is not null
  on conflict do nothing;
$$;

create function private.on_slot_reward_letter()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  perform private.create_slot_reward_letters(new.couple_id, new.milestone);
  return new;
end;
$$;

create trigger send_slot_reward_letter after insert on private.recording_slot_rewards
  for each row when (new.slot_granted) execute function private.on_slot_reward_letter();

-- 소급 지급분은 홈에만 표시하고 이전 달성 건의 푸시를 일괄 발송하지 않는다.
select private.create_slot_reward_letters(couple_id, milestone)
from private.recording_slot_rewards where slot_granted;

create function private.enqueue_home_letter_push()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  perform private.emit_app_notification_event(
    new.couple_id, null, new.receiver_user_id, new.kind, null, null,
    jsonb_build_object('letter_id', new.id), 'home-letter:' || new.id::text
  );
  return new;
end;
$$;
revoke execute on function private.create_slot_reward_letters(uuid,integer),
  private.on_slot_reward_letter(), private.enqueue_home_letter_push() from public, anon, authenticated;
create trigger enqueue_home_letter_push after insert on public.home_letters
  for each row execute function private.enqueue_home_letter_push();

create function public.is_home_letter_push_eligible(event_id uuid, recipient_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.app_notification_events e
    join public.home_letters l on l.id = (e.payload->>'letter_id')::uuid
      and l.receiver_user_id = e.receiver_user_id and l.couple_id = e.couple_id
    join public.couples c on c.id = e.couple_id
    where e.id = event_id and e.receiver_user_id = recipient_id
      and c.status = 'active' and recipient_id in (c.user_a_id, c.user_b_id)
      and l.read_at is null and (l.expires_at is null or l.expires_at > now())
  );
$$;
revoke execute on function public.is_home_letter_push_eligible(uuid,uuid)
  from public, anon, authenticated;
grant execute on function public.is_home_letter_push_eligible(uuid,uuid) to service_role;
