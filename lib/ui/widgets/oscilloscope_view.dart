import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/studio_theme.dart';

/// Matte-black hardware oscilloscope viewport inspired by analog field
/// recorders, driven by the real 16 kHz AudioRecord RMS level.
class OscilloscopeView extends StatefulWidget {
  const OscilloscopeView({
    required this.level,
    required this.isRecording,
    required this.topRightLabel,
    required this.bottomLeftLabel,
    required this.bottomRightLabel,
    this.height = 148,
    super.key,
  });

  final double level;
  final bool isRecording;
  final String topRightLabel;
  final String bottomLeftLabel;
  final String bottomRightLabel;
  final double height;

  @override
  State<OscilloscopeView> createState() => _OscilloscopeViewState();
}

class _OscilloscopeViewState extends State<OscilloscopeView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker;
  final List<double> _history = List<double>.filled(48, 0.0, growable: true);

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.isRecording) {
      _ticker.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant OscilloscopeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording && !_ticker.isAnimating) {
      _ticker.repeat();
    } else if (!widget.isRecording && _ticker.isAnimating) {
      _ticker.stop();
    }
    _history.removeAt(0);
    _history.add(widget.isRecording ? widget.level.clamp(0.02, 1.0) : 0.0);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  String _dbLabel() {
    if (!widget.isRecording || widget.level <= 0.001) return '-- dB';
    final db = (20 * log(widget.level.clamp(0.005, 1.0)) / ln10).clamp(-48, 0);
    return '${db.round()} dB';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    final monoMuted = StudioTheme.monoStyle.copyWith(
      color: const Color(0xFF8B877D),
      fontSize: 10.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.4,
    );

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: s.scopeBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: widget.isRecording
              ? s.vermilion.withValues(alpha: 0.55)
              : s.hairline,
          width: 1,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: AnimatedBuilder(
                animation: _ticker,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _OscilloscopePainter(
                      history: _history,
                      level: widget.isRecording ? widget.level : 0.0,
                      phase: _ticker.value * pi * 2,
                      gridColor: s.scopeGrid,
                      vermilion: s.vermilion,
                      isRecording: widget.isRecording,
                    ),
                  );
                },
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 12,
            right: 12,
            child: Row(
              children: [
                Text(_dbLabel(), style: monoMuted),
                const Spacer(),
                Text(widget.topRightLabel, style: monoMuted),
              ],
            ),
          ),
          Positioned(
            bottom: 10,
            left: 12,
            right: 12,
            child: Row(
              children: [
                Text(widget.bottomLeftLabel, style: monoMuted),
                const Spacer(),
                Text(widget.bottomRightLabel, style: monoMuted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OscilloscopePainter extends CustomPainter {
  _OscilloscopePainter({
    required this.history,
    required this.level,
    required this.phase,
    required this.gridColor,
    required this.vermilion,
    required this.isRecording,
  });

  final List<double> history;
  final double level;
  final double phase;
  final Color gridColor;
  final Color vermilion;
  final bool isRecording;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.8;

    // Subtle oscilloscope reticle grid.
    const cols = 8;
    const rows = 4;
    for (var i = 1; i < cols; i++) {
      final x = size.width * i / cols;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var j = 1; j < rows; j++) {
      final y = size.height * j / rows;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final midY = size.height / 2;

    // Baseline.
    canvas.drawLine(
      Offset(0, midY),
      Offset(size.width, midY),
      Paint()
        ..color = gridColor.withValues(alpha: 1.0)
        ..strokeWidth = 1,
    );

    // Primary crisp alabaster trace.
    final primaryPath = Path();
    final harmonicPath = Path();
    const steps = 96;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = size.width * t;
      final window = sin(t * pi); // taper cleanly at left/right bezel
      final histIdx = (t * (history.length - 1)).round().clamp(0, history.length - 1);
      final localAmp = isRecording
          ? max(level * 0.82, history[histIdx])
          : 0.015;
      final maxOffset = size.height * 0.34;

      final y1 = midY +
          sin(t * pi * 6.0 - phase) *
              cos(t * pi * 2.5 + phase * 0.5) *
              localAmp *
              window *
              maxOffset;
      final y2 = midY +
          sin(t * pi * 9.0 + phase * 1.2) *
              localAmp *
              0.55 *
              window *
              maxOffset;

      if (i == 0) {
        primaryPath.moveTo(x, y1);
        harmonicPath.moveTo(x, y2);
      } else {
        primaryPath.lineTo(x, y1);
        harmonicPath.lineTo(x, y2);
      }
    }

    canvas.drawPath(
      harmonicPath,
      Paint()
        ..color = vermilion.withValues(alpha: isRecording ? 0.85 : 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      primaryPath,
      Paint()
        ..color = const Color(0xFFF4F3EE).withValues(alpha: isRecording ? 0.95 : 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Vermilion center playhead needle.
    final centerX = size.width / 2;
    canvas.drawLine(
      Offset(centerX, 24),
      Offset(centerX, size.height - 24),
      Paint()
        ..color = vermilion.withValues(alpha: isRecording ? 0.9 : 0.45)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _OscilloscopePainter old) =>
      old.level != level ||
      old.phase != phase ||
      old.isRecording != isRecording;
}
