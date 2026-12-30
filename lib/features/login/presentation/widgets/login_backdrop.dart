import 'package:flutter/material.dart';

class LoginBackdrop extends StatelessWidget {
  const LoginBackdrop({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: Align(
        alignment: Alignment.topLeft,
        child: CustomPaint(
          size: Size(MediaQuery.sizeOf(context).width * 0.34, 180),
          painter: _CornerPainter(),
        ),
      ),
    ),
  );
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..lineTo(size.width, 0)
      ..cubicTo(
        size.width * 0.96,
        size.height * 0.56,
        size.width * 0.54,
        size.height * 0.43,
        size.width * 0.28,
        size.height * 0.73,
      )
      ..quadraticBezierTo(size.width * 0.08, size.height * 0.98, 0, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDFFCDD), Color(0xFFEDFFEA)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) => false;
}
