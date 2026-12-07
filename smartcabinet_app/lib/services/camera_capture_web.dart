import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:web/web.dart' as web;

import '../core/l10n.dart';
import '../core/theme.dart';
import 'camera_capture_helper.dart';

int _cameraViewSeq = 0;

Future<Uint8List?> captureLiveCameraPhoto(BuildContext context) async {
  // getUserMedia hanya diizinkan browser pada Secure Context (https:// atau http://localhost).
  // Jika diakses lewat HTTP IP LAN dari HP, otomatis gunakan fallback `<input capture="user">`
  // yang langsung membuka aplikasi kamera bawaan HP!
  final canUseMediaDevices = web.window.isSecureContext;
  if (!canUseMediaDevices) {
    return CameraCaptureHelper.pickFromNativeCameraFallback();
  }

  final outcome = await Navigator.of(context).push<_WebCamOutcome>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const _WebLiveCameraScreen(),
    ),
  );

  if (outcome == null || outcome.cancelled) {
    return null;
  }
  if (outcome.fallbackToPicker) {
    return CameraCaptureHelper.pickFromNativeCameraFallback();
  }
  return outcome.bytes;
}

class _WebCamOutcome {
  final Uint8List? bytes;
  final bool cancelled;
  final bool fallbackToPicker;

  const _WebCamOutcome.captured(this.bytes)
      : cancelled = false,
        fallbackToPicker = false;
  const _WebCamOutcome.cancelled()
      : bytes = null,
        cancelled = true,
        fallbackToPicker = false;
  const _WebCamOutcome.fallback()
      : bytes = null,
        cancelled = false,
        fallbackToPicker = true;
}

class _WebLiveCameraScreen extends StatefulWidget {
  const _WebLiveCameraScreen();

  @override
  State<_WebLiveCameraScreen> createState() => _WebLiveCameraScreenState();
}

class _WebLiveCameraScreenState extends State<_WebLiveCameraScreen> {
  late final String _viewType;
  late final web.HTMLVideoElement _video;
  web.MediaStream? _stream;
  bool _frontCamera = true;
  bool _starting = true;
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    _viewType = 'smart-wardrobe-cam-${++_cameraViewSeq}';
    _video = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = true
      ..playsInline = true;
    _video.style
      ..width = '100%'
      ..height = '100%'
      ..objectFit = 'cover'
      ..transform = 'scaleX(-1)';

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _video,
    );

    _startStream();
  }

  Future<void> _startStream() async {
    _stopStream();
    setState(() => _starting = true);
    try {
      final constraints = <String, Object>{
        'audio': false,
        'video': <String, Object>{
          'facingMode': _frontCamera ? 'user' : 'environment',
          'width': <String, Object>{'ideal': 1080},
          'height': <String, Object>{'ideal': 1080},
        },
      }.jsify()! as web.MediaStreamConstraints;

      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(constraints)
          .toDart;
      if (!mounted) {
        _disposeStream(stream);
        return;
      }
      _stream = stream;
      _video.srcObject = stream;
      _video.style.transform = _frontCamera ? 'scaleX(-1)' : 'none';
      await _video.play().toDart;
      if (mounted) {
        setState(() => _starting = false);
      }
    } catch (_) {
      // Kamera tidak tersedia atau izin ditolak -> jatuh ke pemilih kamera standar
      if (mounted) {
        Navigator.of(context).pop(const _WebCamOutcome.fallback());
      }
    }
  }

  void _stopStream() {
    final s = _stream;
    _stream = null;
    if (s != null) {
      _disposeStream(s);
    }
  }

  void _disposeStream(web.MediaStream stream) {
    final tracks = stream.getTracks().toDart;
    for (final t in tracks) {
      t.stop();
    }
  }

  Future<void> _flipCamera() async {
    if (_starting || _capturing) return;
    _frontCamera = !_frontCamera;
    await _startStream();
  }

  Future<void> _takePicture() async {
    if (_starting || _capturing) return;
    setState(() => _capturing = true);
    try {
      final vw = _video.videoWidth > 0 ? _video.videoWidth : 720;
      final vh = _video.videoHeight > 0 ? _video.videoHeight : 720;
      final canvas = web.HTMLCanvasElement()
        ..width = vw
        ..height = vh;
      final ctx = canvas.context2D;
      if (_frontCamera) {
        ctx.translate(vw.toDouble(), 0);
        ctx.scale(-1, 1);
      }
      ctx.drawImage(_video, 0, 0, vw.toDouble(), vh.toDouble());
      final dataUrl = canvas.toDataURL('image/png');
      final commaIdx = dataUrl.indexOf(',');
      if (commaIdx < 0) {
        throw StateError('Invalid data URL');
      }
      final bytes = base64Decode(dataUrl.substring(commaIdx + 1));
      _stopStream();
      if (!mounted) return;
      Navigator.of(context).pop(_WebCamOutcome.captured(bytes));
    } catch (_) {
      if (mounted) {
        setState(() => _capturing = false);
      }
    }
  }

  @override
  void dispose() {
    _stopStream();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;

    return Scaffold(
      backgroundColor: const Color(0xFF05080F),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                  child: Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          _stopStream();
                          Navigator.of(context)
                              .pop(const _WebCamOutcome.cancelled());
                        },
                        child: Text(
                          s.t('Batal', 'Cancel'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          s.t('Kamera', 'Camera'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _flipCamera,
                        tooltip: s.t('Putar kamera', 'Flip camera'),
                        icon: const Icon(
                          Icons.cameraswitch_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          HtmlElementView(viewType: _viewType),
                          if (_starting)
                            ColoredBox(
                              color: const Color(0xFF05080F),
                              child: Center(
                                child: CircularProgressIndicator(color: p.cyan),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 22),
                  child: GestureDetector(
                    onTap: _takePicture,
                    child: Container(
                      width: 72,
                      height: 72,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3.2),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _starting ? Colors.white38 : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
