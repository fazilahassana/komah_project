// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';

import 'qr_downloader.dart';

Future<QrDownloadResult> saveKomahQrPng({
  required Uint8List pngBytes,
  required String fileName,
}) async {
  final encoded = base64Encode(pngBytes);
  final anchor =
      html.AnchorElement(href: 'data:image/png;base64,$encoded')
        ..setAttribute('download', fileName)
        ..style.display = 'none';
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  return QrDownloadResult(success: true, locationLabel: 'Download/$fileName');
}
