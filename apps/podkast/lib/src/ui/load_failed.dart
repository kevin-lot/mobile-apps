import 'package:material_ui/material_ui.dart';

/// In place of the episodes that could not be read: a new try.
class LoadFailed extends StatelessWidget {
  const LoadFailed({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: .min,
    children: [
      const Text('Could not load episodes.'),
      const SizedBox(height: 16),
      FilledButton.tonal(onPressed: onRetry, child: const Text('Retry')),
    ],
  );
}
