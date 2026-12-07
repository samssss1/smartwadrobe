import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/l10n.dart';
import '../core/theme.dart';

enum AvatarPhotoFilter { original, vivid, warm, mono }

/// Layar pangkas (crop) & filter foto profil berbentuk lingkaran — murni Flutter,
/// berjalan konsisten di Android, iPhone, maupun browser HP/laptop.
class AvatarCropScreen extends StatefulWidget {
  final Uint8List imageBytes;

  const AvatarCropScreen({super.key, required this.imageBytes});

  static Future<Uint8List?> open(BuildContext context, Uint8List bytes) {
    return Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => AvatarCropScreen(imageBytes: bytes),
      ),
    );
  }

  @override
  State<AvatarCropScreen> createState() => _AvatarCropScreenState();
}

class _AvatarCropScreenState extends State<AvatarCropScreen> {
  static const double _minScale = 1.0;
  static const double _maxScale = 5.0;
  static const int _outputSize = 640;

  ui.Image? _image;
  String? _decodeError;
  bool _saving = false;
  bool _interacting = false;

  double _scale = 1.0;
  Offset _offset = Offset.zero;
  int _quarterTurns = 0;
  AvatarPhotoFilter _filter = AvatarPhotoFilter.original;

  double _startScale = 1.0;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;

