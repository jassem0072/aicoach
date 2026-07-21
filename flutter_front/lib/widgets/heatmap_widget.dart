import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

const _kPitchLengthM = 105.0;
const _kPitchWidthM = 68.0;
const _kPenaltyDepthM = 16.5;
const _kPenaltyWidthM = 40.32;
const _kGoalAreaDepthM = 5.5;
const _kGoalAreaWidthM = 18.32;
const _kPenaltySpotM = 11.0;
const _kCenterCircleRadiusM = 9.15;
const _kCornerArcRadiusM = 1.0;
const _kGoalWidthM = 7.32;

// Minimum number of frames a team's movement is sampled over before its
// heatmap density is considered meaningful. Short clips can still produce a
// grid, but a near-empty grid would otherwise render as a uniform wash.
const _kMinSamplesForHeatmap = 5;

class HeatmapWidget extends StatelessWidget {
  final List<dynamic> data;
  final int rows;
  final int cols;
  final String label;
  final Color accent;
  final double aspect;
  final int? samples;

  const HeatmapWidget({
    super.key,
    required this.data,
    required this.rows,
    required this.cols,
    this.label = '',
    this.accent = Colors.red,
    this.aspect = _kPitchLengthM / _kPitchWidthM,
    this.samples,
  });

  @override
  Widget build(BuildContext context) {
    // Normalise the grid to a dense List<List<double>> and find the max value.
    // The pipeline emits a 120 (rows) x 40 (cols) grid; guard against
    // transposed/ragged shapes so a real array is never silently dropped.
    final grid = <List<double>>[];
    double maxV = 0;
    for (final row in data) {
      if (row is! List) continue;
      final r = <double>[];
      for (final v in row) {
        final d = (v is num ? v : 0).toDouble();
        if (d > maxV) maxV = d;
        r.add(d);
      }
      if (r.isNotEmpty) grid.add(r);
    }
    final gridRows = grid.length;
    final gridCols = gridRows > 0 ? grid[0].length : 0;
    // Fall back to the configured dims if the data is missing/empty.
    final effectiveRows = gridRows > 0 ? gridRows : rows;
    final effectiveCols = gridCols > 0 ? gridCols : cols;

    final insufficient = (samples ?? 0) < _kMinSamplesForHeatmap;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ],
            ),
          ),
        AspectRatio(
          aspectRatio: aspect,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0B3D1E),
              border: Border.all(color: Colors.white24),
              borderRadius: BorderRadius.circular(6),
            ),
            child: gridRows == 0
                ? const Center(
                    child: Text(
                      'No movement data',
                      style: TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: CustomPaint(
                      painter: _HeatmapPainter(
                        grid: grid,
                        rows: effectiveRows,
                        cols: effectiveCols,
                        maxV: maxV,
                      ),
                      size: Size.infinite,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: _HeatmapLegend(accent: accent)),
            if (insufficient)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  'LOW SAMPLE',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: accent.withValues(alpha: 0.8),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HeatmapLegend extends StatelessWidget {
  final Color accent;
  const _HeatmapLegend({required this.accent});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'LOW',
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: accent.withValues(alpha: 0.55),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            height: 6,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              gradient: LinearGradient(
                colors: const [
                  Color(0x00000000),
                  Color(0xFF0000FF),
                  Color(0xFF00A000),
                  Color(0xFF80FF00),
                  Color(0xFFFFFF00),
                  Color(0xFFFF8000),
                  Color(0xFFFF0000),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          'HIGH',
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: accent,
          ),
        ),
      ],
    );
  }
}

