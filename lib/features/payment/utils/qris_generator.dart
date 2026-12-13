import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';

/// Generator matriks QR Code ISO/IEC 18004 Version 3-M (29x29, mode Byte, Mask 0).
class KomahQrMatrix {
  static const int size = 29;
  static const int _dataCodewords = 44;
  static const int _eccCodewords = 26;
  static const int _maxPayloadBytes = 42;

  /// Mengubah string payload KOMah QRIS menjadi matriks boolean 29x29.
  static List<List<bool>> encode(String payload) {
    final rawBytes = utf8.encode(payload);
    final truncated =
        rawBytes.length > _maxPayloadBytes
            ? rawBytes.sublist(0, _maxPayloadBytes)
            : rawBytes;

    final data = _buildDataCodewords(truncated);
    final ecc = _computeReedSolomonEcc(data);
    final allCodewords = Uint8List(_dataCodewords + _eccCodewords)
      ..setRange(0, _dataCodewords, data)
      ..setRange(_dataCodewords, _dataCodewords + _eccCodewords, ecc);

    final grid = List.generate(size, (_) => List<bool?>.filled(size, null));
    final reserved = List.generate(size, (_) => List<bool>.filled(size, false));

    _placeFinderPattern(grid, reserved, 0, 0);
    _placeFinderPattern(grid, reserved, size - 7, 0);
    _placeFinderPattern(grid, reserved, 0, size - 7);
    _placeAlignmentPattern(grid, reserved, 22, 22);
    _placeTimingPatterns(grid, reserved);
    _reserveFormatAreas(reserved);

    // Dark module wajib pada (x=8, y=4*V+9 = 21).
    grid[21][8] = true;
    reserved[21][8] = true;

    _placeDataBitsWithMask0(grid, reserved, allCodewords);
    _placeFormatInfoM0(grid);

    return List.generate(
      size,
      (r) => List.generate(size, (c) => grid[r][c] ?? false),
    );
  }

  static Uint8List _buildDataCodewords(List<int> payloadBytes) {
    final bits = <int>[];
    void addBits(int value, int bitLength) {
      for (var i = bitLength - 1; i >= 0; i--) {
        bits.add((value >> i) & 1);
      }
    }

    // Mode Byte (0100), diikuti jumlah karakter (8 bit) untuk Version 1-9.
    addBits(0x4, 4);
    addBits(payloadBytes.length, 8);
    for (final b in payloadBytes) {
      addBits(b & 0xFF, 8);
    }

    final maxDataBits = _dataCodewords * 8;
    final terminatorLen = (maxDataBits - bits.length).clamp(0, 4);
    for (var i = 0; i < terminatorLen; i++) {
      bits.add(0);
    }
    while (bits.length % 8 != 0) {
      bits.add(0);
    }

    final bytes = Uint8List(_dataCodewords);
    var idx = 0;
    for (var i = 0; i < bits.length; i += 8) {
      var val = 0;
      for (var b = 0; b < 8; b++) {
        val = (val << 1) | bits[i + b];
      }
      bytes[idx++] = val;
    }

    const padBytes = [0xEC, 0x11];
    var padIdx = 0;
    while (idx < _dataCodewords) {
      bytes[idx++] = padBytes[padIdx % 2];
      padIdx++;
    }
    return bytes;
  }

  static Uint8List _computeReedSolomonEcc(Uint8List data) {
    final exp = List<int>.filled(512, 0);
    final log = List<int>.filled(256, 0);
    var x = 1;
    for (var i = 0; i < 255; i++) {
      exp[i] = x;
      log[x] = i;
      x <<= 1;
      if ((x & 0x100) != 0) {
        x ^= 0x11D;
      }
    }
    for (var i = 255; i < 512; i++) {
      exp[i] = exp[i - 255];
    }

    int gfMul(int a, int b) {
      if (a == 0 || b == 0) return 0;
      return exp[log[a] + log[b]];
    }

    var gen = <int>[1];
    for (var i = 0; i < _eccCodewords; i++) {
      final factor = [1, exp[i]];
      final next = List<int>.filled(gen.length + 1, 0);
      for (var j = 0; j < gen.length; j++) {
        for (var k = 0; k < factor.length; k++) {
          next[j + k] ^= gfMul(gen[j], factor[k]);
        }
      }
      gen = next;
    }

    final msg = Uint8List(data.length + _eccCodewords)..setRange(0, data.length, data);
    for (var i = 0; i < data.length; i++) {
      final coef = msg[i];
      if (coef == 0) continue;
      for (var j = 0; j < gen.length; j++) {
        msg[i + j] ^= gfMul(gen[j], coef);
      }
    }
    return Uint8List.sublistView(msg, data.length);
  }

