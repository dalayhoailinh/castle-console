import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

// Black on white in both themes: cameras need it
class QrCodeView extends StatelessWidget {
  final String text;
  final double size;

  const QrCodeView({super.key, required this.text, this.size = 260});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _QrPainter(
        QrImage(
          QrCode(
            payload: QrPayload.fromString(text),
            errorCorrectLevel: QrErrorCorrectLevel.low,
          ),
        ),
      ),
    ),
  );
}

class _QrPainter extends CustomPainter {
  static const _quiet = 4;

  final QrImage image;

  const _QrPainter(this.image);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final dark = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    final module = size.width / (image.moduleCount + 2 * _quiet);
    for (var row = 0; row < image.moduleCount; row++) {
      for (var col = 0; col < image.moduleCount; col++) {
        if (!image.isDark(row, col)) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            (col + _quiet) * module,
            (row + _quiet) * module,
            module,
            module,
          ),
          dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.image != image;
}
