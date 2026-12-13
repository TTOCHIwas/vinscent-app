// Loaded once by the shared X240 edge router, before spawning any per-request worker.
// null preserves normal routing, true admits one signup, Response stops the request.
export function createWaitlistGuard() {
  const origin = 'https://danjjan-policy.pages.dev';
  const cors = {
    'Access-Control-Allow-Origin': origin,
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
    'Access-Control-Max-Age': '600',
    'Cache-Control': 'no-store',
    Vary: 'Origin',
  };
  const recent = [];
  return (req, now = Date.now()) => {
    if (new URL(req.url).pathname !== '/android-waitlist') return null;
    if (req.headers.get('origin') !== origin) return new Response(null, {status: 403});
    if (req.method === 'OPTIONS') return new Response(null, {status: 204, headers: cors});
    if (req.method !== 'POST') return new Response(null, {status: 405, headers: cors});
    if (Number(req.headers.get('content-length')) > 1024) {
      return new Response(null, {status: 413, headers: cors});
    }
    if (req.headers.get('content-type')?.split(';')[0].trim() !== 'application/json') {
      return new Response(null, {status: 415, headers: cors});
    }
    // The aggregate caps also apply if the client header is missing or unreliable.
    const client = (req.headers.get('cf-connecting-ip') || 'unknown').slice(0, 45);
    while (recent.length && recent[0].at <= now - 60000) recent.shift();
    if (recent.length >= 60 ||
        recent.filter(item => item.at > now - 1000).length >= 4 ||
        recent.filter(item => item.client === client).length >= 5) {
      return new Response(null, {status: 429, headers: {...cors, 'Retry-After': '60'}});
    }
    const record = {client, at: now};
    recent.push(record);
    setTimeout(() => {
      const index = recent.indexOf(record);
      if (index >= 0) recent.splice(index, 1);
    }, 60000).unref?.();
    return true;
  };
}