/// 2D Gaussian smoothing (separable) applied to the density grid so the
/// binned counts become soft gradient blobs instead of blocky cells.
List<List<double>> _gaussianSmooth(List<List<double>> src, int rows, int cols,
    {double sigma = 1.4, int radius = 2}) {
  if (rows == 0 || cols == 0) return src;
  final kernel = <double>[];
  var sum = 0.0;
  for (int i = -radius; i <= radius; i++) {
    final w = math.exp(-(i * i) / (2 * sigma * sigma));
    kernel.add(w);
    sum += w;
  }
  for (int i = 0; i < kernel.length; i++) {
    kernel[i] /= sum;
  }

  // Temporary buffers.
  final temp = List.generate(rows, (_) => List<double>.filled(cols, 0.0));
  final out = List.generate(rows, (_) => List<double>.filled(cols, 0.0));

  // Horizontal pass.
  for (int r = 0; r < rows; r++) {
    for (int c = 0; c < cols; c++) {
      var acc = 0.0;
      for (int k = -radius; k <= radius; k++) {
        final cc = (c + k).clamp(0, cols - 1);
        acc += src[r][cc] * kernel[k + radius];
      }
      temp[r][c] = acc;
    }
  }
  // Vertical pass.
  for (int c = 0; c < cols; c++) {
    for (int r = 0; r < rows; r++) {
      var acc = 0.0;
      for (int k = -radius; k <= radius; k++) {
        final rr = (r + k).clamp(0, rows - 1);
        acc += temp[rr][c] * kernel[k + radius];
      }
      out[r][c] = acc;
    }
  }
  return out;
}

class _HeatmapPainter extends CustomPainter {
  final List<List<double>> grid;
  final int rows;
  final int cols;
  final double maxV;

  late final List<List<double>> _smoothed;
  late final double _smoothedMax;

  _HeatmapPainter({
    required this.grid,
    required this.rows,
    required this.cols,
    required this.maxV,
  })  : _smoothed = _gaussianSmooth(grid, rows, cols, sigma: 4.0, radius: 6) {
    var m = 0.0;
    for (final row in _smoothed) {
      for (final v in row) {
        if (v > m) m = v;
      }
    }
    _smoothedMax = m;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final norm = _smoothedMax <= 0 ? 1.0 : _smoothedMax;

    final cellW = size.width / cols;
    final cellH = size.height / rows;

    final recorder = ui.PictureRecorder();
    final off = Canvas(recorder);
    for (int r = 0; r < rows; r++) {
      if (r >= _smoothed.length) continue;
      final row = _smoothed[r];
      for (int c = 0; c < cols; c++) {
        if (c >= row.length) continue;
        final v = row[c];
        if (v <= 0) continue;
        final t = (v / norm).clamp(0.0, 1.0);
        final intensity = math.pow(t, 0.65).toDouble();
        if (intensity <= 0.02) continue;
        final cx = (c + 0.5) * cellW;
        final cy = (r + 0.5) * cellH;
        final rad = (math.max(cellW, cellH) * (0.9 + 2.2 * intensity));
        final blobPaint = Paint()
          ..style = PaintingStyle.fill
          ..color = _heatColor(intensity)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5.0);
        off.drawCircle(Offset(cx, cy), rad, blobPaint);
      }
    }
    final picture = recorder.endRecording();
    final densityImage = picture.toImageSync(size.width.toInt(), size.height.toInt());

    _drawPitchBackground(canvas, size);

    paint
      ..style = PaintingStyle.fill
      ..blendMode = BlendMode.srcOver
      ..color = const Color(0x66000000);
    canvas.drawImage(densityImage, Offset.zero, paint);

