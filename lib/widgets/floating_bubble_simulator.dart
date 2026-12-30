import 'package:material_ui/material_ui.dart';

import '../models/app_state.dart';
import 'waveform_visualizer.dart';

/// Draggable in-app simulation of the Android floating Extension Flow Button.
/// Lets users test tap-to-speak and live text injection on any platform.
class FloatingBubbleSimulator extends StatefulWidget {
  const FloatingBubbleSimulator({super.key, required this.controller});

  final AppController controller;

  @override
  State<FloatingBubbleSimulator> createState() =>
      _FloatingBubbleSimulatorState();
}

class _FloatingBubbleSimulatorState extends State<FloatingBubbleSimulator> {
  Offset? _position;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (!c.showInAppBubbleSimulator) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final screen = MediaQuery.sizeOf(context);
    final bubbleSize = c.bubbleSizeDp;
    final defaultPos = Offset(
      screen.width - bubbleSize - 20,
      screen.height * 0.56,
    );
    final pos = _position ?? defaultPos;

    return Positioned(
      left: pos.dx.clamp(10.0, (screen.width - bubbleSize - 10).clamp(10.0, 2000)),
      top: pos.dy.clamp(60.0, (screen.height - 180).clamp(60.0, 2000)),
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _position = Offset(
              pos.dx + details.delta.dx,
              pos.dy + details.delta.dy,
            );
          });
        },
        onPanEnd: (_) {
          if (!c.bubbleSnapToEdge) return;
          setState(() {
            final snapLeft = pos.dx + bubbleSize / 2 < screen.width / 2;
            _position = Offset(
              snapLeft ? 14 : screen.width - bubbleSize - 14,
              pos.dy,
            );
          });
        },
        child: Material(
          color: Colors.transparent,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: c.bubbleOpacity,
            child: _expanded
                ? _buildExpandedPill(context, c, scheme)
                : _buildBubbleButton(c, scheme, bubbleSize),
          ),
        ),
      ),
    );
  }

  Widget _buildBubbleButton(
    AppController c,
    ColorScheme scheme,
    double size,
  ) {
    final recording = c.isListening;
    return InkWell(
      onTap: () {
        setState(() => _expanded = true);
        if (!c.isListening) {
          c.startDictation(injectIntoPreview: true);
        }
      },
      borderRadius: BorderRadius.circular(size),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: recording
                ? [const Color(0xFFE11D48), const Color(0xFFBE123C)]
                : [scheme.primary, const Color(0xFF0F766E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.7),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: (recording ? const Color(0xFFE11D48) : scheme.primary)
                  .withValues(alpha: 0.42),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Icon(
          recording ? Icons.graphic_eq_rounded : Icons.mic_rounded,
          color: Colors.white,
          size: size * 0.48,
        ),
      ),
    );
  }

  Widget _buildExpandedPill(
    BuildContext context,
    AppController c,
    ColorScheme scheme,
  ) {
    final lang = c.activeLanguage;
    return Container(
      width: 224,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  lang.code.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  c.isListening ? 'Listening offline...' : 'Ready to type',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                onPressed: () {
                  setState(() => _expanded = false);
                },
                icon: const Icon(Icons.close_fullscreen_rounded),
                tooltip: 'Collapse',
              ),
            ],
          ),
          const SizedBox(height: 6),
          WaveformVisualizer(
            level: c.audioLevel,
            isActive: c.isListening,
            barCount: 16,
            height: 28,
            color: c.isListening ? const Color(0xFFE11D48) : scheme.primary,
          ),
          if (c.lastInjectedPreview.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              c.lastInjectedPreview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: c.isListening
                        ? const Color(0xFFE11D48).withValues(alpha: 0.16)
                        : scheme.primaryContainer,
                  ),
                  onPressed: () => c.toggleDictation(injectIntoPreview: true),
                  icon: Icon(
                    c.isListening ? Icons.stop_rounded : Icons.mic_rounded,
                    size: 16,
                  ),
                  label: Text(c.isListening ? 'Stop' : 'Speak'),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                visualDensity: VisualDensity.compact,
                onPressed: () => c.setInAppBubbleSimulator(false),
                icon: const Icon(Icons.visibility_off_rounded, size: 16),
                tooltip: 'Hide bubble',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
