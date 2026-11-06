// اختبار شامل على `npm run dev` المحلي (مع DEV_ALLOW_LOCAL_ENDPOINTS=1):
// يسجّل تذكيرات لاشتراك وهمي، يشغّل الـ Cron، ويتأكد أن الإشعار وصل مشفّراً وصحيحاً.
//   node test/e2e.local.mjs [http://127.0.0.1:8787]
import assert from 'node:assert/strict';
import { createServer } from 'node:http';

import { decrypt, fakeBrowser } from './helpers.mjs';

const base = process.argv[2] ?? 'http://127.0.0.1:8787';
// أي فشل يُنهي العملية فوراً بدل أن يبقيها خادم الإشعارات الوهمي معلّقة.
process.on('unhandledRejection', (e) => { console.error(e); process.exit(1); });
setTimeout(() => { console.error('timeout'); process.exit(1); }, 60_000).unref();
const browser = fakeBrowser();
const received = [];

const push = createServer((req, res) => {
  const chunks = [];
  req.on('data', (c) => chunks.push(c));
  req.on('end', () => {
    received.push({ path: req.url, headers: req.headers, message: JSON.parse(decrypt(Buffer.concat(chunks), browser)) });
    res.writeHead(req.url.includes('gone') ? 410 : 201).end();
  });
});
await new Promise((r) => push.listen(0, '127.0.0.1', r));
const endpoint = `http://127.0.0.1:${push.address().port}/push/device-1`;

const config = await (await fetch(`${base}/api/config`)).json();
assert.ok(config.vapidPublicKey, 'config exposes VAPID public key');

const now = Date.now();
const sync = await fetch(`${base}/api/reminders`, {
  method: 'PUT',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({
    subscription: { endpoint, keys: browser.keys },
    reminders: [
      { id: 1, fireAt: new Date(now + 10_000).toISOString(), title: 'موعد الطبيب', body: 'يبدأ بعد 10 دقائق · الساعة 4:30 م' },
      { id: 2, fireAt: new Date(now + 3600_000).toISOString(), title: 'لاحقاً', body: '' },
    ],
  }),
});
assert.equal(sync.status, 200, await sync.clone().text());
assert.deepEqual(await sync.json(), { ok: true, scheduled: 2 });

await fetch(`${base}/cdn-cgi/handler/scheduled`);
await new Promise((r) => setTimeout(r, 1500));
assert.equal(received.length, 1, 'only the due reminder is sent');
assert.deepEqual(received[0].message, { id: 1, title: 'موعد الطبيب', body: 'يبدأ بعد 10 دقائق · الساعة 4:30 م' });
assert.match(received[0].headers.authorization, /^vapid t=.+, k=/);
assert.equal(received[0].headers['content-encoding'], 'aes128gcm');

await fetch(`${base}/cdn-cgi/handler/scheduled`);
await new Promise((r) => setTimeout(r, 1000));
assert.equal(received.length, 1, 'a sent reminder is not sent twice');

// استبدال القائمة بقائمة فارغة يلغي التذكير الثاني.
await fetch(`${base}/api/reminders`, {
  method: 'PUT',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({ subscription: { endpoint, keys: browser.keys }, reminders: [] }),
});

// اشتراك منتهٍ (410) يُحذف.
const gone = `http://127.0.0.1:${push.address().port}/push/gone`;
await fetch(`${base}/api/reminders`, {
  method: 'PUT',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({
    subscription: { endpoint: gone, keys: browser.keys },
    reminders: [{ id: 5, fireAt: new Date(now).toISOString(), title: 'x', body: '' }],
  }),
});
await fetch(`${base}/cdn-cgi/handler/scheduled`);
await new Promise((r) => setTimeout(r, 1500));
assert.equal(received.length, 2);
await fetch(`${base}/cdn-cgi/handler/scheduled`);
await new Promise((r) => setTimeout(r, 1000));
assert.equal(received.length, 2, 'expired subscription is removed');

const page = await fetch(`${base}/`);
assert.equal(page.status, 200);
assert.match(await page.text(), /مواعيدي/);
const deep = await fetch(`${base}/appointments/123`);
assert.equal(deep.status, 200, 'SPA fallback');

push.close();
console.log('e2e ok');
