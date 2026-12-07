import 'dart:convert';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/history_data.dart';

class CsvExportResult {
  final String fileName;
  final String savedLocation;
  final int rowCount;
  final bool copiedToClipboard;

  const CsvExportResult({
    required this.fileName,
    required this.savedLocation,
    required this.rowCount,
    this.copiedToClipboard = false,
  });
}

class CsvDownloadService {
  static const MethodChannel _downloadsChannel =
      MethodChannel('com.smartcabinet.app/downloads');

  /// Menyusun string CSV lengkap dari [HistoryData].
  static String buildSensorCsv(HistoryData data, String sensorKey) {
    String pad2(int n) => n.toString().padLeft(2, '0');
    final buffer = StringBuffer('time,$sensorKey,unit,threshold\n');
    for (final pt in data.points) {
      final t = pt.t;
      final stamp =
          '${t.year}-${pad2(t.month)}-${pad2(t.day)} ${pad2(t.hour)}:${pad2(t.minute)}:${pad2(t.second)}';
      buffer.writeln('$stamp,${pt.v},${data.unit},${data.threshold}');
    }
    return buffer.toString();
  }

  /// Menambahkan UTF-8 BOM (0xEF, 0xBB, 0xBF) agar Excel di HP/PC membaca simbol seperti °C dengan benar.
  static Uint8List encodeUtf8WithBom(String csvContent) {
    final encoded = utf8.encode(csvContent);
    final bytes = Uint8List(encoded.length + 3);
    bytes[0] = 0xEF;
    bytes[1] = 0xBB;
    bytes[2] = 0xBF;
    bytes.setRange(3, bytes.length, encoded);
    return bytes;
  }

  static String buildFileBaseName(String sensorKey, int days, [DateTime? now]) {
    String pad2(int n) => n.toString().padLeft(2, '0');
    final ts = now ?? DateTime.now();
    final datePart =
        '${ts.year}${pad2(ts.month)}${pad2(ts.day)}_${pad2(ts.hour)}${pad2(ts.minute)}';
    return 'smart_wardrobe_${sensorKey}_${days}d_$datePart';
  }

  /// Menyimpan CSV langsung ke folder Download:
  /// - Android (APK): langsung masuk ke folder publik `Download/` lewat MediaStore tanpa dialog pilih folder.
  /// - Web (Browser HP/PC): langsung mengunduh file `.csv` ke folder `Download` browser.
  /// - iOS (iPhone): memunculkan lembar native "Save to Files" (karena sandbox iOS tidak mengizinkan tulis diam-diam ke luar aplikasi).
  static Future<CsvExportResult> saveSensorHistoryCsv({
    required HistoryData data,
    required String sensorKey,
  }) async {
    final csvText = buildSensorCsv(data, sensorKey);
    final bytes = encodeUtf8WithBom(csvText);
    final baseName = buildFileBaseName(sensorKey, data.days);
    final fullFileName = '$baseName.csv';

    try {
      // 1. Web Browser (HP maupun Desktop) -> unduhan otomatis browser
      if (kIsWeb) {
        await FileSaver.instance.saveFile(
          name: baseName,
          bytes: bytes,
          fileExtension: 'csv',
          mimeType: MimeType.csv,
        );
        return CsvExportResult(
          fileName: fullFileName,
          savedLocation: 'Download/$fullFileName',
          rowCount: data.points.length,
        );
      }

      // 2. Android Native (APK) -> langsung simpan ke folder publik Download via MediaStore
      if (defaultTargetPlatform == TargetPlatform.android) {
        final savedPath = await _downloadsChannel.invokeMethod<String>(
          'saveToDownloads',
          <String, dynamic>{
            'fileName': fullFileName,
            'mimeType': 'text/csv',
            'bytes': bytes,
          },
        );
        if (savedPath != null && savedPath.isNotEmpty) {
          return CsvExportResult(
            fileName: fullFileName,
            savedLocation: savedPath,
            rowCount: data.points.length,
          );
        }
      }

      // 3. iOS (iPhone) -> lembar native Save to Files (1-tap simpan ke Downloads iPhone)
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosSaved = await FileSaver.instance.saveAs(
          name: baseName,
          bytes: bytes,
          fileExtension: 'csv',
          mimeType: MimeType.csv,
        );
        return CsvExportResult(
          fileName: fullFileName,
          savedLocation: (iosSaved != null && iosSaved.isNotEmpty)
              ? iosSaved
              : fullFileName,
          rowCount: data.points.length,
        );
      }

      // 4. Desktop / Fallback platform lainnya
      final path = await FileSaver.instance.saveFile(
        name: baseName,
        bytes: bytes,
        fileExtension: 'csv',
        mimeType: MimeType.csv,
      );
      return CsvExportResult(
        fileName: fullFileName,
        savedLocation: path.isNotEmpty ? path : 'Download/$fullFileName',
        rowCount: data.points.length,
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: csvText));
      return CsvExportResult(
        fileName: fullFileName,
        savedLocation: 'Clipboard',
        rowCount: data.points.length,
        copiedToClipboard: true,
      );
    }
  }
}
