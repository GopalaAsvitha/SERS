import 'package:flutter/material.dart';

class SersLogoWidget extends StatelessWidget {
  final double size;
  final bool animate;

  const SersLogoWidget({
    super.key,
    this.size = 60,
    this.animate = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      child: CustomPaint(
        painter: SersLogoPainter(animate: animate),
        size: Size(size, size),
      ),
    );
  }
}

class SersLogoPainter extends CustomPainter {
  final bool animate;

  SersLogoPainter({this.animate = false});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final center = Offset(size.width / 2, size.height / 2);

    // Shield background
    final shieldPath = Path()
      ..moveTo(size.width * 0.5, size.height * 0.1)
      ..lineTo(size.width * 0.85, size.height * 0.275)
      ..lineTo(size.width * 0.85, size.height * 0.6)
      ..cubicTo(
        size.width * 0.85,
        size.height * 0.775,
        size.width * 0.675,
        size.height * 0.9,
        size.width * 0.5,
        size.height * 0.95,
      )
      ..cubicTo(
        size.width * 0.325,
        size.height * 0.9,
        size.width * 0.15,
        size.height * 0.775,
        size.width * 0.15,
        size.height * 0.6,
      )
      ..lineTo(size.width * 0.15, size.height * 0.275)
      ..close();

    // Fill shield
    paint.color = const Color(0xFF0A2463);
    canvas.drawPath(shieldPath, paint);

    // Shield border
    paint.color = const Color(0xFF0A2463).withOpacity(0.2);
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 1.5;
    canvas.drawPath(shieldPath, paint);

    // White cross in center
    paint.style = PaintingStyle.fill;
    paint.color = Colors.white;

    // Vertical bar of cross
    final verticalRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: size.width * 0.15,
        height: size.height * 0.275,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(verticalRect, paint);

    // Horizontal bar of cross
    final horizontalRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: size.width * 0.275,
        height: size.height * 0.15,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(horizontalRect, paint);

    // Red circle with exclamation
    paint.color = const Color(0xFFE63946);
    final circleCenter = Offset(size.width * 0.5, size.height * 0.15);
    canvas.drawCircle(circleCenter, size.width * 0.0875, paint);

    // Exclamation mark
    paint.color = Colors.white;
    final textPainter = TextPainter(
      text: const TextSpan(
        text: '!',
        style: TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        circleCenter.dx - textPainter.width / 2,
        circleCenter.dy - textPainter.height / 2 + 1,
      ),
    );

    // ECG line at bottom
    paint.color = const Color(0xFFE63946);
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 2;
    paint.strokeCap = StrokeCap.round;
    paint.strokeJoin = StrokeJoin.round;

    final ecgPath = Path();
    final ecgStartY = size.height * 0.675;
    final ecgWidth = size.width * 0.6;
    final ecgStartX = size.width * 0.2;

    ecgPath.moveTo(ecgStartX, ecgStartY);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.067, ecgStartY);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.133, ecgStartY - size.height * 0.025);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.167, ecgStartY + size.height * 0.025);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.2, ecgStartY - size.height * 0.0125);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.233, ecgStartY + size.height * 0.0125);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.267, ecgStartY);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.3, ecgStartY);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.333, ecgStartY);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.367, ecgStartY - size.height * 0.0125);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.4, ecgStartY + size.height * 0.0125);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.433, ecgStartY);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.467, ecgStartY);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.5, ecgStartY - size.height * 0.025);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.533, ecgStartY + size.height * 0.0125);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.567, ecgStartY);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.6, ecgStartY);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.633, ecgStartY);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.667, ecgStartY);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.7, ecgStartY - size.height * 0.0125);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.733, ecgStartY + size.height * 0.025);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.767, ecgStartY - size.height * 0.025);
    ecgPath.lineTo(ecgStartX + ecgWidth * 0.8, ecgStartY + size.height * 0.025);

    canvas.drawPath(ecgPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return animate;
  }
}
