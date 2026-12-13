import assert from 'node:assert/strict';
import test from 'node:test';
import { createWaitlistHandler } from '../../functions/android-waitlist/handler.ts';

const origin = 'https://danjjan-policy.pages.dev';
const signup = { email: ' User@Example.org ', consent: true, version: 'android-v1' };
function request(body: unknown, from = origin) {
  return new Request('https://example.org/notify', {
    method: 'POST',
    headers: { origin: from, 'content-type': 'application/json' },
    body: JSON.stringify(body),
  });
}

test('waitlist registers a normalized address only for explicit consent', async () => {
  const saved: string[] = [];
  const handle = createWaitlistHandler(async (email) => { saved.push(email); });
  const preflight = await handle(new Request('https://example.org/notify', {
    method: 'OPTIONS', headers: { origin },
  }));
  assert.equal(preflight.status, 204);
  assert.equal(preflight.headers.get('access-control-allow-origin'), origin);
  assert.equal((await handle(request(signup, 'https://other.example'))).status, 403);
  for (const invalid of [null, {}, { ...signup, email: 'a@@b.c' }, { ...signup, consent: false },
    { ...signup, version: 'android-v0' }, { ...signup, code: 'ABC234' }]) {
    assert.equal((await handle(request(invalid))).status, 400);
  }
  assert.equal((await handle(request('x'.repeat(1100)))).status, 413);
  assert.deepEqual(saved, []);
  assert.deepEqual(await (await handle(request(signup))).json(), { accepted: true });
  assert.deepEqual(saved, ['user@example.org']);
});

test('waitlist never returns database details or a false success', async () => {
  const handle = createWaitlistHandler(async () => { throw new Error('private'); });
  const response = await handle(request(signup));
  assert.equal(response.status, 503);
  assert.deepEqual(await response.json(), { accepted: false });
});
