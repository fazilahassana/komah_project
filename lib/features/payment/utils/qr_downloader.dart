import 'dart:typed_data';

import 'qr_downloader_io.dart'
    if (dart.library.html) 'qr_downloader_web.dart' as impl;

class QrDownloadResult {
  const QrDownloadResult({required this.success, required this.locationLabel});

  final bool success;
  final String locationLabel;
}

/// Mengunduh atau menyimpan gambar QRIS KOMah sebagai file PNG.
Future<QrDownloadResult> saveKomahQrPng({
  required Uint8List pngBytes,
  required String fileName,
}) => impl.saveKomahQrPng(pngBytes: pngBytes, fileName: fileName);
