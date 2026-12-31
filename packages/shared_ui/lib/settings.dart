/// The frame of the settings of each app.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_app/app_version.dart';

import 'section_heading.dart';
import 'texts.dart';

/// The page of the settings: [children], then the version of the app and where
/// its data comes from.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.app,
    required this.children,
    required this.sources,
  });

  /// The name of the app.
  final String app;

  final List<Widget> children;

  /// What the app takes from each service, and its site. Some licences ask for
  /// this text.
  final List<String> sources;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.sharedTexts.settings,
        ),
      ),
      body: SingleChildScrollView(
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              ...children,
              SectionHeading(context.sharedTexts.sectionOther),
              ListTile(
                leading: const Icon(Icons.info_outline),
                subtitle: Text('$app $appVersion'),
                title: Text(context.sharedTexts.version),
              ),
              ListTile(
                leading: const Icon(Icons.public),
                subtitle: Text(sources.join('\n')),
                title: Text(context.sharedTexts.sources),
                // The text is long: the icon stays beside the title.
                titleAlignment: .top,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
