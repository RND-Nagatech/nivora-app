import 'package:flutter/material.dart';
import '../../../../utils/app_assets.dart';

class SalesHero extends StatelessWidget {
  final String totalSalesLabel;
  final int? growthPercent;
  final bool amountVisible;
  final VoidCallback onToggleAmountVisibility;

  const SalesHero({
    super.key,
    required this.totalSalesLabel,
    required this.growthPercent,
    required this.amountVisible,
    required this.onToggleAmountVisibility,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 340;
      final textScale = MediaQuery.textScalerOf(context).scale(1);
      final extraHeight = textScale > 1 ? (textScale - 1) * 32 : 0.0;
      final negativeGrowth = (growthPercent ?? 0) < 0;
      final comparison = growthPercent == null
          ? '0%'
          : '${growthPercent! > 0 ? '+' : ''}$growthPercent%';

      return Container(
        height: (compact ? 116 : 118) + extraHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF27C642), Color(0xFF049E25), Color(0xFF007719)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26068A2D),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _SalesHeroWavePainter()),
                ),
              ),
              Positioned(
                right: compact ? -12 : -8,
                bottom: -8,
                child: IgnorePointer(
                  child: Image.asset(
                    AppAssets.homeSales,
                    height: compact ? 110 : 114,
                    width: compact ? 146 : 154,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 10, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Penjualan',
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 1),
                      SizedBox(
                        width: constraints.maxWidth * 0.65,
                        height: 44,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: AnimatedSize(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  fit: FlexFit.loose,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      amountVisible
                                          ? totalSalesLabel
                                          : 'Rp******',
                                      maxLines: 1,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                        height: 1,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: IconButton(
                                    onPressed: onToggleAmountVisibility,
                                    tooltip: amountVisible
                                        ? 'Sembunyikan total penjualan'
                                        : 'Tampilkan total penjualan',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                      width: 44,
                                      height: 44,
                                    ),
                                    iconSize: 21,
                                    color: Colors.white,
                                    icon: Icon(
                                      amountVisible
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: negativeGrowth
                              ? const Color(0xFFF8D7D7)
                              : const Color(0xFFC4F5CB),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: negativeGrowth
                                    ? const Color(0xFFFFF0F0)
                                    : const Color(0xFFF0FFF1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (growthPercent != null) ...[
                                    Icon(
                                      negativeGrowth
                                          ? Icons.south_east_rounded
                                          : Icons.north_east_rounded,
                                      size: 15,
                                      color: negativeGrowth
                                          ? const Color(0xFFB53939)
                                          : const Color(0xFF07862D),
                                    ),
                                    const SizedBox(width: 3),
                                  ],
                                  Text(
                                    comparison,
                                    style: TextStyle(
                                      color: negativeGrowth
                                          ? const Color(0xFFB53939)
                                          : const Color(0xFF07862D),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'dari bulan lalu',
                              style: TextStyle(
                                color: negativeGrowth
                                    ? const Color(0xFF8A2828)
                                    : const Color(0xFF168436),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _SalesHeroWavePainter extends CustomPainter {
  const _SalesHeroWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    final backWave = Path()
      ..moveTo(width * 0.28, height)
      ..cubicTo(
        width * 0.48,
        height * 0.72,
        width * 0.59,
        height * 0.76,
        width * 0.73,
        height * 0.64,
      )
      ..cubicTo(
        width * 0.87,
        height * 0.52,
        width * 0.94,
        height * 0.59,
        width,
        height * 0.46,
      )
      ..lineTo(width, height)
      ..close();
    canvas.drawPath(backWave, Paint()..color = const Color(0x5539D950));

    final frontWave = Path()
      ..moveTo(width * 0.49, height)
      ..cubicTo(
        width * 0.66,
        height * 0.79,
        width * 0.80,
        height * 0.88,
        width,
        height * 0.64,
      )
      ..lineTo(width, height)
      ..close();
    canvas.drawPath(frontWave, Paint()..color = const Color(0x333CE05D));
  }

  @override
  bool shouldRepaint(covariant _SalesHeroWavePainter oldDelegate) => false;
}