    _drawPitchMarkingsOnTop(canvas, size);
  }

  void _drawPitchBackground(Canvas canvas, Size size) {
    final bgPaint = Paint()..style = PaintingStyle.fill..color = const Color(0xFF1B5E20);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final stripeW = size.width / 10;
    final stripePaint = Paint()
      ..style = PaintingStyle.fill
      ..color = const Color(0x0DFFFFFF);
    for (int i = 0; i < 10; i += 2) {
      canvas.drawRect(
        Rect.fromLTWH(i * stripeW, 0, stripeW, size.height),
        stripePaint,
      );
    }
  }

  void _drawPitchMarkingsOnTop(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final scaleX = w / _kPitchLengthM;
    final scaleY = h / _kPitchWidthM;

    final penaltyDepth = _kPenaltyDepthM * scaleX;
    final penaltyHalfWidth = (_kPenaltyWidthM / 2) * scaleY;
    final goalAreaDepth = _kGoalAreaDepthM * scaleX;
    final goalAreaHalfWidth = (_kGoalAreaWidthM / 2) * scaleY;
    final penaltySpot = _kPenaltySpotM * scaleX;
    final centerRadius = _kCenterCircleRadiusM * scaleX;
    final cornerRadius = _kCornerArcRadiusM * scaleX;
    final goalWidth = _kGoalWidthM * scaleY;

    final centerX = w / 2;
    final centerY = h / 2;
    final left = 0.0;
    final right = w;

    final shadowPaint = Paint()
      ..color = const Color(0x66000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(3.0, size.width / 240)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 2.0);

    final linePaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, size.width / 320);

    final fillPaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.fill;

    _drawShadowedRect(canvas, Rect.fromLTWH(0, 0, w, h), shadowPaint);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), linePaint);

    _drawShadowedLine(canvas, Offset(centerX, 0), Offset(centerX, h), shadowPaint);
    canvas.drawLine(Offset(centerX, 0), Offset(centerX, h), linePaint);

    _drawShadowedCircle(canvas, Offset(centerX, centerY), centerRadius, shadowPaint);
    canvas.drawCircle(Offset(centerX, centerY), centerRadius, linePaint);
    canvas.drawCircle(Offset(centerX, centerY), math.max(2.0, centerRadius * 0.07), fillPaint);

    _drawShadowedRect(canvas, Rect.fromLTRB(0, (h / 2) - penaltyHalfWidth, penaltyDepth, (h / 2) + penaltyHalfWidth), shadowPaint);
    _drawPenaltyBox(canvas, w, h, left, penaltyDepth, penaltyHalfWidth, linePaint);
    _drawShadowedRect(canvas, Rect.fromLTRB(w - penaltyDepth, (h / 2) - penaltyHalfWidth, w, (h / 2) + penaltyHalfWidth), shadowPaint);
    _drawPenaltyBox(canvas, w, h, right, penaltyDepth, penaltyHalfWidth, linePaint);

    _drawShadowedRect(canvas, Rect.fromLTRB(0, (h / 2) - goalAreaHalfWidth, goalAreaDepth, (h / 2) + goalAreaHalfWidth), shadowPaint);
    _drawGoalArea(canvas, w, h, left, goalAreaDepth, goalAreaHalfWidth, linePaint);
    _drawShadowedRect(canvas, Rect.fromLTRB(w - goalAreaDepth, (h / 2) - goalAreaHalfWidth, w, (h / 2) + goalAreaHalfWidth), shadowPaint);
    _drawGoalArea(canvas, w, h, right, goalAreaDepth, goalAreaHalfWidth, linePaint);

    _drawShadowedCircle(canvas, Offset(penaltySpot, centerY), math.max(2.0, centerRadius * 0.07), shadowPaint);
    canvas.drawCircle(Offset(penaltySpot, centerY), math.max(2.0, centerRadius * 0.07), fillPaint);
    _drawShadowedCircle(canvas, Offset(right - penaltySpot, centerY), math.max(2.0, centerRadius * 0.07), shadowPaint);
    canvas.drawCircle(Offset(right - penaltySpot, centerY), math.max(2.0, centerRadius * 0.07), fillPaint);

    _drawShadowedArc(canvas, Rect.fromCircle(center: Offset(left, 0), radius: cornerRadius), 0, 1.5708, shadowPaint);
    _drawCornerArc(canvas, left, 0, cornerRadius, 0, linePaint);
    _drawShadowedArc(canvas, Rect.fromCircle(center: Offset(right, 0), radius: cornerRadius), 0, 1.5708, shadowPaint);
    _drawCornerArc(canvas, right, 0, cornerRadius, 1.5708, linePaint);
    _drawShadowedArc(canvas, Rect.fromCircle(center: Offset(left, h), radius: cornerRadius), -1.5708, 1.5708, shadowPaint);
    _drawCornerArc(canvas, left, h, cornerRadius, -1.5708, linePaint);
    _drawShadowedArc(canvas, Rect.fromCircle(center: Offset(right, h), radius: cornerRadius), 3.1416, 1.5708, shadowPaint);
    _drawCornerArc(canvas, right, h, cornerRadius, 3.1416, linePaint);

    final goalLinePaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, size.width / 280);
    _drawShadowedLine(canvas, Offset(left, centerY - goalWidth / 2), Offset(left, centerY + goalWidth / 2), shadowPaint);
    canvas.drawLine(Offset(left, centerY - goalWidth / 2), Offset(left, centerY + goalWidth / 2), goalLinePaint);
    _drawShadowedLine(canvas, Offset(right, centerY - goalWidth / 2), Offset(right, centerY + goalWidth / 2), shadowPaint);
    canvas.drawLine(Offset(right, centerY - goalWidth / 2), Offset(right, centerY + goalWidth / 2), goalLinePaint);
  }

  void _drawShadowedRect(Canvas canvas, Rect rect, Paint shadowPaint) {
    canvas.drawRect(rect, shadowPaint);
  }

  void _drawShadowedLine(Canvas canvas, Offset from, Offset to, Paint shadowPaint) {
    canvas.drawLine(from, to, shadowPaint);
  }

  void _drawShadowedCircle(Canvas canvas, Offset center, double radius, Paint shadowPaint) {
    canvas.drawCircle(center, radius, shadowPaint);
  }

  void _drawShadowedArc(Canvas canvas, Rect rect, double startAngle, double sweepAngle, Paint shadowPaint) {
    canvas.drawArc(rect, startAngle, sweepAngle, false, shadowPaint);
  }

  void _drawPenaltyBox(Canvas canvas, double w, double h, double xSide, double depth, double halfWidth, Paint paint) {
    final x = xSide == 0 ? 0.0 : w - depth;
    final rect = Rect.fromLTRB(
      x,
      (h / 2) - halfWidth,
      xSide == 0 ? depth : w,
      (h / 2) + halfWidth,
    );
    canvas.drawRect(rect, paint);
  }

  void _drawGoalArea(Canvas canvas, double w, double h, double xSide, double depth, double halfWidth, Paint paint) {
    final x = xSide == 0 ? 0.0 : w - depth;
    final rect = Rect.fromLTRB(
      x,
      (h / 2) - halfWidth,
      xSide == 0 ? depth : w,
      (h / 2) + halfWidth,
    );
    canvas.drawRect(rect, paint);
  }

  void _drawCornerArc(Canvas canvas, double x, double y, double radius, double startAngle, Paint paint) {
    canvas.drawArc(Rect.fromCircle(center: Offset(x, y), radius: radius), startAngle, 1.5708, false, paint);
  }

  // Multi-stop heat colormap: transparent → blue → green → yellow → orange → red.
  // Low density fades toward transparent so the pitch stays visible underneath.
  Color _heatColor(double t) {
    if (t <= 0.01) return const Color(0x00000000);
    final alpha = (t * 0.88).clamp(0.0, 0.88);
    Color color;
    if (t < 0.15) {
      final lt = t / 0.15;
      color = Color.lerp(const Color(0xFF0000FF), const Color(0xFF00A000), lt)!;
    } else if (t < 0.35) {
      final lt = (t - 0.15) / 0.2;
      color = Color.lerp(const Color(0xFF00A000), const Color(0xFF80FF00), lt)!;
    } else if (t < 0.55) {
      final lt = (t - 0.35) / 0.2;
      color = Color.lerp(const Color(0xFF80FF00), const Color(0xFFFFFF00), lt)!;
    } else if (t < 0.75) {
      final lt = (t - 0.55) / 0.2;
      color = Color.lerp(const Color(0xFFFFFF00), const Color(0xFFFF8000), lt)!;
    } else {
      final lt = (t - 0.75) / 0.25;
      color = Color.lerp(const Color(0xFFFF8000), const Color(0xFFFF0000), lt)!;
    }
    return color.withValues(alpha: alpha);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
