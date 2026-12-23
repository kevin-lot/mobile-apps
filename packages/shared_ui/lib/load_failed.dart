import 'package:material_ui/material_ui.dart';

/// In place of data that could not be read: a new try.
class LoadFailed extends StatelessWidget {
  const LoadFailed({super.key, required this.onRetry, required this.text});

  final VoidCallback onRetry;

  /// What the app could not load.
  final String text;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: .min,
    children: [
      Text(text),
      const SizedBox(height: 16),
      FilledButton.tonal(onPressed: onRetry, child: const Text('Retry')),
    ],
  );
}
