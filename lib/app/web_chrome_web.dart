import 'dart:js_interop';

@JS('setAppChrome')
external void _setAppChrome(String hex);

/// يضبط لون شريط الحالة (theme-color) وخلفية الصفحة في المتصفح/iPhone ليطابقا وضع التطبيق الفعلي.
void setAppChrome(String hex) {
  try {
    _setAppChrome(hex);
  } catch (_) {}
}
