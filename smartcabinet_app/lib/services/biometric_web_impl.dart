import 'dart:js_interop';
import 'dart:js_interop_unsafe';

// ignore: depend_on_referenced_packages
import 'package:web/web.dart' as web;

/// Memeriksa ketersediaan sensor biometrik perangkat lewat WebAuthn
/// apabila berjalan di Secure Context (`localhost` atau `https://`).
Future<bool?> checkWebPlatformBiometrics() async {
  try {
    if (!web.window.isSecureContext) return null;
    final winObj = web.window as JSObject;
    final pkc = winObj.getProperty<JSAny?>('PublicKeyCredential'.toJS);
    if (pkc == null || pkc.isUndefinedOrNull) return false;
    final pkcObj = pkc as JSObject;
    final fn = pkcObj.getProperty<JSFunction?>(
      'isUserVerifyingPlatformAuthenticatorAvailable'.toJS,
    );
    if (fn == null) return null;
    final promise = fn.callAsFunction(pkcObj) as JSPromise<JSBoolean>;
    final available = (await promise.toDart).toDart;
    return available;
  } catch (_) {
    return null;
  }
}
