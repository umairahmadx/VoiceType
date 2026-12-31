import 'dart:math';

import 'package:material_ui/material_ui.dart';

class WaveformVisualizer extends StatelessWidget {
  const WaveformVisualizer({
    super.key,
    required this.level,
    required this.isActive,
    this.barCount = 24,
    this.height = 42,
    this.color,
  });

  final double level;
  final bool isActive;
  final int barCount;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final activeColor = color ?? scheme.primary;
    final idleColor = scheme.outlineVariant;

    return SizedBox(
      height: height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(barCount, (index) {
          final normalizedPos = (index / (barCount - 1)) * 2 - 1;
          final envelope = 1.0 - (normalizedPos.abs() * 0.65);
          final ripple = isActive
              ? (sin(index * 0.85 + level * 9.0).abs() * 0.55 + 0.45)
              : 0.16;
          final barHeight = max(
            4.0,
            height * envelope * (isActive ? (0.2 + level * 0.8) * ripple : 0.14),
          );

          return AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            width: 3.5,
            height: barHeight,
            decoration: BoxDecoration(
              color: isActive ? activeColor : idleColor,
              borderRadius: BorderRadius.circular(4),
            ),
          );
        }),
      ),
    );
  }
}
