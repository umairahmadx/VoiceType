import 'package:material_ui/material_ui.dart';

import '../theme/studio_theme.dart';

/// Top editorial header bar (`02 / VOICE LAB`).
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
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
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
          ?trailing,
        ],
      ),
    );
  }
}

/// Crisp status dot (Signal Vermilion live, Studio Sage ready).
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
          BoxShadow(color: color.withValues(alpha: 0.42), blurRadius: 6),
        ],
      ),
    );
  }
}

/// Compact uppercase monospace group heading used above Card groups.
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
              letterSpacing: 0.9,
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

/// Tactile circular record shutter built on predefined `Material` + `InkWell`
/// for proper semantics, accessibility focus, and ink ripple support.
class StudioShutterButton extends StatelessWidget {
  const StudioShutterButton({
    required this.isRecording,
    required this.onTap,
    this.size = 76,
    super.key,
  });

  final bool isRecording;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Semantics(
      button: true,
      label: isRecording ? 'Stop recording' : 'Start recording',
      child: Material(
        color: s.surface,
        shape: CircleBorder(
          side: BorderSide(
            color: isRecording ? s.vermilion : s.hairline,
            width: isRecording ? 2 : 1.5,
          ),
        ),
        elevation: isRecording ? 6 : 1,
        shadowColor: (isRecording ? s.vermilion : s.ink).withValues(alpha: 0.2),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: s.vermilion,
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    child: isRecording
                        ? Container(
                            key: const ValueKey('stop'),
                            width: size * 0.27,
                            height: size * 0.27,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          )
                        : Icon(
                            Icons.mic_rounded,
                            key: const ValueKey('mic'),
                            color: Colors.white,
                            size: size * 0.38,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
