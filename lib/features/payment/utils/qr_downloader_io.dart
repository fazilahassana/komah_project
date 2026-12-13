import 'dart:io';
import 'dart:typed_data';

import 'qr_downloader.dart';

Future<QrDownloadResult> saveKomahQrPng({
  required Uint8List pngBytes,
  required String fileName,
}) async {
  final candidates = <String>[
    '/storage/emulated/0/Download',
    Directory.systemTemp.path,
  ];
  for (final dirPath in candidates) {
    try {
      final dir = Directory(dirPath);
      if (!dir.existsSync()) continue;
      final file = File('${dir.path}/$fileName');
      file.writeAsBytesSync(pngBytes, flush: true);
      return QrDownloadResult(success: true, locationLabel: file.path);
    } catch (_) {
      // Coba direktori berikutnya jika akses folder Download ditolak.
    }
  }
  return QrDownloadResult(success: false, locationLabel: fileName);
}
