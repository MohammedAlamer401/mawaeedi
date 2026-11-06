-- قاعدة D1 لخادم الإشعارات. آمن للتشغيل أكثر من مرة.
CREATE TABLE IF NOT EXISTS subscriptions (
  endpoint   TEXT PRIMARY KEY,
  p256dh     TEXT NOT NULL,
  auth       TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);

-- التذكيرات القادمة فقط؛ يُحذف كل تذكير بعد إرساله.
CREATE TABLE IF NOT EXISTS reminders (
  endpoint       TEXT NOT NULL,
  appointment_id INTEGER NOT NULL,
  fire_at        INTEGER NOT NULL, -- epoch ms (UTC)
  title          TEXT NOT NULL,
  body           TEXT NOT NULL,
  PRIMARY KEY (endpoint, appointment_id)
);
CREATE INDEX IF NOT EXISTS idx_reminders_fire_at ON reminders (fire_at);

CREATE TABLE IF NOT EXISTS meta (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

-- مواعيد تُضاف مرة واحدة لأول جهاز يفتح التطبيق بعدها، ثم تُحذف.
CREATE TABLE IF NOT EXISTS pending_import (
  id      INTEGER PRIMARY KEY AUTOINCREMENT,
  payload TEXT NOT NULL -- JSON: {title, notes, startAt (وقت محلي), reminderMinutes, completed}
);
