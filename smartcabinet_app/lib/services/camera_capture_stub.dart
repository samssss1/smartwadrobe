import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'camera_capture_helper.dart';

Future<Uint8List?> captureLiveCameraPhoto(BuildContext context) {
  return CameraCaptureHelper.pickFromNativeCameraFallback();
}
