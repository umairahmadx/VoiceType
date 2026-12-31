import 'package:material_ui/material_ui.dart';

import '../theme/studio_theme.dart';

/// Top editorial header bar (`02 / VOICE LAB`) with hairline separator and
/// optional right-aligned status widget.
class StudioHeaderBar extends StatelessWidget {
  const StudioHeaderBar({
    required this.indexLabel,
    required this.title,
    this.trailing,
    super.key,
  });

  final String indexLabel;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
      decoration: BoxDecoration(
        color: s.canvas,
        border: Border(bottom: BorderSide(color: s.hairline)),
      ),
      child: Row(
        children: [
          Text(
            indexLabel,
            style: StudioTheme.monoStyle.copyWith(
              color: s.muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          Text(
            '  /  ',
            style: StudioTheme.monoStyle.copyWith(
              color: s.hairline,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          Expanded(
            child: Text(
              title.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: StudioTheme.monoStyle.copyWith(
                color: s.ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Crisp small dot indicator (Signal Vermilion when live, Studio Sage when ready).
class TallyDot extends StatelessWidget {
  const TallyDot({
    required this.color,
    this.size = 7,
    super.key,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.45),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}

/// Flat hairline-bordered container replacing heavy drop-shadow Material Cards.
class StudioPanel extends StatelessWidget {
  const StudioPanel({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.borderRadius = 12,
    this.color,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Material(
      color: color ?? s.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        side: BorderSide(color: borderColor ?? s.hairline),
      ),
      child: padding == EdgeInsets.zero
          ? child
          : Padding(padding: padding, child: child),
    );
  }
}

/// Small uppercase monospace group heading used above grouped panels.
class StudioGroupLabel extends StatelessWidget {
  const StudioGroupLabel({
    required this.text,
    this.trailing,
    super.key,
  });

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
      child: Row(
        children: [
          Text(
            text.toUpperCase(),
            style: StudioTheme.monoStyle.copyWith(
              color: s.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          if (trailing != null) ...[
            const Spacer(),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Tactile industrial circular shutter button (mic idle / vermilion square live).
class StudioShutterButton extends StatelessWidget {
  const StudioShutterButton({
    required this.isRecording,
    required this.onTap,
    this.enabled = true,
    this.size = 76,
    super.key,
  });

  final bool isRecording;
  final VoidCallback onTap;
  final bool enabled;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    final fillColor = enabled
        ? (isRecording ? s.vermilion : s.vermilion)
        : s.surfaceSubtle;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: size,
        height: size,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: s.surface,
          border: Border.all(
            color: enabled
                ? (isRecording ? s.vermilion : s.hairline)
                : s.hairline,
            width: isRecording ? 2 : 1.5,
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: (isRecording ? s.vermilion : s.ink)
                        .withValues(alpha: isRecording ? 0.22 : 0.06),
                    blurRadius: isRecording ? 22 : 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fillColor,
          ),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: isRecording ? size * 0.28 : size * 0.34,
              height: isRecording ? size * 0.28 : size * 0.34,
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(isRecording ? 4 : 999),
              ),
              child: isRecording
                  ? Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    )
                  : Icon(
                      Icons.mic_rounded,
                      color: enabled ? Colors.white : s.muted,
                      size: size * 0.36,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Crisp floating bottom pill navigation (`[ LAB ]  [ PACKS ]  [ SETTINGS ]`).
class StudioFloatingNav extends StatelessWidget {
  const StudioFloatingNav({
    required this.selectedIndex,
    required this.onSelect,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  static const _labels = ['Lab', 'Languages', 'Settings'];
  static const _icons = [
    Icons.graphic_eq_rounded,
    Icons.translate_rounded,
    Icons.tune_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Center(
          heightFactor: 1,
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: s.surface.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: s.hairline),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < _labels.length; i++)
                  _NavPillItem(
                    icon: _icons[i],
                    label: _labels[i],
                    selected: selectedIndex == i,
                    onTap: () => onSelect(i),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? s.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? s.surface : s.muted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.1,
                color: selected ? s.surface : s.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tactile flat segmented control that expands cleanly and never clips text.
class StudioSegmentedControl<T> extends StatelessWidget {
  const StudioSegmentedControl({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<(T value, String label)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: s.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: s.hairline),
      ),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(value),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == selected ? s.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                    border: value == selected
                        ? Border.all(color: s.hairline)
                        : null,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: StudioTheme.monoStyle.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: value == selected ? s.ink : s.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
