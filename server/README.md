# خادم «مواعيدي» — نسخة الويب والإشعارات

خادم واحد على **Cloudflare Workers** (مجاني، لا يتوقف عند قلة الاستخدام) يقوم بثلاثة أشياء:

1. يستضيف نسخة الويب من التطبيق (`../build/web`).
2. يستقبل من كل جهاز قائمة تذكيراته القادمة (`PUT /api/reminders`).
3. كل دقيقة يرسل التذكيرات التي حان وقتها كإشعار (Web Push) ثم يحذفها.

المواعيد نفسها تبقى على جهاز المستخدم (SQLite داخل المتصفح). الخادم لا يحفظ إلا عنوان
الموعد ووقت تذكيره ونص الإشعار، ويحذفها بعد الإرسال.

## النشر أول مرة

تحتاج حساباً مجانياً في <https://dash.cloudflare.com/sign-up>.

```bash
cd server
npm install
npx wrangler login
```

**1. قاعدة البيانات**

```bash
npx wrangler d1 create mawaeedi
```

انسخ قيمة `database_id` التي يطبعها وضعها في `wrangler.jsonc` بدل الأصفار، ثم:

```bash
npm run db:init
```

**2. مفاتيح الإشعارات (VAPID)** — مرة واحدة فقط، ولا تغيّرها بعد ذلك وإلا توقفت اشتراكات الأجهزة:

```bash
npm run vapid
```

ضع `VAPID_PUBLIC_KEY` في `wrangler.jsonc` داخل `vars`، واحتفظ بالمفتاح الخاص للخطوة 4.

**3. بناء نسخة الويب ونشرها** (من مجلد `mawaeedi`):

```bash
flutter build web --release --no-web-resources-cdn
```

```bash
cd server && npm run deploy
```

يطبع الرابط، مثل `https://mawaeedi.<اسمك>.workers.dev`.

**4. المفتاح الخاص كسرّ** (يلصقه عند الطلب):

```bash
npx wrangler secret put VAPID_PRIVATE_KEY
```

## التحديث بعد أي تعديل في التطبيق

```bash
flutter build web --release --no-web-resources-cdn
```

```bash
cd server && npm run deploy
```

## التثبيت على iPhone (iOS 16.4 أو أحدث)

1. افتح الرابط في **Safari**.
2. زر المشاركة ← **إضافة إلى الشاشة الرئيسية**.
3. افتح «مواعيدي» من أيقونتها (وليس من Safari).
4. أضف موعداً بتذكير ← اسمح بالإشعارات.

التذكيرات لا تعمل في iPhone إلا من التطبيق المثبّت على الشاشة الرئيسية، وهذا قيد من Apple.

## التطوير والاختبار محلياً

```bash
npm test
```

اختبار شامل على خادم محلي (يحتاج ملف `.dev.vars` فيه `VAPID_PUBLIC_KEY` و`VAPID_PRIVATE_KEY`
و`DEV_ALLOW_LOCAL_ENDPOINTS=1`):

```bash
npm run db:init:local
```

```bash
npm run dev
```

```bash
node test/e2e.local.mjs
```

## ملاحظات

- دقة التذكير: الخادم يفحص كل دقيقة ويرسل ما يحين خلال 30 ثانية، فقد يصل التذكير قبل وقته أو بعده بنصف دقيقة.
- كل جهاز مستقل: المواعيد لا تنتقل بين الأجهزة.
- الخطة المجانية في Cloudflare تكفي لاستخدام شخصي أو عائلي بسهولة.
- إن حذفت التطبيق أو أوقفت الإشعارات، يحذف الخادم اشتراك الجهاز تلقائياً عند أول تذكير يفشل.
