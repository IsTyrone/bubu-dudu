// The online counter for promo codes, on Cloudflare. The game sends a code, and gets the diamonds if there are uses left.
// Codes can't be made from here, only with make_code.js by whoever owns the Cloudflare account.
export default {
  async fetch(request, env) {
    const answer = (status, body) => Response.json(body, { status, headers: { 'Access-Control-Allow-Origin': '*' } });
    const asked = new URL(request.url).searchParams, code = asked.get('code') ?? '', device = asked.get('device') ?? '';
    if (request.method !== 'POST' || !/^[A-Z0-9]{3,16}$/.test(code) || !/^[0-9a-f]{32}$/.test(device)) return answer(400, {});
    // 20 tries a minute for each internet connection, against guessing. The first four parts of a long (IPv6) address are one connection.
    const connection = (request.headers.get('CF-Connecting-IP') ?? '').split(':').slice(0, 4).join(':');
    if (!(await env.LIMIT.limit({ key: connection })).success) return answer(429, {});
    // One statement, so two people can't both take the last use. A device that asks again (the answer got lost) isn't counted twice.
    await env.DB.prepare(`INSERT INTO redemptions (code, device, at) SELECT code, ?2, unixepoch() FROM codes
      WHERE code = ?1 AND (SELECT COUNT(*) FROM redemptions WHERE code = ?1) < uses ON CONFLICT DO NOTHING`).bind(code, device).run();
    const found = await env.DB.prepare(`SELECT diamonds, EXISTS (SELECT 1 FROM redemptions WHERE code = ?1 AND device = ?2) AS mine
      FROM codes WHERE code = ?1`).bind(code, device).first();
    if (!found) return answer(404, {});
    return found.mine ? answer(200, { diamonds: found.diamonds }) : answer(410, {});
  },
};
