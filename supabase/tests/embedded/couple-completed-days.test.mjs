import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { after, before, beforeEach, test } from 'node:test';
import { PGlite } from '@electric-sql/pglite';

const db = new PGlite();
const load = path => readFile(new URL('../../' + path, import.meta.url), 'utf8');
const id = n => '00000000-0000-0000-0000-' + String(n).padStart(12, '0');
const [a, b, couple, other, partner, second] = [1, 2, 3, 4, 5, 6].map(id);
const login = user => db.query("select set_config('test.user', $1, false)", [user]);
const count = async () => (await db.query(
  'select public.get_couple_completed_day_count()::int as days'
)).rows[0].days;
const card = (user, day, pair = couple) => db.query(
  'insert into public.story_loop_cards(couple_id, couple_date, author_user_id) values ($1,$2,$3)',
  [pair, day, user]
);
const answer = (user, question) => db.query(
  "insert into public.daily_question_answers(daily_question_id,user_id,answer_text) values ($1,$2,'답변')",
  [question, user]
);
const day = '2026-12-01';
const later = '2026-12-09';

before(async () => {
  await db.exec(await load('test-fixtures/monthly-retrospective.sql'));
  await db.exec(`
    create table public.couple_recording_slot_settings(couple_id uuid primary key, slot_limit integer default 0 check (slot_limit between 0 and 10));
    insert into public.couple_recording_slot_settings values ('${couple}',3), ('${second}',0);
    insert into public.couples values
      ('${couple}','${a}','${b}','UTC','active'), ('${second}','${other}','${partner}','UTC','active');
    insert into public.daily_questions(id,couple_id,assigned_date) values
      ('${id(7)}','${couple}','${day}'), ('${id(8)}','${couple}','${later}'),
      ('${id(9)}','${second}','${day}');
  `);
  await db.exec(await load('migrations/20260629004000_fix_open_next_couple_recording_slot_ambiguity.sql'));
  const recordings = await load('migrations/20260626000000_create_couple_recordings.sql');
  await db.exec(recordings.slice(
    recordings.indexOf('create or replace function private.get_or_create_couple_recording_slot_settings('),
    recordings.indexOf('create or replace function private.delete_couple_recording_if_orphaned(')
  ));
  await db.exec('grant execute on function public.open_next_couple_recording_slot() to authenticated');
  await db.exec(await load('migrations/20261214000000_disable_free_recording_slot_opening.sql'));
  await card(a, day);
  await card(b, day);
  await answer(a, id(7));
  await answer(b, id(7));
  await db.exec(await load('migrations/20261214000100_track_couple_completed_days.sql'));
  await login(a);
  assert.equal(await count(), 1);
  await addDays(couple, 1, 365);
  await db.exec(await load('migrations/20261214000200_award_recording_slots.sql'));
  const initial = await progress();
  assert.equal(initial.slot_limit, 5);
  assert.equal(initial.milestones[0].achieved_on, '2020-04-09');
  assert.deepEqual(initial.milestones.map(row => row.slot_granted), [true, true, null]);
  await db.exec(`
    insert into auth.users values ('${a}'), ('${b}'), ('${other}'), ('${partner}');
    create table public.ai_question_curricula(version integer primary key);
    grant usage on schema auth to authenticated;
    grant select on public.couples to authenticated;
  `);
  const events = await load('migrations/20260721003000_add_app_activity_notifications.sql');
  await db.exec(events.slice(events.indexOf('create table public.app_notification_events'),
    events.indexOf('create or replace function private.notify_couple_activity_change')));
  await db.exec(await load('migrations/20261214000300_add_home_letters.sql'));
  assert.equal((await db.query('select id from public.home_letters')).rows.length, 4);
  assert.equal((await db.query('select id from public.app_notification_events')).rows.length, 0);
});
after(() => db.close());
beforeEach(async () => {
  await db.exec(`reset role;
    truncate private.service_notices, public.home_letters, public.app_notification_events, private.recording_slot_rewards, private.couple_completed_days, public.story_loop_cards, public.daily_question_answers;
    update public.couple_recording_slot_settings set slot_limit = case when couple_id = '${couple}' then 3 else 0 end`);
  await login(a);
});

test('서버 발행 권한, 중복 방지, 개인별 읽음과 푸시 이벤트를 검증한다', async () => {
  const publish = () => db.query(`select public.publish_service_notice(
    'release-01','공지','본문',now()+interval '1 day',$1) as sent`, [couple]);
  await db.exec('set role authenticated');
  await assert.rejects(publish(), {code:'42501'});
  await db.exec('set role service_role');
  assert.equal((await publish()).rows[0].sent, 2);
  assert.equal((await publish()).rows[0].sent, 0);
  await db.exec('reset role');
  const pushed = await db.query('select event_type, payload from public.app_notification_events');
  assert.equal(pushed.rows.length, 2);
  assert.ok(pushed.rows.every(row => row.event_type === 'service_notice' && !row.payload.body));
  const eligible = async () => (await db.query(`select public.is_home_letter_push_eligible(id, receiver_user_id) as ok
    from public.app_notification_events where receiver_user_id = $1`, [a])).rows[0].ok;
  assert.equal(await eligible(), true);
  await db.exec('set role authenticated');
  const unread = async () => (await db.query('select id from public.home_letters where read_at is null')).rows;
  const mine = await unread();
  assert.equal(mine.length, 1);
  const read = async () => (await db.query('select public.mark_home_letter_read($1) as ok', [mine[0].id])).rows[0].ok;
  await login(b);
  assert.equal(await read(), false);
  assert.equal((await unread()).length, 1);
  await login(a);
  assert.equal(await read(), true);
  assert.equal((await unread()).length, 0);
  await login(other);
  assert.equal((await unread()).length, 0);
  await db.exec('reset role');
  assert.equal(await eligible(), false);
});