  double _viewport = 290;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  Future<void> _decode() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.imageBytes);
      final frame = await codec.getNextFrame();
      if (!mounted) return;
      setState(() => _image = frame.image);
    } catch (_) {
      if (!mounted) return;
      setState(() => _decodeError = 'decode');
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Size get _rotatedImageSize {
    final img = _image!;
    final w = img.width.toDouble();
    final h = img.height.toDouble();
    return _quarterTurns.isOdd ? Size(h, w) : Size(w, h);
  }

  double get _baseScale {
    final s = _rotatedImageSize;
    return _viewport / math.min(s.width, s.height);
  }

  Offset _clampOffset(Offset o, double scale) {
    final s = _rotatedImageSize;
    final ew = s.width * _baseScale * scale;
    final eh = s.height * _baseScale * scale;
    final maxDx = math.max(0.0, (ew - _viewport) / 2);
    final maxDy = math.max(0.0, (eh - _viewport) / 2);
    return Offset(o.dx.clamp(-maxDx, maxDx), o.dy.clamp(-maxDy, maxDy));
  }

  void _setZoom(double newScale, {Offset? focal}) {
    final clamped = newScale.clamp(_minScale, _maxScale);
    final f = focal ?? Offset.zero;
    final ratio = clamped / _scale;
    final nextOffset = f - (f - _offset) * ratio;
    setState(() {
      _scale = clamped;
      _offset = _clampOffset(nextOffset, clamped);
    });
  }

  void _reset() {
    HapticFeedback.selectionClick();
    setState(() {
      _scale = 1.0;
      _offset = Offset.zero;
      _quarterTurns = 0;
      _filter = AvatarPhotoFilter.original;
    });
  }

  void _rotate() {
    HapticFeedback.selectionClick();
    setState(() {
      _quarterTurns = (_quarterTurns + 1) % 4;
      _offset = _clampOffset(_offset, _scale);
    });
  }

  static ColorFilter? _colorFilterFor(AvatarPhotoFilter filter) {
    return switch (filter) {
      AvatarPhotoFilter.original => null,
      AvatarPhotoFilter.vivid => const ColorFilter.matrix(<double>[
          1.16, -0.06, -0.04, 0, 8,
          -0.04, 1.14, -0.04, 0, 8,
          -0.04, -0.06, 1.18, 0, 8,
          0, 0, 0, 1, 0,
        ]),
      AvatarPhotoFilter.warm => const ColorFilter.matrix(<double>[
          1.12, 0.04, 0.00, 0, 10,
          0.02, 1.04, 0.00, 0, 4,
          -0.04, -0.02, 0.92, 0, -6,
          0, 0, 0, 1, 0,
        ]),
      AvatarPhotoFilter.mono => const ColorFilter.matrix(<double>[
          0.33, 0.59, 0.11, 0, 4,
          0.33, 0.59, 0.11, 0, 4,
          0.33, 0.59, 0.11, 0, 4,
          0, 0, 0, 1, 0,
        ]),
    };
  }

  void _onScaleStart(ScaleStartDetails d) {
    _startScale = _scale;
    _startOffset = _offset;
    _startFocal = d.localFocalPoint - Offset(_viewport / 2, _viewport / 2);
    setState(() => _interacting = true);
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    final newScale = (_startScale * d.scale).clamp(_minScale, _maxScale);
    final focalNow = d.localFocalPoint - Offset(_viewport / 2, _viewport / 2);
    final ratio = newScale / _startScale;
    final next = focalNow - (_startFocal - _startOffset) * ratio;
    setState(() {
      _scale = newScale;
      _offset = _clampOffset(next, newScale);
    });
  }

  void _onScaleEnd(ScaleEndDetails d) {
    setState(() => _interacting = false);
  }

  void _onPointerSignal(PointerSignalEvent e) {
    if (e is PointerScrollEvent) {
      final factor = e.scrollDelta.dy > 0 ? 0.92 : 1.08;
      final focal = e.localPosition - Offset(_viewport / 2, _viewport / 2);
      _setZoom(_scale * factor, focal: focal);
    }
  }

  Future<void> _confirm() async {
    final img = _image;
    if (img == null || _saving) return;
    setState(() => _saving = true);
    try {
      final recorder = ui.PictureRecorder();
      final out = _outputSize.toDouble();
      final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, out, out));
      canvas.drawRect(
        Rect.fromLTWH(0, 0, out, out),
        Paint()..color = Colors.white,
      );
      _CropImagePainter.paintTransformed(
        canvas: canvas,
        image: img,
        size: Size(out, out),
        viewport: _viewport,
        baseScale: _baseScale,
        scale: _scale,
        offset: _offset,
        quarterTurns: _quarterTurns,
        colorFilter: _colorFilterFor(_filter),
      );
      final picture = recorder.endRecording();
      final rendered = await picture.toImage(_outputSize, _outputSize);
      final data = await rendered.toByteData(format: ui.ImageByteFormat.png);
      rendered.dispose();
      if (!mounted) return;
      if (data == null) throw StateError('encode');
      HapticFeedback.lightImpact();
      Navigator.of(context).pop(data.buffer.asUint8List());
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    const bg = Color(0xFF05080F);

    final filterItems = <(AvatarPhotoFilter, String)>[
      (AvatarPhotoFilter.original, s.t('Asli', 'Original')),
      (AvatarPhotoFilter.vivid, s.t('Cerah', 'Vivid')),
      (AvatarPhotoFilter.warm, s.t('Hangat', 'Warm')),
      (AvatarPhotoFilter.mono, s.t('Monokrom', 'Mono')),
    ];

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                  child: Row(
                    children: [
                      TextButton(
                        onPressed:
                            _saving ? null : () => Navigator.of(context).pop(),
                        child: Text(
                          s.t('Batal', 'Cancel'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          s.t('Pangkas Foto', 'Crop Photo'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: (_image == null || _saving) ? null : _confirm,
                        child: _saving
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: p.cyan,
                                ),
                              )
                            : Text(
                                s.t('Selesai', 'Done'),
                                style: TextStyle(
                                  color:
                                      _image == null ? Colors.white30 : p.cyan,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.t(
                    'Geser & cubit untuk menyesuaikan area lingkaran',
                    'Drag & pinch to adjust circular crop',
                  ),
                  style: const TextStyle(color: Colors.white54, fontSize: 12.5),
                ),

                // Area pangkas
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final side = math.min(c.maxWidth - 36, c.maxHeight - 24);
                      _viewport = side.clamp(190.0, 360.0);
                      return ClipRect(child: Center(child: _buildCropArea()));
                    },
                  ),
                ),

                // Pilihan Filter Tone + Kontrol Zoom & Putar
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final item in filterItems)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: GestureDetector(
                                  onTap: _image == null
                                      ? null
                                      : () {
                                          HapticFeedback.selectionClick();
                                          setState(() => _filter = item.$1);
                                        },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 13,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _filter == item.$1
                                          ? p.cyan
                                          : Colors.white
                                              .withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(100),
                                      border: Border.all(
                                        color: _filter == item.$1
                                            ? p.cyan
                                            : Colors.white
                                                .withValues(alpha: 0.16),
                                      ),
                                    ),
                                    child: Text(
                                      item.$2,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: _filter == item.$1
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: _filter == item.$1
                                            ? p.onCyan
                                            : Colors.white70,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.zoom_out_rounded,
                              color: Colors.white54, size: 20),
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 3,
                                activeTrackColor: p.cyan,
                                inactiveTrackColor: Colors.white24,
                                thumbColor: Colors.white,
                                overlayColor: p.cyan.withValues(alpha: 0.18),
                              ),
                              child: Slider(
                                value: _scale,
                                min: _minScale,
                                max: _maxScale,
                                onChanged:
                                    _image == null ? null : (v) => _setZoom(v),
                              ),
                            ),
                          ),
                          const Icon(Icons.zoom_in_rounded,
                              color: Colors.white54, size: 20),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _ToolButton(
                            icon: Icons.rotate_90_degrees_ccw_rounded,
                            label: s.t('Putar', 'Rotate'),
                            onTap: _image == null ? null : _rotate,
                          ),
                          const SizedBox(width: 28),
                          _ToolButton(
                            icon: Icons.center_focus_strong_rounded,
                            label: s.t('Reset', 'Reset'),
                            onTap: _image == null ? null : _reset,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCropArea() {
    final s = S.of(context);
    if (_decodeError != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          s.t('Gambar tidak dapat dibuka. Coba pilih foto lain.',
              'Image could not be opened. Try another photo.'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
      );
    }
    final img = _image;
    if (img == null) {
      return const CircularProgressIndicator(color: Colors.white70);
    }

    return Listener(
      onPointerSignal: _onPointerSignal,
      child: GestureDetector(
        onScaleStart: _onScaleStart,
        onScaleUpdate: _onScaleUpdate,
        onScaleEnd: _onScaleEnd,
        onDoubleTap: _reset,
        child: SizedBox(
          width: _viewport,
          height: _viewport,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _CropImagePainter(
                    image: img,
                    viewport: _viewport,
                    baseScale: _baseScale,
                    scale: _scale,
                    offset: _offset,
                    quarterTurns: _quarterTurns,
                    colorFilter: _colorFilterFor(_filter),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _CircleMaskPainter(showGrid: _interacting),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _ToolButton({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: Icon(icon, color: Colors.white, size: 19),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _CropImagePainter extends CustomPainter {
  final ui.Image image;
  final double viewport;
  final double baseScale;
  final double scale;
  final Offset offset;
  final int quarterTurns;
  final ColorFilter? colorFilter;

  _CropImagePainter({
    required this.image,
    required this.viewport,
    required this.baseScale,
    required this.scale,
    required this.offset,
    required this.quarterTurns,
    required this.colorFilter,
  });

  static void paintTransformed({
    required Canvas canvas,
    required ui.Image image,
    required Size size,
    required double viewport,
    required double baseScale,
    required double scale,
    required Offset offset,
    required int quarterTurns,
    ColorFilter? colorFilter,
  }) {
    final k = size.width / viewport;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.translate(offset.dx * k, offset.dy * k);
    canvas.scale(baseScale * scale * k);
    canvas.rotate(quarterTurns * math.pi / 2);
    canvas.drawImage(
      image,
      Offset(-image.width / 2, -image.height / 2),
      Paint()
        ..filterQuality = FilterQuality.high
        ..isAntiAlias = true
        ..colorFilter = colorFilter,
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    paintTransformed(
      canvas: canvas,
      image: image,
      size: size,
      viewport: viewport,
      baseScale: baseScale,
      scale: scale,
      offset: offset,
      quarterTurns: quarterTurns,
      colorFilter: colorFilter,
    );
  }

  @override
  bool shouldRepaint(covariant _CropImagePainter old) =>
      old.image != image ||
      old.scale != scale ||
      old.offset != offset ||
      old.quarterTurns != quarterTurns ||
      old.viewport != viewport ||
      old.baseScale != baseScale ||
      old.colorFilter != colorFilter;
}

class _CircleMaskPainter extends CustomPainter {
  final bool showGrid;
  _CircleMaskPainter({required this.showGrid});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final circle = Path()..addOval(rect);

    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(600))
      ..addPath(circle, Offset.zero);
    canvas.drawPath(
      mask,
      Paint()..color = const Color(0xFF05080F).withValues(alpha: 0.78),
    );

    if (showGrid) {
      canvas.save();
      canvas.clipPath(circle);
      final grid = Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 0.8;
      for (var i = 1; i < 3; i++) {
        final x = size.width * i / 3;
        final y = size.height * i / 3;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
      canvas.restore();
    }

    canvas.drawOval(
      rect.deflate(0.75),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(covariant _CircleMaskPainter old) =>
      old.showGrid != showGrid;
}
