import 'package:barcode/barcode.dart';
import 'package:flutter/material.dart';
import 'package:qr/qr.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';

/// Renders a real scannable QR code at runtime from a validated token payload.
/// Never hand-drawn and never contains static/demo strings.
class HmRuntimeQrCode extends StatelessWidget {
  const HmRuntimeQrCode({super.key, required this.payload, this.size = 180});

  final String payload;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (payload.trim().isEmpty) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            'Unavailable',
            style: HmTypography.base(size: 12, color: HmColors.textMuted),
          ),
        ),
      );
    }

    final qrCode = QrCode.fromData(
      data: payload,
      errorCorrectLevel: QrErrorCorrectLevel.M,
    );
    final qrImage = QrImage(qrCode);

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: HmColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HmColors.border),
      ),
      child: CustomPaint(painter: _QrPainter(qrImage)),
    );
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.qrImage);

  final QrImage qrImage;

  @override
  void paint(Canvas canvas, Size size) {
    final count = qrImage.moduleCount;
    final moduleSize = size.width / count;
    final paint = Paint()
      ..color = HmColors.textPrimary
      ..style = PaintingStyle.fill;

    for (var y = 0; y < count; y++) {
      for (var x = 0; x < count; x++) {
        if (qrImage.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH(
              x * moduleSize,
              y * moduleSize,
              moduleSize + 0.25,
              moduleSize + 0.25,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      oldDelegate.qrImage != qrImage;
}

/// Renders a runtime Code-128 barcode for Digital Student IDs from verified ID strings.
class HmRuntimeBarcode extends StatelessWidget {
  const HmRuntimeBarcode({super.key, required this.value, this.height = 56});

  final String value;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'ID code unavailable',
            style: HmTypography.base(size: 12, color: HmColors.textMuted),
          ),
        ),
      );
    }

    final bars = Barcode.code128().make(
      value,
      width: 240,
      height: height,
      drawText: false,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          height: height,
          child: CustomPaint(painter: _BarcodePainter(bars)),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: HmTypography.base(
            size: 12,
            weight: FontWeight.w600,
            color: HmColors.textPrimary,
            tabular: true,
          ),
        ),
      ],
    );
  }
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter(this.elements);

  final Iterable<BarcodeElement> elements;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = HmColors.textPrimary
      ..style = PaintingStyle.fill;
    final scaleX = size.width / 240.0;
    for (final el in elements) {
      if (el is BarcodeBar && el.black) {
        canvas.drawRect(
          Rect.fromLTWH(el.left * scaleX, el.top, el.width * scaleX, el.height),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) =>
      oldDelegate.elements != elements;
}
