import { createECDH, randomBytes } from 'node:crypto';
import ece from 'http_ece';

/** اشتراك متصفح وهمي: مفتاح ECDH وسرّ auth كما يولدهما المتصفح. */
export function fakeBrowser() {
  const ecdh = createECDH('prime256v1');
  ecdh.generateKeys();
  const auth = randomBytes(16);
  return {
    ecdh,
    auth,
    keys: { p256dh: ecdh.getPublicKey().toString('base64url'), auth: auth.toString('base64url') },
  };
}

export function decrypt(body, browser) {
  return ece.decrypt(Buffer.from(body), { version: 'aes128gcm', privateKey: browser.ecdh, authSecret: browser.auth });
}
