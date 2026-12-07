import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartcabinet_app/core/theme.dart';
import 'package:smartcabinet_app/screens/avatar_crop_screen.dart';

Future<Uint8List> _makePng(int w, int h) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    Paint()..color = const Color(0xFF22D3EE),
  );
  final img = await recorder.endRecording().toImage(w, h);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  testWidgets('AvatarCropScreen returns square 640x640 PNG after Done',
      (tester) async {
    final src = (await tester.runAsync(() => _makePng(1200, 800)))!;
    Uint8List? result;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await AvatarCropScreen.open(ctx, src);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Tunggu decode gambar selesai (spinner berputar terus, jadi tanpa pumpAndSettle)
    for (var i = 0; i < 40 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }

    expect(find.text('Pangkas Foto'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);

    await tester.tap(find.text('Cerah'));
    await tester.pump();

    await tester.tap(find.text('Putar'));
    await tester.pump();

    await tester.tap(find.text('Selesai'));
    for (var i = 0; i < 40 && result == null; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 600));

    expect(result, isNotNull);
    final decoded = (await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(result!);
      return (await codec.getNextFrame()).image;
    }))!;
    expect(decoded.width, 640);
    expect(decoded.height, 640);
  });
}
