import assert from 'node:assert/strict';
import test from 'node:test';
import { readFile } from 'node:fs/promises';
import { PGlite } from '@electric-sql/pglite';

test('waitlist is write-only for the service, deduplicated and expires', async (t) => {
  const db = new PGlite();
  t.after(() => db.close());
  await db.exec(`
    create role anon; create role authenticated; create role service_role;
    create schema private; create schema cron;
    create function cron.schedule(text,text,text) returns bigint language sql as 'select 1::bigint';
  `);
  await db.exec(await readFile(new URL('../../migrations/20261213000000_android_waitlist.sql', import.meta.url), 'utf8'));
  for (const role of ['anon', 'authenticated']) {
    await db.exec('set role ' + role);
    await assert.rejects(db.exec("select public.register_android_interest('a@example.org')"), /permission denied/);
    await db.exec('reset role');
  }
  await db.exec('set role service_role');
  await db.exec("select public.register_android_interest('a@example.org'); select public.register_android_interest('A@example.org')");
  await assert.rejects(db.exec('select * from private.android_waitlist'), /permission denied/);
  await db.exec('reset role');
  const rows = async () => (await db.query('select * from private.android_waitlist')).rows;
  assert.equal((await rows()).length, 1);
  assert.equal((await rows())[0].consent_version, 'android-v1');
  await db.exec("update private.android_waitlist set requested_at=now()-interval '181 days'; select private.purge_android_waitlist()");
  assert.equal((await rows()).length, 0);
  await db.exec(`select public.register_android_interest(i || '@example.org') from generate_series(1,60) i`);
  await assert.rejects(db.exec("select public.register_android_interest('extra@example.org')"), /try_again_later/);
  assert.equal((await rows()).length, 60);
});
