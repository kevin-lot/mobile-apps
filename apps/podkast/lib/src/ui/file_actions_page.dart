import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/section_heading.dart';

/// An action of a [FileActionsPage]: its section, and what it does.
class FileAction {
  const FileAction({
    required this.button,
    required this.icon,
    required this.onPressed,
    required this.text,
    required this.title,
  });

  final String button;
  final IconData icon;
  final VoidCallback onPressed;
  final String text;
  final String title;
}

/// A page of the settings for a file that Podkast writes and reads: what it is
/// for and what it has, then its two actions.
class FileActionsPage extends StatelessWidget {
  const FileActionsPage({
    super.key,
    required this.fileName,
    required this.first,
    required this.inFile,
    required this.notInFile,
    required this.purpose,
    required this.second,
    required this.title,
  });

  /// In a sentence: "backup" gives "In the backup".
  final String fileName;

  /// Its button is the stronger one.
  final FileAction first;

  final String inFile;
  final String notInFile;
  final String purpose;
  final FileAction second;
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SingleChildScrollView(
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            _Explanation(purpose),
            ListTile(
              leading: const Icon(Icons.check),
              subtitle: Text(inFile),
              title: Text('In the $fileName'),
            ),
            ListTile(
              leading: const Icon(Icons.close),
              subtitle: Text(notInFile),
              title: Text('Not in the $fileName'),
            ),
            SectionHeading(first.title),
            _Explanation(first.text),
            _AtRight(
              child: FilledButton.tonalIcon(
                icon: Icon(first.icon),
                label: Text(first.button),
                onPressed: first.onPressed,
              ),
            ),
            SectionHeading(second.title),
            _Explanation(second.text),
            _AtRight(
              child: OutlinedButton.icon(
                icon: Icon(second.icon),
                label: Text(second.button),
                onPressed: second.onPressed,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The button of a section, at the right under its text.
class _AtRight extends StatelessWidget {
  const _AtRight({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .fromLTRB(screenMargin, 4, screenMargin, 8),
    child: Align(alignment: .centerRight, child: child),
  );
}

class _Explanation extends StatelessWidget {
  const _Explanation(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .symmetric(horizontal: screenMargin, vertical: 8),
    child: Text(
      text,
      style: TextTheme.of(context).bodyMedium
          ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
    ),
  );
}