  static void _placeFinderPattern(
    List<List<bool?>> grid,
    List<List<bool>> reserved,
    int startRow,
    int startCol,
  ) {
    for (var dr = -1; dr <= 7; dr++) {
      for (var dc = -1; dc <= 7; dc++) {
        final r = startRow + dr;
        final c = startCol + dc;
        if (r < 0 || r >= size || c < 0 || c >= size) continue;
        final isBorder = dr == -1 || dr == 7 || dc == -1 || dc == 7;
        final isOuter = dr == 0 || dr == 6 || dc == 0 || dc == 6;
        final isInner = dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4;
        grid[r][c] = !isBorder && (isOuter || isInner);
        reserved[r][c] = true;
      }
    }
  }

  static void _placeAlignmentPattern(
    List<List<bool?>> grid,
    List<List<bool>> reserved,
    int centerRow,
    int centerCol,
  ) {
    for (var dr = -2; dr <= 2; dr++) {
      for (var dc = -2; dc <= 2; dc++) {
        final r = centerRow + dr;
        final c = centerCol + dc;
        final isDark =
            dr.abs() == 2 || dc.abs() == 2 || (dr == 0 && dc == 0);
        grid[r][c] = isDark;
        reserved[r][c] = true;
      }
    }
  }

  static void _placeTimingPatterns(
    List<List<bool?>> grid,
    List<List<bool>> reserved,
  ) {
    for (var i = 8; i < size - 8; i++) {
      final dark = i % 2 == 0;
      if (!reserved[6][i]) {
        grid[6][i] = dark;
        reserved[6][i] = true;
      }
      if (!reserved[i][6]) {
        grid[i][6] = dark;
        reserved[i][6] = true;
      }
    }
  }

  static void _reserveFormatAreas(List<List<bool>> reserved) {
    for (var i = 0; i <= 8; i++) {
      reserved[8][i] = true;
      reserved[i][8] = true;
    }
    for (var i = size - 8; i < size; i++) {
      reserved[8][i] = true;
      reserved[i][8] = true;
    }
  }

  static void _placeDataBitsWithMask0(
    List<List<bool?>> grid,
    List<List<bool>> reserved,
    Uint8List codewords,
  ) {
    var bitIdx = 0;
    final totalBits = codewords.length * 8;
    var upward = true;

    for (var col = size - 1; col > 0; col -= 2) {
      if (col == 6) col--;
      for (var step = 0; step < size; step++) {
        final r = upward ? (size - 1 - step) : step;
        for (var offset = 0; offset < 2; offset++) {
          final c = col - offset;
          if (reserved[r][c]) continue;
          var bit = false;
          if (bitIdx < totalBits) {
            final byteVal = codewords[bitIdx >> 3];
            bit = ((byteVal >> (7 - (bitIdx & 7))) & 1) == 1;
            bitIdx++;
          }
          // Mask 0: (row + col) % 2 == 0.
          if ((r + c) % 2 == 0) {
            bit = !bit;
          }
          grid[r][c] = bit;
        }
      }
      upward = !upward;
    }
  }

  static void _placeFormatInfoM0(List<List<bool?>> grid) {
    // Format bits untuk ECC Level M (00) + Mask 0 (000): 0x5412 = 101010000010010.
    const formatBits = 0x5412;
    bool bitAt(int idx) => ((formatBits >> idx) & 1) == 1;

    // Salinan 1 di sekitar sudut kiri atas.
    const topLeftRows = [8, 8, 8, 8, 8, 8, 8, 8, 7, 5, 4, 3, 2, 1, 0];
    const topLeftCols = [0, 1, 2, 3, 4, 5, 7, 8, 8, 8, 8, 8, 8, 8, 8];
    for (var i = 0; i < 15; i++) {
      grid[topLeftRows[i]][topLeftCols[i]] = bitAt(14 - i);
    }

    // Salinan 2 di sudut kiri bawah & kanan atas.
    for (var i = 0; i < 7; i++) {
      grid[size - 1 - i][8] = bitAt(i);
    }
    for (var i = 7; i < 15; i++) {
      grid[8][size - 15 + i] = bitAt(i);
    }
  }
}

/// Widget QR Code KOMah berbasis [CustomPainter] untuk di-scan atau diunduh.
class KomahQrCodeView extends StatelessWidget {
  const KomahQrCodeView({
    super.key,
    required this.payload,
    this.dimension = 188,
    this.moduleColor = AppColors.textTitle,
  });

  final String payload;
  final double dimension;
  final Color moduleColor;

  @override
  Widget build(BuildContext context) {
    final matrix = KomahQrMatrix.encode(payload);
    return Container(
      width: dimension,
      height: dimension,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: CustomPaint(
        painter: _QrMatrixPainter(matrix: matrix, color: moduleColor),
      ),
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  const _QrMatrixPainter({required this.matrix, required this.color});

  final List<List<bool>> matrix;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.fill;
    final count = matrix.length;
    final cellW = size.width / count;
    final cellH = size.height / count;

    for (var r = 0; r < count; r++) {
      for (var c = 0; c < count; c++) {
        if (!matrix[r][c]) continue;
        canvas.drawRect(
          Rect.fromLTWH(c * cellW, r * cellH, cellW + 0.25, cellH + 0.25),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrMatrixPainter oldDelegate) =>
      oldDelegate.matrix != matrix || oldDelegate.color != color;
}
