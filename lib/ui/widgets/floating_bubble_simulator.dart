import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../../domain/language_pack.dart';
import '../../domain/tinyasr_catalog.dart';
import '../theme/studio_theme.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/overlay_vm.dart';
import '../view_models/packs_vm.dart';
import '../view_models/settings_vm.dart';
import 'studio_components.dart';
import 'waveform_visualizer.dart';

/// Draggable Web/Desktop preview puck styled to match the Android overlay
/// (matte obsidian + Signal Vermilion tally dot).
class FloatingBubbleSimulator extends ConsumerStatefulWidget {
  const FloatingBubbleSimulator({super.key});

  @override
  ConsumerState<FloatingBubbleSimulator> createState() =>
      _FloatingBubbleSimulatorState();
}

class _FloatingBubbleSimulatorState
    extends ConsumerState<FloatingBubbleSimulator> {
  static const double _pillWidth = 220;
  static const double _pillMinHeight = 160;
  static const double _margin = 14;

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

    final s = context.studio;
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
                    s: s,
                    lang: lang,
                    isListening: isListening,
                    audioLevel: audioLevel,
                    injectedPreview: injectedPreview,
                  )
                : _buildBubbleButton(
                    s: s,
                    size: config.sizeDp,
                    isListening: isListening,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildBubbleButton({
    required StudioPalette s,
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
          color: isListening ? s.vermilion : StudioPalette.dark.canvas,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.2),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.24),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Icon(
          isListening ? Icons.stop_rounded : Icons.mic_rounded,
          color: Colors.white,
          size: size * 0.44,
        ),
      ),
    );
  }

  Widget _buildExpandedPill(
    BuildContext context, {
    required StudioPalette s,
    required SupportedLanguage lang,
    required bool isListening,
    required double audioLevel,
    required String injectedPreview,
  }) {
    return Container(
      width: _pillWidth,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: s.scopeBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isListening ? s.vermilion : const Color(0xFF2E2E2A),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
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
              TallyDot(color: isListening ? s.vermilion : s.sage, size: 6),
              const SizedBox(width: 6),
              Text(
                lang.code.toUpperCase(),
                style: StudioTheme.monoStyle.copyWith(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 16,
                color: const Color(0xFF9A968C),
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
            height: 26,
            color: isListening ? s.vermilion : Colors.white,
          ),
          if (injectedPreview.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              injectedPreview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: isListening ? s.vermilion : Colors.white,
                    foregroundColor: isListening ? Colors.white : s.scopeBg,
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => ref
                      .read(dictationVmProvider.notifier)
                      .toggle(injectIntoTarget: true),
                  child: Text(
                    isListening ? 'STOP' : 'SPEAK',
                    style: StudioTheme.monoStyle.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                visualDensity: VisualDensity.compact,
                color: const Color(0xFF9A968C),
                onPressed: () => ref
                    .read(overlayVmProvider.notifier)
                    .setSimulatorVisible(false),
                icon: const Icon(Icons.close_rounded, size: 17),
                tooltip: 'Hide',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
