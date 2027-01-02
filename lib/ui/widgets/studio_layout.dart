import 'package:material_ui/material_ui.dart';

import '../theme/studio_theme.dart';

/// Centers each phone layout inside the free space beside a tablet rail.
class StudioPage extends StatelessWidget {
  const StudioPage({required this.child, this.width = 620, super.key});
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {this.trailing, this.brand = false, super.key});
  final String title;
  final Widget? trailing;
  final bool brand;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 14, 10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            if (brand) ...[
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (final h in [9.0, 21.0, 29.0, 16.0, 8.0])
                      Container(
                        height: h,
                        width: 4,
                        margin: const EdgeInsets.only(right: 2.3),
                        decoration: BoxDecoration(
                          color: s.vermilion,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
            ],
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: brand ? 24 : 29,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.05,
                    height: 1.16,
                  ),
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {this.action, super.key});
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      3,
      action == null ? 20 : 7,
      0,
      action == null ? 10 : 3,
    ),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                letterSpacing: -0.15,
                color: context.studio.muted,
              ),
            ),
          ),
        ),
        ?action,
      ],
    ),
  );
}

/// A single surface groups related actions. Rows grow with translated text.
class RowGroup extends StatelessWidget {
  const RowGroup(this.rows, {this.indent = 52, super.key});
  final List<Widget> rows;
  final double indent;
  @override
  Widget build(BuildContext context) => Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i != 0) Divider(indent: indent, endIndent: 16),
          rows[i],
        ],
      ],
    ),
  );
}

class OptionRow extends StatelessWidget {
  const OptionRow(
    this.icon,
    this.title, {
    this.subtitle,
    this.accessory,
    this.onTap,
    this.value,
    this.onToggle,
    super.key,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? accessory;
  final VoidCallback? onTap;
  final bool? value;
  final ValueChanged<bool>? onToggle;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    final toggle = onToggle;
    final checked = value;
    final onPressed = checked == null
        ? onTap
        : toggle == null
        ? null
        : () => toggle(!checked);
    return MergeSemantics(
      child: Semantics(
        toggled: checked,
        button: checked == null && onPressed != null,
        enabled: onPressed != null,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: subtitle == null ? 46 : 58,
              ),
              child: Row(
                children: [
                  Icon(icon, color: s.muted, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: s.ink,
                            fontSize: 16,
                            height: 1.24,
                            letterSpacing: -0.22,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (subtitle case final sub?) ...[
                          const SizedBox(height: 3),
                          Text(
                            sub,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (checked != null)
                    ExcludeSemantics(
                      child: Transform.scale(
                        scale: .86,
                        child: Switch(value: checked, onChanged: toggle),
                      ),
                    )
                  else ...[
                    ?accessory,
                    if (onTap != null)
                      Icon(
                        Icons.chevron_right_rounded,
                        color: s.muted,
                        size: 21,
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<T?> showStudioSheet<T>(
  BuildContext context,
  String title,
  Widget child,
) {
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 620),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              child,
            ],
          ),
        ),
      ),
    ),
  );
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(
                foregroundColor: context.studio.vermilion,
              ),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}
