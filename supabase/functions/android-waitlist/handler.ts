const origin = 'https://danjjan-policy.pages.dev';
const headers = {
  'Access-Control-Allow-Origin': origin,
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
  'Cache-Control': 'no-store',
  'Vary': 'Origin',
};

function reply(status: number) {
  return Response.json({ accepted: status === 200 }, { status, headers });
}

async function readSignup(request: Request) {
  const reader = request.body?.getReader();
  if (!reader) return null;
  const buffer = new Uint8Array(1024);
  let size = 0;
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    if (value.length > buffer.length - size) {
      await reader.cancel();
      return 'oversized';
    }
    buffer.set(value, size);
    size += value.length;
  }
  const body = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(buffer.subarray(0, size)));
  if (!body || body.consent !== true || body.version !== 'android-v1' ||
    typeof body.email !== 'string' || Object.keys(body).length !== 3) return null;
  const email = body.email.trim().toLowerCase();
  if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return null;
  return { email };
}

export function createWaitlistHandler(register: (email: string) => Promise<void>) {
  return async (request: Request): Promise<Response> => {
    if (request.headers.get('origin') !== origin) return reply(403);
    if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers });
    if (request.method !== 'POST') return reply(405);
    if (request.headers.get('content-type')?.split(';')[0].trim() !== 'application/json') {
      return reply(415);
    }
    const signup = await readSignup(request).catch(() => null);
    if (signup === 'oversized') return reply(413);
    if (!signup) return reply(400);
    try {
      await register(signup.email);
      return reply(200);
    } catch {
      // Never echo or log a submitted address or Postgres details.
      return reply(503);
    }
  };
}
