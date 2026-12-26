import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/messages.dart';

import '../library/opml.dart';
import '../library/picked_file.dart';
import '../library/subscriptions_transfer.dart';
import '../providers/services.dart';
import 'file_actions_page.dart';
import 'formatting.dart';

/// What an OPML file is for, then the import and the export:
/// design/podkast/feature/subscriptions-transfer.md.
class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const SubscriptionsScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) => FileActionsPage(
    fileName: 'file',
    first: FileAction(
      button: 'Choose a file',
      icon: Icons.file_open_outlined,
      onPressed: () => _import(context, ref),
      text:
          'Choose an OPML file from another app. Its podcasts are added to '
          'yours: nothing is removed.',
      title: 'Import',
    ),
    inFile: 'The podcasts that you subscribe to, in your order',
    notInFile:
        'Audio files, progress, queue and settings. Backup and restore keeps '
        'the last three.',
    purpose:
        'An OPML file is a list of podcasts that any podcast app can read. Use '
        'it to change apps, or to share your list.',
    second: FileAction(
      button: 'Export now',
      icon: Icons.upload_file,
      onPressed: () => _export(context, ref),
      text:
          'Podkast writes the file in the Download folder. Open it in the '
          'other app.',
      title: 'Export',
    ),
    title: 'Import and export',
  );
}

Future<void> _export(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final libraryOrder = ref.read(libraryOrderProvider);
  final subscriptions = ref.read(subscriptionsProvider);
  final count = subscriptions.podcasts.length;
  if (count == 0) {
    messenger.say('No subscriptions to export.');
    return;
  }
  final folder = await ref.read(exportFolderProvider)();
  final export = await exportSubscriptions(
    subscriptions,
    folder,
    positions: libraryOrder.positions,
  );
  messenger.say(switch (export) {
    Err(failure: ExportNotWritten(:final cause)) => 'Export failed: $cause',
    Ok(value: final file) =>
      '${_podcasts(count)} exported to ${savedAt(folder, file)}.',
  });
}

Future<void> _import(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final feeds = ref.read(feedsProvider);
  final subscriptions = ref.read(subscriptionsProvider);
  final String? opml;
  switch (await ref.read(textFilePickerProvider)()) {
    case Err(failure: PickedFileNotRead(:final cause)):
      messenger.say('Can’t read it: $cause');
      return;
    case Ok(:final value):
      opml = value;
  }
  if (opml == null) return;
  messenger.say(switch (await importSubscriptions(opml, subscriptions, feeds)) {
    Err(failure: NotOpml()) => 'Not an OPML file.',
    Ok(value: ImportCount(added: 0, already: 0)) => 'No podcasts in this file.',
    Ok(value: ImportCount(added: 0, :final already)) =>
      'Already subscribed to all ${_podcasts(already)}.',
    Ok(value: ImportCount(:final added, already: 0)) =>
      '${_podcasts(added)} added.',
    Ok(value: ImportCount(:final added, :final already)) =>
      '${_podcasts(added)} added, $already already subscribed.',
  });
}

String _podcasts(int n) => n == 1 ? '1 podcast' : '$n podcasts';
