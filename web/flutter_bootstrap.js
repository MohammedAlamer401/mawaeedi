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
