// خادم «مواعيدي» على Cloudflare Workers:
// - يقدّم نسخة الويب (build/web) كملفات ثابتة.
// - PUT /api/reminders: يستبدل قائمة التذكيرات القادمة لجهاز واحد.
// - كل دقيقة (Cron): يرسل التذكيرات التي حان وقتها ثم يحذفها.

import { importVapidKey, sendPush } from './webpush.js';

const MAX_REMINDERS = 500;
const MAX_TITLE = 200;
const MAX_BODY = 300;
/** يُرسل التذكير إن كان وقته خلال هذه المدة القادمة (الـ Cron يعمل كل دقيقة). */
const SEND_AHEAD_MS = 30_000;
/** تذكير تأخّر أكثر من هذا (الخادم كان متوقفاً مثلاً) يُحذف دون إرسال. */
const STALE_MS = 60 * 60_000;
const BATCH = 200;

/** خدمات الإشعارات المعروفة فقط — حتى لا يُستخدم الخادم لإرسال طلبات لعناوين أخرى. */
const PUSH_HOSTS = [
  /^fcm\.googleapis\.com$/,
  /^([a-z0-9-]+\.)*push\.apple\.com$/,
  /^updates\.push\.services\.mozilla\.com$/,
  /^([a-z0-9-]+\.)*notify\.windows\.com$/,
];

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, PUT, OPTIONS',
  'Access-Control-Allow-Headers': 'content-type',
  'Access-Control-Max-Age': '86400',
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store', ...CORS },
  });
}

function allowedEndpoint(endpoint, env) {
  let url;
  try {
    url = new URL(endpoint);
  } catch {
    return false;
  }
  if (env.DEV_ALLOW_LOCAL_ENDPOINTS === '1' && url.hostname === '127.0.0.1') return true;
  return url.protocol === 'https:' && PUSH_HOSTS.some((re) => re.test(url.hostname));
}

function isB64url(value, min, max) {
  return typeof value === 'string' && value.length >= min && value.length <= max && /^[A-Za-z0-9_-]+$/.test(value);
}

/** يتحقق من جسم الطلب ويعيد {subscription, reminders} أو رسالة خطأ. */
export function parseSyncBody(body, env, now = Date.now()) {
  const sub = body?.subscription;
  if (!sub || typeof sub.endpoint !== 'string' || sub.endpoint.length > 1024) return { error: 'subscription' };
  if (!allowedEndpoint(sub.endpoint, env)) return { error: 'endpoint' };
  const p256dh = sub.keys?.p256dh;
  const auth = sub.keys?.auth;
  if (!isB64url(p256dh, 80, 100) || !isB64url(auth, 16, 64)) return { error: 'keys' };

  const list = body.reminders;
  if (!Array.isArray(list) || list.length > MAX_REMINDERS) return { error: 'reminders' };
  const maxFuture = now + 400 * 24 * 3600_000;
  const reminders = [];
  const seen = new Set();
  for (const r of list) {
    const id = r?.id;
    const fireAt = Date.parse(r?.fireAt);
    if (!Number.isSafeInteger(id) || seen.has(id)) return { error: 'reminder.id' };
    if (!Number.isFinite(fireAt) || fireAt > maxFuture) return { error: 'reminder.fireAt' };
    if (typeof r.title !== 'string' || !r.title.trim() || r.title.length > MAX_TITLE) return { error: 'reminder.title' };
    if (typeof r.body !== 'string' || r.body.length > MAX_BODY) return { error: 'reminder.body' };
    seen.add(id);
    if (fireAt < now - STALE_MS) continue;
    reminders.push({ id, fireAt, title: r.title, body: r.body });
  }
  return { subscription: { endpoint: sub.endpoint, p256dh, auth }, reminders };
}

async function handleSync(request, env) {
  let body;
  try {
    body = await request.json();
  } catch {
    return json({ error: 'json' }, 400);
  }
  const parsed = parseSyncBody(body, env);
  if (parsed.error) return json({ error: parsed.error }, 400);
  const { subscription: s, reminders } = parsed;
  const now = Date.now();

  const statements = [env.DB.prepare('DELETE FROM reminders WHERE endpoint = ?').bind(s.endpoint)];
  if (reminders.length === 0) {
    // لا تذكيرات قادمة: لا داعي للاحتفاظ بالاشتراك.
    statements.push(env.DB.prepare('DELETE FROM subscriptions WHERE endpoint = ?').bind(s.endpoint));
  } else {
    statements.push(
      env.DB.prepare(
        `INSERT INTO subscriptions (endpoint, p256dh, auth, updated_at) VALUES (?, ?, ?, ?)
         ON CONFLICT (endpoint) DO UPDATE SET p256dh = excluded.p256dh, auth = excluded.auth, updated_at = excluded.updated_at`,
      ).bind(s.endpoint, s.p256dh, s.auth, now),
    );
    const insert = env.DB.prepare(
      'INSERT INTO reminders (endpoint, appointment_id, fire_at, title, body) VALUES (?, ?, ?, ?, ?)',
    );
    for (const r of reminders) statements.push(insert.bind(s.endpoint, r.id, r.fireAt, r.title, r.body));
  }
  // عنوان الموقع يُستخدم كجهة اتصال في توقيع VAPID إن لم يُضبط VAPID_SUBJECT.
  statements.push(
    env.DB.prepare(`INSERT INTO meta (key, value) VALUES ('origin', ?) ON CONFLICT (key) DO UPDATE SET value = excluded.value`)
      .bind(new URL(request.url).origin),
  );
  await env.DB.batch(statements);
  return json({ ok: true, scheduled: reminders.length });
}

