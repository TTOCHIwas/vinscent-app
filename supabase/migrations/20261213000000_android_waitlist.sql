-- No relationship to auth.users, couples or invitation codes.
create table private.android_waitlist (
  email text primary key check (
    char_length(email) <= 254 and email = lower(email)
    and email ~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$'
  ),
  requested_at timestamptz not null default now(),
  consent_version text not null check (consent_version = 'android-v1')
);
create index android_waitlist_requested_idx on private.android_waitlist (requested_at);
alter table private.android_waitlist enable row level security;
revoke all on private.android_waitlist from public, anon, authenticated, service_role;

create function public.register_android_interest(address text)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  -- Bound new registrations even if the public edge is called directly.
  perform pg_advisory_xact_lock(hashtext('private.android_waitlist'));
  if (select count(*) from private.android_waitlist
      where requested_at >= now() - interval '1 minute') >= 60 then
    raise exception 'try_again_later';
  end if;
  insert into private.android_waitlist (email, consent_version)
    values (lower(btrim(address)), 'android-v1')
    on conflict (email) do nothing;
end;
$$;
revoke all on function public.register_android_interest(text) from public, anon, authenticated;
grant execute on function public.register_android_interest(text) to service_role;

create function private.purge_android_waitlist()
returns void language sql security definer set search_path = ''
as $$
  delete from private.android_waitlist where requested_at <= now() - interval '179 days 23 hours';
$$;
revoke all on function private.purge_android_waitlist() from public, anon, authenticated, service_role;
select cron.schedule('purge-android-waitlist', '17 * * * *', 'select private.purge_android_waitlist()');
