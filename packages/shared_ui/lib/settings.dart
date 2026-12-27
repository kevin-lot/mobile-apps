/// The frame of the settings of each app.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_app/app_version.dart';

import 'layout.dart';
import 'section_heading.dart';
import 'texts.dart';

/// The page of the settings: [children], then the name and the version of
/// the app.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.app, required this.children});

  /// The name of the app.
  final String app;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.sharedTexts.settings)),
    body: SingleChildScrollView(
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: .stretch,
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
      ),
    ),
  );
}

/// Where the data of the app comes from: [lines], each with what the app takes
/// from a service and its site. Some licences ask for this text.
class SourcesSection extends StatelessWidget {
  const SourcesSection(this.lines, {super.key});

  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      SectionHeading(context.sharedTexts.sources),
      ListTile(
        leading: const Icon(Icons.info_outline),
        // As the second line of the other settings.
        title: Text(
          lines.join('\n'),
          style: TextTheme.of(context).bodyMedium
              ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
        ),
        titleAlignment: .top,
      ),
    ],
  );
}
