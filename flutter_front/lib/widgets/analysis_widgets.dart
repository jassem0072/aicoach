import 'package:flutter/material.dart';

class PossessionBar extends StatelessWidget {
  final double team1Pct;
  final double team2Pct;
  final Color team1Color;
  final Color team2Color;

  const PossessionBar({
    super.key,
    required this.team1Pct,
    required this.team2Pct,
    required this.team1Color,
    required this.team2Color,
  });

  @override
  Widget build(BuildContext context) {
    final total = team1Pct + team2Pct;
    final t1 = total == 0 ? 0.5 : (team1Pct / total).clamp(0.0, 1.0);
    final t2 = 1.0 - t1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              flex: (t1 * 1000).round().clamp(1, 999),
              child: Container(height: 22, color: team1Color),
            ),
            Expanded(
              flex: (t2 * 1000).round().clamp(1, 999),
              child: Container(height: 22, color: team2Color),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${team1Pct.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: team1Color,
              ),
            ),
            Text(
              '${team2Pct.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: team2Color,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class ZoneStackedBar extends StatelessWidget {
  final Map<String, dynamic> zones;
  final Color color;

  const ZoneStackedBar({
    super.key,
    required this.zones,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final def = (zones['defensive'] ?? 0).toDouble();
    final mid = (zones['middle'] ?? 0).toDouble();
    final att = (zones['attacking'] ?? 0).toDouble();
    final total = def + mid + att;
    if (total <= 0) {
      return Container(height: 8, color: Colors.white10);
    }

    final d = def / total;
    final m = mid / total;
    final a = att / total;

    return Row(
      children: [
        Expanded(
          flex: (d * 1000).round().clamp(1, 999),
          child: Container(height: 8, color: color.withValues(alpha: 0.7)),
        ),
        Expanded(
          flex: (m * 1000).round().clamp(1, 999),
          child: Container(height: 8, color: color.withValues(alpha: 0.45)),
        ),
        Expanded(
          flex: (a * 1000).round().clamp(1, 999),
          child: Container(height: 8, color: color.withValues(alpha: 0.2)),
        ),
      ],
    );
  }
}

class MiniPitchShape extends StatelessWidget {
  final double widthM;
  final double depthM;
  final Color color;

  const MiniPitchShape({
    super.key,
    required this.widthM,
    required this.depthM,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final maxWidth = 105.0;
    final maxDepth = 68.0;
    final wFrac = (widthM / maxWidth).clamp(0.0, 1.0);
    final dFrac = (depthM / maxDepth).clamp(0.0, 1.0);

    // Leave margin around the diagram for the dimension labels so they never
    // overlap the shaded rectangle.
    const margin = 14.0;
    const pitchW = 104.0;
    const pitchH = 64.0;

    return CustomPaint(
      size: Size(pitchW + margin, pitchH + margin),
      painter: _MiniPitchPainter(
        wFrac: wFrac,
        dFrac: dFrac,
        color: color,
        margin: margin,
        pitchW: pitchW,
        pitchH: pitchH,
      ),
    );
  }
}

class _MiniPitchPainter extends CustomPainter {
  final double wFrac;
  final double dFrac;
  final Color color;
  final double margin;
  final double pitchW;
  final double pitchH;

  _MiniPitchPainter({
    required this.wFrac,
    required this.dFrac,
    required this.color,
    required this.margin,
    required this.pitchW,
    required this.pitchH,
  });

  TextPainter _tp(String text) => TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(fontSize: 9, color: Colors.white70, height: 1.2),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final left = margin / 2;
    final top = margin / 2;
    final right = left + pitchW;
    final bottom = top + pitchH;

    final border = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(Rect.fromLTWH(left, top, pitchW, pitchH), border);

    final rectW = pitchW * wFrac;
    final rectH = pitchH * dFrac;
    final rl = left + (pitchW - rectW) / 2;
    final rt = top + (pitchH - rectH) / 2;

    final fill = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(rl, rt, rectW, rectH), fill);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(Rect.fromLTWH(rl, rt, rectW, rectH), stroke);

    final dim = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // WIDTH label above the diagram (dimension line with end ticks).
    final widthText = _tp('${(wFrac * 105).toStringAsFixed(1)}m');
    final wy = top - 7;
    canvas.drawLine(Offset(left, wy), Offset(right, wy), dim);
    canvas.drawLine(Offset(left, wy - 2), Offset(left, wy + 2), dim);
    canvas.drawLine(Offset(right, wy - 2), Offset(right, wy + 2), dim);
    widthText.paint(canvas, Offset((left + right) / 2 - widthText.width / 2, wy - widthText.height - 1));

    // DEPTH label to the right of the diagram (dimension line with end ticks).
    final depthText = _tp('${(dFrac * 68).toStringAsFixed(1)}m');
    final dx = right + 7;
    canvas.drawLine(Offset(dx, top), Offset(dx, bottom), dim);
    canvas.drawLine(Offset(dx - 2, top), Offset(dx + 2, top), dim);
    canvas.drawLine(Offset(dx - 2, bottom), Offset(dx + 2, bottom), dim);
    depthText.paint(canvas, Offset(dx + 3, (top + bottom) / 2 - depthText.height / 2));
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class StatComparisonRow extends StatelessWidget {
  final String label;
  final double team1Value;
  final double team2Value;
  final String unit;
  final IconData icon;
  final Color team1Color;
  final Color team2Color;

  const StatComparisonRow({
    super.key,
    required this.label,
    required this.team1Value,
    required this.team2Value,
    required this.unit,
    required this.icon,
    required this.team1Color,
    required this.team2Color,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = (team1Value.abs() + team2Value.abs()).clamp(0.01, double.infinity);
    final t1Frac = (team1Value / maxVal).clamp(0.0, 1.0);
    final t2Frac = (team2Value / maxVal).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: Colors.white60),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: (t1Frac * 1000).round().clamp(1, 999),
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              color: team1Color,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: ((1 - t1Frac) * 1000).round().clamp(1, 999),
                          child: Container(height: 6, color: Colors.white10),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${team1Value.toStringAsFixed(1)} $unit',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: team1Color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: ((1 - t2Frac) * 1000).round().clamp(1, 999),
                          child: Container(height: 6, color: Colors.white10),
                        ),
                        Expanded(
                          flex: (t2Frac * 1000).round().clamp(1, 999),
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              color: team2Color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${team2Value.toStringAsFixed(1)} $unit',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: team2Color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class TeamStatSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const TeamStatSection({
    super.key,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: Colors.white54,
          ),
        ),
        const SizedBox(height: 6),
        ...children,
      ],
    );
  }
}