test('전체 공지는 활성 커플에게만 발행하며 만료 시 숨긴다', async () => {
  await db.query("update public.couples set status='disconnected' where id=$1", [second]);
  try {
    const result = await db.query("select public.publish_service_notice('all','공지','점검 안내',now()+interval '1 hour') as sent");
    assert.equal(result.rows[0].sent, 2);
    await db.exec("update public.home_letters set expires_at=now()-interval '1 minute'; set role authenticated");
    assert.equal((await db.query('select * from public.home_letters')).rows.length, 0);
  } finally {
    await db.exec('reset role');
    await db.query("update public.couples set status='active' where id=$1", [second]);
  }
});

async function addDays(pair, start, end) {
  await db.query(`insert into private.couple_completed_days
    select $1, date '2020-01-01' + i - 1 from generate_series($2::int,$3::int) as days(i)
    on conflict do nothing`, [pair, start, end]);
}

async function progress() {
  return (await db.query('select public.get_recording_slot_progress() as data')).rows[0].data;
}

test('두 사람의 100번째 기록부터 목표마다 한 칸만 지급하고 기존 슬롯은 유지한다', async () => {
  await addDays(couple, 1, 99);
  assert.equal((await progress()).slot_limit, 3);
  await card(a, day);
  await card(b, day);
  await answer(a, id(7));
  await answer(b, id(7));
  await card(b, day);
  assert.equal((await progress()).slot_limit, 4);
  await addDays(couple, 100, 363);
  assert.equal((await progress()).slot_limit, 4);
  await addDays(couple, 364, 364);
  assert.equal((await progress()).slot_limit, 5);
  await addDays(couple, 365, 728);
  assert.equal((await progress()).slot_limit, 5);
  await addDays(couple, 729, 731);
  await addDays(couple, 729, 731);
  await login(b);
  await db.exec('set role authenticated');
  const result = await progress();
  assert.equal(result.completed_days, 732);
  assert.equal(result.slot_limit, 6);
  assert.deepEqual(result.milestones.map(row => row.days), [100,365,730]);
  assert.ok(result.milestones.every(row => row.slot_granted));
  await assert.rejects(db.query('select private.apply_recording_slot_rewards($1, null)', [second]), {code:'42501'});
  await login(other);
  assert.equal((await progress()).completed_days, 0);
  await db.exec('set role anon');
  await assert.rejects(progress(), {code:'42501'});
});

test('10칸 한도에 도달해도 이후 달성과 실제 지급을 구분한다', async () => {
  await db.query('update public.couple_recording_slot_settings set slot_limit = 9 where couple_id = $1', [couple]);
  await addDays(couple, 1, 730);
  const result = await progress();
  assert.equal(result.slot_limit, 10);
  assert.deepEqual(result.milestones.map(row => row.slot_granted), [true, false, false]);
  assert.equal((await db.query("select id from public.home_letters where kind='recording_slot_reward'")).rows.length, 2);
  assert.equal((await db.query("select id from public.app_notification_events where event_type='recording_slot_reward'")).rows.length, 2);
  assert.ok(result.milestones.every(row => row.achieved_on));
});

test('구버전의 슬롯 추가 요청을 거부하고 기존 슬롯 수를 보존한다', async () => {
  for (const role of ['anon', 'authenticated']) {
    await db.exec('set role ' + role);
    await assert.rejects(db.query('select * from public.open_next_couple_recording_slot()'), {code:'42501'});
    await db.exec('reset role');
  }
  const {rows} = await db.query('select slot_limit from public.couple_recording_slot_settings order by slot_limit');
  assert.deepEqual(rows, [{slot_limit:0}, {slot_limit:3}]);
});

test('배정일에 두 사람의 카드와 답변이 모두 있어야 누적하며 수정이나 추가로 중복되지 않는다', async () => {
  await card(a, day);
  await card(a, day);
  await card(b, later);
  await answer(a, id(7));
  await answer(b, id(7));
  assert.equal(await count(), 0);
  await card(b, day);
  await card(b, day);
  await db.exec("update public.daily_question_answers set answer_text = '수정'");
  assert.equal(await count(), 1);
  await card(a, later);
  await answer(b, id(8));
  assert.equal(await count(), 1);
  await answer(a, id(8));
  await login(b);
  assert.equal(await count(), 2);
  await db.exec('delete from public.story_loop_cards');
  assert.equal(await count(), 2);
});

test('다른 커플 기록과 직접 쓰기를 차단하고 연결된 커플의 합계만 제공한다', async () => {
  await card(other, day, second);
  await card(partner, day, second);
  await answer(other, id(9));
  await answer(partner, id(9));
  await db.exec('set role anon');
  await assert.rejects(count(), {code:'42501'});
  await db.exec('set role authenticated');
  assert.equal(await count(), 0);
  await assert.rejects(db.query('delete from private.couple_completed_days'), {code:'42501'});
  await login(other);
  assert.equal(await count(), 1);
  await login(id(100));
  await assert.rejects(count(), /active_couple_required/);
});

test('커플 데이터 삭제 시 누적 기록도 삭제한다', async () => {
  await card(a, day);
  await card(b, day);
  await answer(a, id(7));
  await answer(b, id(7));
  assert.equal(await count(), 1);
  await db.exec('begin');
  try {
    await db.query('delete from public.couples where id = $1', [couple]);
    assert.equal((await db.query('select * from private.couple_completed_days')).rows.length, 0);
  } finally {
    await db.exec('rollback');
  }
});
