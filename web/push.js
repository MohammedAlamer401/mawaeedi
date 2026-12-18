// جسر بسيط بين Flutter وإشعارات الويب (Web Push).
// يُستدعى من lib/core/notifications/web/push_bridge_web.dart.
(function () {
  'use strict';

  var registration = null;

  if ('serviceWorker' in navigator) {
    registration = navigator.serviceWorker
      .register('sw.js', { scope: './' })
      .then(function () { return navigator.serviceWorker.ready; })
      .catch(function (e) {
        console.warn('mawaeedi: service worker registration failed', e);
        return null;
      });
  }

  // تحديث تلقائي: عند تفعيل نسخة جديدة من عامل الخدمة تُعاد تحميل الصفحة مرة واحدة فتظهر النسخة الجديدة
  // (بدل بقاء النسخة القديمة المحفوظة في iPhone)، ونفحص التحديثات كلما عاد المستخدم إلى التطبيق.
  if ('serviceWorker' in navigator) {
    var hadController = !!navigator.serviceWorker.controller;
    var reloaded = false;
    navigator.serviceWorker.addEventListener('controllerchange', function () {
      if (!hadController || reloaded) return;
      reloaded = true;
      window.location.reload();
    });
    document.addEventListener('visibilitychange', function () {
      if (document.visibilityState !== 'visible') return;
      navigator.serviceWorker.getRegistration().then(function (r) { if (r) r.update(); }).catch(function () {});
    });
  }

  function base64UrlToBytes(value) {
    var padded = (value + '===='.slice(value.length % 4 || 4)).replace(/-/g, '+').replace(/_/g, '/');
    var raw = atob(padded);
    var out = new Uint8Array(raw.length);
    for (var i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
    return out;
  }

  function sameKey(subscription, keyBytes) {
    var current = subscription.options && subscription.options.applicationServerKey;
    if (!current) return true;
    var a = new Uint8Array(current);
    if (a.length !== keyBytes.length) return false;
    for (var i = 0; i < a.length; i++) if (a[i] !== keyBytes[i]) return false;
    return true;
  }

  function isIos() {
    return /iPad|iPhone|iPod/.test(navigator.userAgent) ||
      (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  }

  function isStandalone() {
    return window.navigator.standalone === true ||
      (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches);
  }

  window.mawaeediPush = {
    /** هل يدعم المتصفح الإشعارات الآن؟ (في iOS لا تتوفر إلا بعد التثبيت على الشاشة الرئيسية). */
    isSupported: function () {
      return 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window;
    },

    isIos: isIos,
    isStandalone: isStandalone,

    /** 'granted' | 'denied' | 'default' | 'unsupported' */
    permission: function () {
      return 'Notification' in window ? Notification.permission : 'unsupported';
    },

    /** يجب أن يُستدعى مباشرة بعد ضغطة المستخدم (شرط Safari). */
    requestPermission: function () {
      if (!('Notification' in window)) return Promise.resolve('unsupported');
      return Notification.requestPermission();
    },

    /** يعيد الاشتراك الحالي (JSON) أو ينشئ واحداً جديداً بمفتاح الخادم. */
    subscribe: function (vapidPublicKey) {
      if (!registration) return Promise.resolve(null);
      var key = base64UrlToBytes(vapidPublicKey);
      return registration.then(function (reg) {
        if (!reg || !reg.pushManager) return null;
        return reg.pushManager.getSubscription().then(function (existing) {
          if (existing && sameKey(existing, key)) return existing;
          var drop = existing ? existing.unsubscribe() : Promise.resolve();
          return drop.then(function () {
            return reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: key });
          });
        });
      }).then(function (sub) {
        return sub ? JSON.stringify(sub.toJSON()) : null;
      });
    },

    /** الاشتراك الحالي (JSON) دون إنشاء جديد. */
    currentSubscription: function () {
      if (!registration) return Promise.resolve(null);
      return registration.then(function (reg) {
        if (!reg || !reg.pushManager) return null;
        return reg.pushManager.getSubscription();
      }).then(function (sub) {
        return sub ? JSON.stringify(sub.toJSON()) : null;
      });
    },
  };
})();
