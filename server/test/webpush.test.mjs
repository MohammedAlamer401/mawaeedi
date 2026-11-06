import assert from 'node:assert/strict';
import { createPublicKey, verify, webcrypto } from 'node:crypto';
import { test } from 'node:test';

import { parseSyncBody } from '../src/index.js';
import { decrypt, fakeBrowser } from './helpers.mjs';
import { b64urlEncode, encryptPayload, importVapidKey, sendPush, vapidToken } from '../src/webpush.js';

async function vapidPair() {
  const pair = await webcrypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign']);
  const publicKey = b64urlEncode(await webcrypto.subtle.exportKey('raw', pair.publicKey));
  const d = (await webcrypto.subtle.exportKey('jwk', pair.privateKey)).d;
  return { publicKey, d };
}

test('aes128gcm payload decrypts with an independent implementation (http_ece)', async () => {
  const browser = fakeBrowser();
  const message = JSON.stringify({ id: 7, title: 'موعد الطبيب', body: 'يبدأ بعد 10 دقائق' });
  const body = await encryptPayload(new TextEncoder().encode(message), browser.keys);
  assert.equal(decrypt(body, browser).toString('utf8'), message);
});

test('VAPID token is a valid ES256 JWT for the push service origin', async () => {
  const { publicKey, d } = await vapidPair();
  const key = await importVapidKey(publicKey, d);
  const jwt = await vapidToken(key, 'https://web.push.apple.com', 'https://example.test', 1_000_000);
  const [h, c, s] = jwt.split('.');
  assert.deepEqual(JSON.parse(Buffer.from(h, 'base64url')), { typ: 'JWT', alg: 'ES256' });
  const claims = JSON.parse(Buffer.from(c, 'base64url'));
  assert.equal(claims.aud, 'https://web.push.apple.com');
  assert.equal(claims.exp, 1_000_000 + 12 * 3600);
  assert.equal(claims.sub, 'https://example.test');

  const raw = Buffer.from(publicKey, 'base64url');
  const pub = createPublicKey({
    key: { kty: 'EC', crv: 'P-256', x: raw.subarray(1, 33).toString('base64url'), y: raw.subarray(33).toString('base64url') },
    format: 'jwk',
  });
  const ok = verify('sha256', Buffer.from(`${h}.${c}`), { key: pub, dsaEncoding: 'ieee-p1363' }, Buffer.from(s, 'base64url'));
  assert.ok(ok, 'signature verifies');
});

test('sendPush posts the encrypted message with Web Push headers', async () => {
  const browser = fakeBrowser();
  const { publicKey, d } = await vapidPair();
  let captured;
  const response = await sendPush(
    { endpoint: 'https://fcm.googleapis.com/fcm/send/abc', ...browser.keys },
    { id: 1, title: 'اجتماع', body: 'حان موعدك الآن' },
    { signingKey: await importVapidKey(publicKey, d), publicKey, subject: 'https://example.test' },
    async (url, init) => {
      captured = { url, init };
      return new Response(null, { status: 201 });
    },
  );
  assert.equal(response.status, 201);
  assert.equal(captured.url, 'https://fcm.googleapis.com/fcm/send/abc');
  assert.equal(captured.init.headers['Content-Encoding'], 'aes128gcm');
  assert.match(captured.init.headers.Authorization, new RegExp(`^vapid t=[^.]+\\.[^.]+\\.[^,]+, k=${publicKey}$`));
  assert.deepEqual(JSON.parse(decrypt(captured.init.body, browser)), { id: 1, title: 'اجتماع', body: 'حان موعدك الآن' });
});

test('sync body validation', () => {
  const now = Date.parse('2026-11-06T10:00:00Z');
  const keys = fakeBrowser().keys;
  const good = {
    subscription: { endpoint: 'https://web.push.apple.com/QGuQ', keys },
    reminders: [
      { id: 1, fireAt: '2026-11-06T10:30:00Z', title: 'أ', body: 'ب' },
      { id: 2, fireAt: '2026-11-06T07:00:00Z', title: 'قديم', body: '' },
    ],
  };
  const parsed = parseSyncBody(good, {}, now);
  assert.equal(parsed.error, undefined);
  assert.deepEqual(parsed.reminders.map((r) => r.id), [1], 'stale reminders are dropped');

  const bad = (patch) => parseSyncBody({ ...good, ...patch }, {}, now).error;
  assert.equal(bad({ subscription: { endpoint: 'https://evil.example/x', keys } }), 'endpoint');
  assert.equal(bad({ subscription: { endpoint: 'http://127.0.0.1:9/x', keys } }), 'endpoint');
  assert.equal(bad({ subscription: { endpoint: 'https://fcm.googleapis.com/x', keys: { p256dh: 'x', auth: 'y' } } }), 'keys');
  assert.equal(bad({ reminders: [{ id: 1, fireAt: 'nope', title: 'a', body: '' }] }), 'reminder.fireAt');
  assert.equal(bad({ reminders: [{ id: 1, fireAt: '2026-11-07T00:00:00Z', title: '', body: '' }] }), 'reminder.title');
  assert.equal(
    bad({ reminders: [{ id: 1, fireAt: '2026-11-07T00:00:00Z', title: 'a', body: '' }, { id: 1, fireAt: '2026-11-07T00:00:00Z', title: 'b', body: '' }] }),
    'reminder.id',
  );
  assert.equal(parseSyncBody({ ...good, subscription: { endpoint: 'http://127.0.0.1:9/x', keys } }, { DEV_ALLOW_LOCAL_ENDPOINTS: '1' }, now).error, undefined);
});
