-- Keep historical feedback, moderation references and read RPCs for older clients.
-- Replace only the enqueue blocks. Reject drift rather than overwriting unrelated AI logic.
do $migration$
declare
  daily regprocedure := 'private.enqueue_ai_learning_jobs_after_completed_question()';
  rebuild regprocedure := 'public.expand_ai_rebuild_profile_job(uuid)';
  daily_definition text := pg_get_functiondef(daily);
  rebuild_definition text := pg_get_functiondef(rebuild);
  daily_call constant text := $daily$  perform private.enqueue_ai_processing_job(
    new.couple_id,
    new.id,
    'generate_feedback',
    'generate_feedback:' || new.id::text
  );$daily$;
  rebuild_call constant text := $rebuild$    if completed_question.source_type = 'daily' then
      perform private.enqueue_ai_processing_job_source(
        target_job.couple_id,
        completed_question.instance_id,
        null,
        'generate_feedback',
        'rebuild:' || target_job.id::text
          || ':feedback:' || completed_question.instance_id::text
      );
    end if;$rebuild$;
begin
  if strpos(daily_definition, daily_call) = 0
    or strpos(rebuild_definition, rebuild_call) = 0
  then
    raise exception 'Unexpected AI enqueue definitions; review before retiring feedback';
  end if;

  -- Do not interrupt a worker or race a completion while switching both producers.
  lock table public.daily_questions in share row exclusive mode nowait;
  lock table public.ai_processing_jobs in share row exclusive mode nowait;
  lock table public.ai_question_feedbacks in access exclusive mode nowait;
  if exists (
    select from public.ai_processing_jobs
    where job_type = 'generate_feedback' and status = 'processing'
  ) then
    raise exception 'Feedback is being processed; retry after the worker finishes';
  end if;

  execute replace(daily_definition, daily_call, '');
  execute replace(rebuild_definition, rebuild_call, '');
  if strpos(pg_get_functiondef(daily), 'generate_feedback') > 0
    or strpos(pg_get_functiondef(rebuild), 'generate_feedback') > 0
  then
    raise exception 'Unexpected feedback enqueue path';
  end if;

  drop trigger ai_question_feedbacks_notify_ready on public.ai_question_feedbacks;
  drop function private.notify_ai_feedback_ready();

  update public.ai_processing_jobs
  set status = 'cancelled', completed_at = now(), last_error = 'feedback_retired'
  where job_type = 'generate_feedback' and status = 'pending';
end;
$migration$;
