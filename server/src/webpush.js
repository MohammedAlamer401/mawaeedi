// إرسال Web Push بدون مكتبات خارجية: توقيع VAPID (RFC 8292) وتشفير
// المحتوى aes128gcm (RFC 8291 / RFC 8188) عبر WebCrypto المتاحة في Workers وNode.

const encoder = new TextEncoder();

export function b64urlEncode(bytes) {
  const arr = bytes instanceof Uint8Array ? bytes : new Uint8Array(bytes);
  let bin = '';
  for (let i = 0; i < arr.length; i++) bin += String.fromCharCode(arr[i]);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

export function b64urlDecode(value) {
  const padded = value.replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((value.length + 3) % 4);
  const bin = atob(padded);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

function concat(...parts) {
  const total = parts.reduce((n, p) => n + p.length, 0);
  const out = new Uint8Array(total);
  let offset = 0;
  for (const p of parts) {
    out.set(p, offset);
    offset += p.length;
  }
  return out;
}

async function hmac(key, data) {
  const k = await crypto.subtle.importKey('raw', key, { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  return new Uint8Array(await crypto.subtle.sign('HMAC', k, data));
}

/** HKDF بخطوة توسيع واحدة (يكفي لطول ≤ 32 بايت). */
async function hkdf(salt, ikm, info, length) {
  const prk = await hmac(salt, ikm);
  const okm = await hmac(prk, concat(info, new Uint8Array([1])));
  return okm.slice(0, length);
}

/**
 * يشفّر [payload] لاشتراك المتصفح بصيغة aes128gcm.
 * @param {Uint8Array} payload
 * @param {{p256dh: string, auth: string}} keys
 */
export async function encryptPayload(payload, keys) {
  const uaPublic = b64urlDecode(keys.p256dh);
  const authSecret = b64urlDecode(keys.auth);
  if (uaPublic.length !== 65 || authSecret.length < 16) throw new Error('invalid subscription keys');

  const local = await crypto.subtle.generateKey({ name: 'ECDH', namedCurve: 'P-256' }, true, ['deriveBits']);
  const asPublic = new Uint8Array(await crypto.subtle.exportKey('raw', local.publicKey));
  const uaKey = await crypto.subtle.importKey('raw', uaPublic, { name: 'ECDH', namedCurve: 'P-256' }, false, []);
  const ecdhSecret = new Uint8Array(
    await crypto.subtle.deriveBits({ name: 'ECDH', public: uaKey }, local.privateKey, 256),
  );

  const keyInfo = concat(encoder.encode('WebPush: info\0'), uaPublic, asPublic);
  const ikm = await hkdf(authSecret, ecdhSecret, keyInfo, 32);

  const salt = crypto.getRandomValues(new Uint8Array(16));
  const cek = await hkdf(salt, ikm, encoder.encode('Content-Encoding: aes128gcm\0'), 16);
  const nonce = await hkdf(salt, ikm, encoder.encode('Content-Encoding: nonce\0'), 12);

  // سجل واحد أخير: المحتوى ثم محدّد النهاية 0x02.
  const plaintext = concat(payload, new Uint8Array([2]));
  const aesKey = await crypto.subtle.importKey('raw', cek, { name: 'AES-GCM' }, false, ['encrypt']);
  const ciphertext = new Uint8Array(await crypto.subtle.encrypt({ name: 'AES-GCM', iv: nonce }, aesKey, plaintext));

  const recordSize = 4096;
  const header = new Uint8Array(16 + 4 + 1 + asPublic.length);
  header.set(salt, 0);
  new DataView(header.buffer).setUint32(16, recordSize);
  header[20] = asPublic.length;
  header.set(asPublic, 21);
  return concat(header, ciphertext);
}

/**
 * مفتاح VAPID الخاص بصيغة JWK من المفتاحين المحفوظين (base64url).
 * @param {string} publicKey  النقطة العامة غير المضغوطة (65 بايت)
 * @param {string} privateKey القيمة d (32 بايت)
 */
export async function importVapidKey(publicKey, privateKey) {
  const pub = b64urlDecode(publicKey);
  if (pub.length !== 65 || pub[0] !== 4) throw new Error('invalid VAPID public key');
  const jwk = {
    kty: 'EC',
    crv: 'P-256',
    x: b64urlEncode(pub.slice(1, 33)),
    y: b64urlEncode(pub.slice(33, 65)),
    d: privateKey,
    ext: true,
  };
  return crypto.subtle.importKey('jwk', jwk, { name: 'ECDSA', namedCurve: 'P-256' }, false, ['sign']);
}

/** رمز VAPID لخدمة الإشعارات صاحبة [audience] (أصل عنوان الاشتراك). */
export async function vapidToken(signingKey, audience, subject, nowSeconds = Math.floor(Date.now() / 1000)) {
  const header = b64urlEncode(encoder.encode(JSON.stringify({ typ: 'JWT', alg: 'ES256' })));
  const claims = b64urlEncode(
    encoder.encode(JSON.stringify({ aud: audience, exp: nowSeconds + 12 * 3600, sub: subject })),
  );
  const unsigned = `${header}.${claims}`;
  const signature = await crypto.subtle.sign(
    { name: 'ECDSA', hash: 'SHA-256' },
    signingKey,
    encoder.encode(unsigned),
  );
  return `${unsigned}.${b64urlEncode(signature)}`;
}

/**
 * يرسل إشعاراً واحداً. يعيد استجابة خدمة الإشعارات كما هي.
 * @param {{endpoint: string, p256dh: string, auth: string}} subscription
 * @param {object} message
 * @param {{signingKey: CryptoKey, publicKey: string, subject: string, ttl?: number}} vapid
 */
export async function sendPush(subscription, message, vapid, fetchImpl = fetch) {
  const body = await encryptPayload(encoder.encode(JSON.stringify(message)), subscription);
  const audience = new URL(subscription.endpoint).origin;
  const jwt = await vapidToken(vapid.signingKey, audience, vapid.subject);
  return fetchImpl(subscription.endpoint, {
    method: 'POST',
    headers: {
      Authorization: `vapid t=${jwt}, k=${vapid.publicKey}`,
      'Content-Encoding': 'aes128gcm',
      'Content-Type': 'application/octet-stream',
      TTL: String(vapid.ttl ?? 3600),
      Urgency: 'high',
    },
    body,
  });
}
