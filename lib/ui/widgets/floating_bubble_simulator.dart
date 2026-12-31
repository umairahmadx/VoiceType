import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../../domain/language_pack.dart';
import '../../domain/tinyasr_catalog.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/overlay_vm.dart';
import '../view_models/packs_vm.dart';
import '../view_models/settings_vm.dart';
import 'waveform_visualizer.dart';

/// Draggable in-app simulation of the Android floating Extension Flow Button.
///
/// Properly clamps BOTH collapsed bubble and expanded 224px pill within the
/// real viewport size on rotation/resize (no hardcoded 2000px cap).
class FloatingBubbleSimulator extends ConsumerStatefulWidget {
  const FloatingBubbleSimulator({super.key});

  @override
  ConsumerState<FloatingBubbleSimulator> createState() =>
      _FloatingBubbleSimulatorState();
}

class _FloatingBubbleSimulatorState
    extends ConsumerState<FloatingBubbleSimulator> {
  static const double _pillWidth = 224;
  static const double _pillMinHeight = 168;
  static const double _margin = 12;

  Offset? _position;
  bool _expanded = false;

  Offset _clampPosition(
    Offset candidate, {
    required Size screen,
    required double widgetWidth,
    required double widgetHeight,
  }) {
    final maxX = max(_margin, screen.width - widgetWidth - _margin);
    final maxY = max(60.0, screen.height - widgetHeight - 24.0);
    return Offset(
      candidate.dx.clamp(_margin, maxX),
      candidate.dy.clamp(60.0, maxY),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overlay = ref.watch(overlayVmProvider);
    if (overlay.mode != OverlayMode.simulator) {
      return const SizedBox.shrink();
    }

    final config = ref.watch(settingsVmProvider.select((s) => s.overlay));
    final langCode =
        ref.watch(packsVmProvider.select((s) => s.activeLanguageCode));
    final lang = TinyAsrCatalog.languageByCode(langCode);
    final isListening =
        ref.watch(dictationVmProvider.select((s) => s.isListening));
    final audioLevel =
        ref.watch(dictationVmProvider.select((s) => s.audioLevel));
    final injectedPreview =
        ref.watch(dictationVmProvider.select((s) => s.injectedPreviewText));

    final scheme = Theme.of(context).colorScheme;
    final screen = MediaQuery.sizeOf(context);
    final widgetWidth = _expanded ? _pillWidth : config.sizeDp;
    final widgetHeight = _expanded ? _pillMinHeight : config.sizeDp;

    final initialPos = Offset(
      screen.width - widgetWidth - _margin,
      screen.height * 0.56,
    );
    final pos = _clampPosition(
      _position ?? initialPos,
      screen: screen,
      widgetWidth: widgetWidth,
      widgetHeight: widgetHeight,
    );

    return Positioned(
      left: pos.dx,
      top: pos.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _position = _clampPosition(
              pos + details.delta,
              screen: screen,
              widgetWidth: widgetWidth,
              widgetHeight: widgetHeight,
            );
          });
        },
        onPanEnd: (_) {
          if (!config.snapToEdge) return;
          setState(() {
            final snapLeft = pos.dx + widgetWidth / 2 < screen.width / 2;
            _position = _clampPosition(
              Offset(
                snapLeft ? _margin : screen.width - widgetWidth - _margin,
                pos.dy,
              ),
              screen: screen,
              widgetWidth: widgetWidth,
              widgetHeight: widgetHeight,
            );
          });
        },
        child: Material(
          color: Colors.transparent,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: config.opacity,
            child: _expanded
                ? _buildExpandedPill(
                    context,
                    scheme: scheme,
                    lang: lang,
                    isListening: isListening,
                    audioLevel: audioLevel,
                    injectedPreview: injectedPreview,
                  )
                : _buildBubbleButton(
                    scheme: scheme,
                    size: config.sizeDp,
                    isListening: isListening,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildBubbleButton({
    required ColorScheme scheme,
    required double size,
    required bool isListening,
  }) {
    return InkWell(
      onTap: () {
        setState(() => _expanded = true);
        if (!isListening) {
          ref.read(dictationVmProvider.notifier).start(injectIntoTarget: true);
        }
      },
      borderRadius: BorderRadius.circular(size),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: isListening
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
              color: (isListening ? const Color(0xFFE11D48) : scheme.primary)
                  .withValues(alpha: 0.42),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Icon(
          isListening ? Icons.graphic_eq_rounded : Icons.mic_rounded,
          color: Colors.white,
          size: size * 0.48,
        ),
      ),
    );
  }

  Widget _buildExpandedPill(
    BuildContext context, {
    required ColorScheme scheme,
    required SupportedLanguage lang,
    required bool isListening,
    required double audioLevel,
    required String injectedPreview,
  }) {
    final code = lang.code;
    final isRtl = lang.isRtl;
    return Container(
      width: _pillWidth,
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
                  code.toUpperCase(),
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
                  isListening ? 'Listening offline...' : 'Ready to type',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                onPressed: () => setState(() => _expanded = false),
                icon: const Icon(Icons.close_fullscreen_rounded),
                tooltip: 'Collapse',
              ),
            ],
          ),
          const SizedBox(height: 6),
          WaveformVisualizer(
            level: audioLevel,
            isActive: isListening,
            barCount: 16,
            height: 28,
            color: isListening ? const Color(0xFFE11D48) : scheme.primary,
          ),
          if (injectedPreview.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              injectedPreview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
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
                    backgroundColor: isListening
                        ? const Color(0xFFE11D48).withValues(alpha: 0.16)
                        : scheme.primaryContainer,
                  ),
                  onPressed: () => ref
                      .read(dictationVmProvider.notifier)
                      .toggle(injectIntoTarget: true),
                  icon: Icon(
                    isListening ? Icons.stop_rounded : Icons.mic_rounded,
                    size: 16,
                  ),
                  label: Text(isListening ? 'Stop' : 'Speak'),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                visualDensity: VisualDensity.compact,
                onPressed: () =>
                    ref.read(overlayVmProvider.notifier).setSimulatorVisible(false),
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
