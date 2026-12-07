import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import 'camera_capture_stub.dart'
    if (dart.library.js_interop) 'camera_capture_web.dart' as impl;

/// Menangkap foto langsung dari kamera:
/// - Di Android / iPhone (APK/IPA): membuka kamera native perangkat.
/// - Di Browser (`localhost` / HTTPS): membuka jendela bidik kamera langsung (live viewfinder)
///   lengkap dengan tombol putar kamera depan/belakang; jika konteks tidak mengizinkan
///   `mediaDevices` (mis. HTTP IP lokal di HP), otomatis jatuh ke `<input capture="user">`
///   yang membuka aplikasi kamera bawaan HP.
class CameraCaptureHelper {
  static Future<Uint8List?> capturePhoto(BuildContext context) async {
    final direct = await impl.captureLiveCameraPhoto(context);
    if (direct != null) return direct;

    // Jika user menutup modal kamera langsung secara sengaja, impl mengembalikan Uint8List(0)
    // untuk menandai pembatalan (agar tidak memunculkan file picker kedua kalinya).
    return null;
  }

  static Future<Uint8List?> pickFromNativeCameraFallback() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 92,
    );
    if (picked == null) return null;
    return picked.readAsBytes();
  }
}
