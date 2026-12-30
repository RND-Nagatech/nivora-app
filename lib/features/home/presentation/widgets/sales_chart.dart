import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../domain/entities/dashboard.dart';

class SalesChart extends StatelessWidget {
  final List<SaleDay> sales;
  final String month;
  final int days;
  const SalesChart({
    super.key,
    required this.sales,
    required this.month,
    required this.days,
  });

  @override
  Widget build(BuildContext context) {
    if (sales.isEmpty) {
      return const SizedBox(
        height: 130,
        child: Center(child: Text('Belum ada penjualan pada periode ini.')),
      );
    }
    final parts = month.split('-').map(int.parse).toList();
    final end = DateTime(parts[0], parts[1] + 1, 0).day;
    final today = DateTime.now();
    final last = parts[0] == today.year && parts[1] == today.month
        ? math.min(today.day, end)
        : end;
    final first = math.max(1, last - days + 1);
    final values = {for (final row in sales) row.day.day: row.amount};
    return SizedBox(
      height: 155,
      width: double.infinity,
      child: CustomPaint(
        painter: _Painter(
          [for (var day = first; day <= last; day++) values[day] ?? 0],
          first,
          last,
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  final List<int> values;
  final int first;
  final int last;
  _Painter(this.values, this.first, this.last);
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const left = 34.0;
    const top = 12.0;
    final right = size.width - 8;
    final bottom = size.height - 26;
    final height = bottom - top;
    final width = right - left;
    final ceiling = math.max(1, (values.reduce(math.max) * 1.2).ceil());
    for (var i = 0; i <= 3; i++) {
      final y = top + height * i / 3;
      canvas.drawLine(
        Offset(left, y),
        Offset(right, y),
        Paint()..color = const Color(0xFFE2EBE4),
      );
      final amount = (ceiling * (3 - i) / 3).round();
      _label(
        canvas,
        amount >= 1000000
            ? '${(amount / 1000000).toStringAsFixed(1)}jt'
            : amount >= 1000
            ? '${(amount / 1000).round()}rb'
            : '$amount',
        Offset(0, y - 7),
      );
    }
    final positions = [
      for (var i = 0; i < values.length; i++)
        Offset(
          left + width * (values.length == 1 ? 0 : i / (values.length - 1)),
          bottom - height * values[i] / ceiling,
        ),
    ];
    final line = Path()..moveTo(positions.first.dx, positions.first.dy);
    for (var i = 1; i < positions.length; i++) {
      final mid = (positions[i - 1].dx + positions[i].dx) / 2;
      line.cubicTo(
        mid,
        positions[i - 1].dy,
        mid,
        positions[i].dy,
        positions[i].dx,
        positions[i].dy,
      );
    }
    final area = Path.from(line)
      ..lineTo(positions.last.dx, bottom)
      ..lineTo(positions.first.dx, bottom)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x6633CC52), Color(0x0533CC52)],
        ).createShader(Rect.fromLTRB(left, top, right, bottom)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = const Color(0xFF00A825)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      positions.last,
      5,
      Paint()..color = const Color(0xFF00A825),
    );
    for (var i = 0; i < 5; i++) {
      final day = first + ((last - first) * i / 4).round();
      _label(canvas, '$day', Offset(left + width * i / 4 - 4, bottom + 7));
    }
  }

  static void _label(Canvas canvas, String value, Offset at) {
    final text = TextPainter(
      text: TextSpan(
        text: value,
        style: const TextStyle(color: Color(0xFF58655A), fontSize: 10),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _Painter old) =>
      old.first != first ||
      old.last != last ||
      old.values.toString() != values.toString();
}
