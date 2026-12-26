import 'package:material_ui/material_ui.dart';

/// A screen title with a muted count after it: "Podcasts  12".
class CountedTitle extends StatelessWidget {
  const CountedTitle({
    super.key,
    required this.count,
    required this.title,
    this.style,
    this.tooltip,
  });

  /// Hidden while unknown (e.g. before the first scan).
  final int? count;

  final TextStyle? style;
  final String title;

  /// Says what [count] counts.
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final row = Row(
      mainAxisSize: .min,
      children: [
        // A long title (a folder path) shortens; the count stays visible.
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          Text(
            '$count',
            style: style?.copyWith(color: muted, fontWeight: FontWeight.normal),
          ),
        ],
      ],
    );
    final tooltip = this.tooltip;
    if (tooltip == null || count == null) return row;
    return Tooltip(message: tooltip, child: row);
  }
}

/// The line between rows of episode lists.
class ListDivider extends StatelessWidget {
  const ListDivider({super.key});

  @override
  Widget build(BuildContext context) => const Divider(height: 1);
}