/** يسلّم المواعيد المعلّقة لأول جهاز يطلبها ويحذفها في العملية نفسها. */
async function claimImport(env) {
  const [rows] = await env.DB.batch([
    env.DB.prepare('SELECT payload FROM pending_import ORDER BY id'),
    env.DB.prepare('DELETE FROM pending_import'),
  ]);
  const appointments = rows.results.map((r) => JSON.parse(r.payload));
  return json({ appointments });
}

async function vapidSubject(env) {
  if (env.VAPID_SUBJECT) return env.VAPID_SUBJECT;
  const row = await env.DB.prepare(`SELECT value FROM meta WHERE key = 'origin'`).first();
  const origin = row?.value;
  return origin && origin.startsWith('https://') ? origin : 'mailto:admin@localhost';
}

/** يرسل التذكيرات المستحقة. يعيد عدد ما أُرسل. */
export async function sendDueReminders(env, now = Date.now(), fetchImpl = fetch) {
  if (!env.VAPID_PUBLIC_KEY || !env.VAPID_PRIVATE_KEY) {
    console.error('VAPID keys are not configured');
    return 0;
  }
  await env.DB.prepare('DELETE FROM reminders WHERE fire_at < ?').bind(now - STALE_MS).run();

  const { results } = await env.DB.prepare(
    `SELECT r.endpoint, r.appointment_id, r.fire_at, r.title, r.body, s.p256dh, s.auth
       FROM reminders r JOIN subscriptions s ON s.endpoint = r.endpoint
      WHERE r.fire_at <= ?
      ORDER BY r.fire_at
      LIMIT ${BATCH}`,
  ).bind(now + SEND_AHEAD_MS).all();
  if (!results.length) return 0;

  const vapid = {
    signingKey: await importVapidKey(env.VAPID_PUBLIC_KEY, env.VAPID_PRIVATE_KEY),
    publicKey: env.VAPID_PUBLIC_KEY,
    subject: await vapidSubject(env),
  };

  let sent = 0;
  const done = [];
  const gone = new Set();
  await Promise.all(
    results.map(async (row) => {
      if (gone.has(row.endpoint)) return;
      try {
        const response = await sendPush(
          { endpoint: row.endpoint, p256dh: row.p256dh, auth: row.auth },
          { id: row.appointment_id, title: row.title, body: row.body },
          vapid,
          fetchImpl,
        );
        if (response.ok) {
          sent++;
          done.push(row);
        } else if (response.status === 404 || response.status === 410) {
          // ألغى المستخدم الاشتراك أو حذف التطبيق.
          gone.add(row.endpoint);
        } else if (response.status === 429 || response.status >= 500) {
          // خطأ مؤقت: يُعاد في الدقيقة التالية.
          console.warn('push retry later', response.status);
        } else {
          console.error('push rejected', response.status, await response.text());
          done.push(row);
        }
      } catch (e) {
        console.error('push failed', e);
      }
    }),
  );

  const del = env.DB.prepare('DELETE FROM reminders WHERE endpoint = ? AND appointment_id = ?');
  const statements = done.map((r) => del.bind(r.endpoint, r.appointment_id));
  for (const endpoint of gone) {
    statements.push(env.DB.prepare('DELETE FROM reminders WHERE endpoint = ?').bind(endpoint));
    statements.push(env.DB.prepare('DELETE FROM subscriptions WHERE endpoint = ?').bind(endpoint));
  }
  if (statements.length) await env.DB.batch(statements);
  return sent;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname.startsWith('/api/')) {
      if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });
      if (url.pathname === '/api/config' && request.method === 'GET') {
        if (!env.VAPID_PUBLIC_KEY) return json({ error: 'not configured' }, 503);
        return json({ vapidPublicKey: env.VAPID_PUBLIC_KEY });
      }
      if (url.pathname === '/api/reminders' && request.method === 'PUT') return handleSync(request, env);
      if (url.pathname === '/api/import/claim' && request.method === 'POST') return claimImport(env);
      return json({ error: 'not found' }, 404);
    }
    return env.ASSETS.fetch(request);
  },

  async scheduled(_controller, env, ctx) {
    ctx.waitUntil(sendDueReminders(env));
  },
};
