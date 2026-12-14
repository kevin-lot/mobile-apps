/// The frame of the settings of each app.
library;

import 'package:material_ui/material_ui.dart';

import 'app_version.dart';
import 'layout.dart';

/// The page of the settings: [children], then the name and the version of
/// the app.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.app, required this.children});

  /// The name of the app.
  final String app;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(
      children: [
        ...children,
        Padding(
          padding: const .all(screenMargin),
          child: Text(
            '$app $appVersion',
            style: TextTheme.of(context).bodySmall,
          ),
        ),
      ],
    ),
  );
}

/// The title of a group of settings.
class SettingsSection extends StatelessWidget {
  const SettingsSection(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .fromLTRB(screenMargin, 16, screenMargin, 4),
    child: Text(
      title,
      style: TextTheme.of(context).titleSmall
          ?.copyWith(color: ColorScheme.of(context).primary),
    ),
  );
}

/// Where the data of the app comes from: [lines], each with what the app takes
/// from a service and its site. Some licences ask for this text.
class SourcesTile extends StatelessWidget {
  const SourcesTile(this.lines, {super.key});

  final List<String> lines;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.info_outline),
    subtitle: Text(lines.join('\n')),
    title: const Text('Sources'),
  );
}
