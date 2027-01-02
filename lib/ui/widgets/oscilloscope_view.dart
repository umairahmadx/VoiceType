import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/studio_theme.dart';
import '../view_models/dictation_vm.dart';

/// A bounded history of real level events. Widget rebuilds, screen rotations
/// and background timers never generate artificial sound samples.
class LevelHistory extends ConsumerStatefulWidget {
  const LevelHistory({super.key});
  @override
  ConsumerState<LevelHistory> createState() => _LevelHistoryState();
}

class _LevelHistoryState extends ConsumerState<LevelHistory> {
  final _samples = <double>[];
  @override
  Widget build(BuildContext context) {
    ref.listen(dictationVmProvider, (previous, current) {
      if (current.isListening) {
        if (previous?.isListening != true) _samples.clear();
        _samples.add(current.audioLevel.clamp(0, 1));
        if (_samples.length > 60) _samples.removeAt(0);
      } else if (current.lastSessionDurationMs == null) {
        _samples.clear();
      }
      setState(() {});
    });
    final s = context.studio;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _Bars(List.of(_samples), s.vermilion, s.muted),
        size: Size.infinite,
      ),
    );
  }
}

class _Bars extends CustomPainter {
  const _Bars(this.values, this.color, this.idle);
  final List<double> values;
  final Color color;
  final Color idle;
  @override
  void paint(Canvas canvas, Size size) {
    const count = 60;
    final step = size.width / count;
    final brush = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.min(3.6, step * .57);
    for (var i = 0; i < count; i++) {
      final source = i - count + values.length;
      final amplitude = source < 0 ? 0.0 : math.sqrt(values[source]);
      final dx = step * (i + .5);
      final cy = size.height / 2;
      final edge = math.min(1.0, math.min(i + 1, count - i) / 9);
      final halfHeight = amplitude * (cy - 2) * (.6 + .4 * edge);
      brush.color = source < 0
          ? idle.withValues(alpha: .36 * edge)
          : color.withValues(alpha: .22 + .78 * edge);
      canvas.drawLine(
        Offset(dx, cy - halfHeight),
        Offset(dx, cy + halfHeight),
        brush,
      );
    }
  }

  @override
  bool shouldRepaint(_Bars oldDelegate) => true;
}
