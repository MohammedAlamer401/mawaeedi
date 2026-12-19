{{flutter_js}}
{{flutter_build_config}}

// رقم النسخة في رابط الكود حتى لا يبقى المتصفح (خاصة في iPhone) على نسخة قديمة بعد النشر.
const buildVersion = {{flutter_service_worker_version}};
for (const build of _flutter.buildConfig.builds) {
  if (build.mainJsPath) build.mainJsPath += '?v=' + buildVersion;
  if (build.mainWasmPath) build.mainWasmPath += '?v=' + buildVersion;
}

// عامل الخدمة الخاص بنا (sw.js) يتولى العمل دون إنترنت والإشعارات،
// فلا نسجّل عامل Flutter الافتراضي حتى لا يتعارضا.
_flutter.loader.load();

// ── تحديث سريع (من D:\icon_kit\fast_update.js): يفحص التطبيق كل دقيقة وعند كل رجوع إليه إن كانت هناك نسخة أحدث،
// فيجلب الملفات الجديدة متجاوزاً ذاكرة المتصفح (GitHub Pages يحفظها 10 دقائق) ثم يعيد التحميل بنفسه.
// البيانات (IndexedDB/localStorage) لا تتأثر بإعادة التحميل.
(function () {
  var current = String(buildVersion).replace(/"/g, '');
  var busy = false;
  function remoteVersion() {
    return fetch('flutter_bootstrap.js', { cache: 'reload' })
      .then(function (r) { return r.text(); })
      .then(function (t) { var m = /buildVersion\s*=\s*"?([\w.-]+)/.exec(t); return m && m[1]; });
  }
  function apply(v) {
    var key = 'upd_' + v;
    var tries = +(sessionStorage.getItem(key) || 0);
    if (tries >= 2) return; // لا حلقة إعادة تحميل إن بقيت النسخة القديمة في الذاكرة
    sessionStorage.setItem(key, tries + 1);
    var jobs = [fetch(location.pathname, { cache: 'reload' }).catch(function () {})];
    if (window.caches) {
      jobs.push(caches.keys().then(function (ks) {
        return Promise.all(ks.map(function (k) { return caches.delete(k); }));
      }).catch(function () {}));
    }
    Promise.all(jobs).then(function () { location.reload(); });
  }
  function check() {
    if (busy || document.visibilityState === 'hidden') return;
    busy = true;
    remoteVersion().then(function (v) {
      busy = false;
      if (v && v !== current) apply(v);
    }).catch(function () { busy = false; });
  }
  document.addEventListener('visibilitychange', check);
  window.addEventListener('pageshow', check);
  window.addEventListener('focus', check);
  window.addEventListener('online', check);
  setInterval(check, 60000);
  setTimeout(check, 4000);
})();
