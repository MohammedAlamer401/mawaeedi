// يولّد زوج مفاتيح VAPID (P-256) لخادم الإشعارات.
import { webcrypto as crypto } from 'node:crypto';

const pair = await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify']);
const raw = Buffer.from(await crypto.subtle.exportKey('raw', pair.publicKey));
const jwk = await crypto.subtle.exportKey('jwk', pair.privateKey);

console.log('VAPID_PUBLIC_KEY  =', raw.toString('base64url'));
console.log('VAPID_PRIVATE_KEY =', jwk.d);
console.log('\nضع المفتاح العام في wrangler.jsonc، واحفظ الخاص كسرّ:');
console.log('  npx wrangler secret put VAPID_PRIVATE_KEY');
