import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';
import { PGlite } from '@electric-sql/pglite';

const migration = (name) =>
  readFile(new URL('../../migrations/' + name + '.sql', import.meta.url), 'utf8');

async function definition(file, name) {
  const sql = await migration(file);
  const start = sql.indexOf('create or replace function ' + name + '(');
  assert.ok(start >= 0);
  return sql.slice(start, sql.indexOf('$$;', start) + 3);
}

test('daily completion and consent rebuild keep other jobs, without feedback or its push', async () => {
  const db = new PGlite();
  try {
    await db.exec(`
      create schema private;
      create table ai_question_curricula(version int, question_count int, status text);
      insert into ai_question_curricula values (1,24,'active');
      create table daily_questions(id uuid default gen_random_uuid(), couple_id uuid default gen_random_uuid(),
        status text, created_at timestamptz default now(), updated_at timestamptz default now());
      create table ai_focused_questions(like daily_questions including defaults);
      create table ai_processing_jobs(id uuid default gen_random_uuid(),couple_id uuid,job_type text,
        daily_question_id uuid,focused_question_id uuid,status text default 'pending',
        claimed_by text,lease_expires_at timestamptz,completed_at timestamptz,last_error text);
      create table ai_question_feedbacks(feedback_text text);
      insert into ai_question_feedbacks values ('historical');
      create function private.notify_ai_feedback_ready() returns trigger language plpgsql as
        $$begin raise exception 'retired push'; end$$;
      create trigger ai_question_feedbacks_notify_ready after insert on ai_question_feedbacks
        for each row execute function private.notify_ai_feedback_ready();
      create function private.have_all_couple_members_granted_ai_consent(uuid) returns boolean
        language sql as $$select true$$;
      create function private.is_ai_personalization_enabled(uuid) returns boolean
        language sql as $$select true$$;
      create function private.completed_ai_foundation_question_ids(uuid,int) returns setof integer
        language sql as $$select 1$$;
      create function private.enqueue_ai_processing_job_source(uuid,uuid,uuid,text,text) returns void
        language sql as $$insert into public.ai_processing_jobs(couple_id,daily_question_id,focused_question_id,job_type)
          values ($1,$2,$3,$4)$$;
      create function private.enqueue_ai_processing_job(uuid,uuid,text,text) returns void
        language sql as $$select private.enqueue_ai_processing_job_source($1,$2,null,$3,$4)$$;
      create function public.complete_ai_processing_job(uuid,text,text) returns boolean
        language sql as $$update public.ai_processing_jobs set status=$2 where id=$1 returning true$$;
    `);
    await db.exec(await definition('20260723008000_process_generated_ai_questions',
      'private.enqueue_ai_learning_jobs_after_completed_question'));
    await db.exec(await definition('20260723004000_process_ai_focused_question_jobs',
      'public.expand_ai_rebuild_profile_job'));
    await db.exec(`
      create trigger enqueue after update on daily_questions for each row
        execute function private.enqueue_ai_learning_jobs_after_completed_question();
      insert into daily_questions(status) values ('pending');
      update daily_questions set status='completed';
      update ai_processing_jobs set status='succeeded' where job_type='generate_feedback';
      insert into ai_processing_jobs(job_type) values ('generate_feedback');
    `);
    const jobs = async () => (await db.query(
      "select job_type from ai_processing_jobs where status='pending' order by job_type"
    )).rows.map(row => row.job_type);
    const expected = ['extract_memories','select_curated_question'];
    const before = ['extract_memories', 'generate_feedback', 'select_curated_question'];
    assert.deepEqual(await jobs(), before);
    const retire = await migration('20261219000000_retire_daily_question_feedback');
    const changeFeedbackStatus = (status, from) => db.query(
      "update ai_processing_jobs set status=$1 where job_type='generate_feedback' and status=$2",
      [status, from],
    );
    await changeFeedbackStatus('processing', 'pending');
    await assert.rejects(db.exec(retire), /Feedback is being processed/);
    await changeFeedbackStatus('pending', 'processing');
    assert.deepEqual(await jobs(), before);
    await db.exec(retire);
    assert.deepEqual(await jobs(), expected);
    const history = await db.query(
      "select status from ai_processing_jobs where job_type='generate_feedback' order by status",
    );
    assert.deepEqual(history.rows.map(r => r.status), ['cancelled', 'succeeded']);
    assert.equal((await db.query('select * from ai_question_feedbacks')).rows[0].feedback_text,'historical');
    await db.exec(`
      insert into ai_question_feedbacks values ('legacy');
      update ai_processing_jobs set status='succeeded' where status='pending';
      update daily_questions set status='pending';
      update daily_questions set status='completed';
      update daily_questions set status='completed';
    `);
    assert.deepEqual(await jobs(),expected);
    await db.exec(`
      update ai_processing_jobs set status='succeeded' where status='pending';
      insert into ai_focused_questions(couple_id,status) select couple_id,'completed' from daily_questions;
      insert into ai_processing_jobs(couple_id,job_type,status,claimed_by,lease_expires_at)
        select couple_id,'rebuild_profile','processing','test',now()+interval '5 minutes' from daily_questions;
      select public.expand_ai_rebuild_profile_job(id) from ai_processing_jobs where job_type='rebuild_profile';
    `);
    assert.deepEqual(await jobs(), ['extract_memories', ...expected]);
    for (const [count, kind] of [[22,'generate_general_question'], [24,'generate_personalized_question']]) {
      await db.exec(`
        update ai_processing_jobs set status='succeeded' where status='pending';
        create or replace function private.completed_ai_foundation_question_ids(uuid,int) returns setof integer
          language sql as $$select generate_series(1,${count})$$;
        update daily_questions set status='pending';
        update daily_questions set status='completed';
      `);
      assert.deepEqual(await jobs(), ['extract_memories',kind,...(count===22?['select_curated_question']:[])]);
    }
  } finally {
    await db.close();
  }
});
