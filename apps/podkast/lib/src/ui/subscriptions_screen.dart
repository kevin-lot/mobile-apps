import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/messages.dart';

import '../library/library_order.dart';
import '../library/opml.dart';
import '../library/picked_file.dart';
import '../library/subscriptions_transfer.dart';
import '../models/podcast.dart';
import '../providers/services.dart';
import 'actions_page.dart';
import 'formatting.dart';
import 'podcast_choice_page.dart';
import 'share_podcasts_screen.dart';
import 'shared_podcasts_screen.dart';

/// The import and the export of podcasts, with a link or a file:
/// design/podkast/feature/subscriptions-transfer.md.
class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const SubscriptionsScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) => ActionsPage(
    sections: [
      ActionSection(
        actions: [
          PageAction(
            icon: Icons.content_paste,
            label: 'Paste the link',
            onPressed: () => _paste(context),
          ),
          PageAction(
            icon: Icons.checklist,
            label: 'Choose podcasts',
            main: true,
            onPressed: () => _share(context, ref),
          ),
        ],
        text:
            'Share podcasts with a friend who has Podkast. The link has the '
            'podcasts that you choose, and nothing else.',
        title: 'With a link',
      ),
      ActionSection(
        actions: [
          PageAction(
            icon: Icons.file_open_outlined,
            label: 'Choose a file',
            onPressed: () => _import(context, ref),
          ),
          PageAction(
            icon: Icons.upload_file,
            label: 'Export',
            onPressed: () => _chooseExport(context, ref),
          ),
        ],
        text:
            'An OPML file is a list of podcasts that any podcast app can read. '
            'Use it to change apps. An import adds podcasts and removes none. '
            'An export goes in the Download folder.',
        title: 'With a file',
      ),
    ],
    title: 'Import and export',
  );
}

/// The user chooses the podcasts of the file.
void _chooseExport(BuildContext context, WidgetRef ref) {
  final subscribed = ref.read(subscriptionsProvider).podcasts;
  if (subscribed.isEmpty) {
    ScaffoldMessenger.of(context).say('No subscriptions to export.');
    return;
  }
  final exportFolder = ref.read(exportFolderProvider);
  final podcasts = inLibraryOrder(
    subscribed,
    ref.read(libraryOrderProvider).positions,
  );
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => PodcastChoicePage(
        icon: Icons.upload_file,
        label: (_) => 'Export now',
        onAction: (chosen) => _export(context, chosen, exportFolder),
        podcasts: podcasts,
        title: 'Export podcasts',
      ),
    ),
  );
}

Future<void> _export(
  BuildContext context,
  List<Podcast> podcasts,
  ExportFolder exportFolder,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final folder = await exportFolder();
  messenger.sayNow(switch (await exportSubscriptions(podcasts, folder)) {
    Err(failure: ExportNotWritten(:final cause)) => 'Export failed: $cause',
    Ok(value: final file) =>
      '${formatPodcastCount(podcasts.length)} exported to '
          '${savedAt(folder, file)}.',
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
      'Already subscribed to all ${formatPodcastCount(already)}.',
    Ok(value: ImportCount(:final added, already: 0)) =>
      '${formatPodcastCount(added)} added.',
    Ok(value: ImportCount(:final added, :final already)) =>
      '${formatPodcastCount(added)} added, $already already subscribed.',
  });
}

Future<void> _paste(BuildContext context) async {
  final copied = await Clipboard.getData(Clipboard.kTextPlain);
  if (context.mounted) openShareLink(context, copied?.text ?? '');
}

void _share(BuildContext context, WidgetRef ref) {
  if (ref.read(subscriptionsProvider).podcasts.isEmpty) {
    ScaffoldMessenger.of(context).say('No subscriptions to share.');
    return;
  }
  Navigator.of(context).push(SharePodcastsScreen.route());
}
