import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/messages.dart';
import 'package:shared_ui/page_section.dart';

import '../library/library_order.dart';
import '../library/opml.dart';
import '../library/picked_file.dart';
import '../library/subscriptions_transfer.dart';
import '../models/podcast.dart';
import '../providers/services.dart';
import 'formatting.dart';
import 'podcast_choice_page.dart';
import 'share_podcasts_screen.dart';
import 'shared_podcasts_screen.dart';
import 'texts.dart';

/// The import and the export of podcasts, with a link or a file:
/// design/podkast/feature/subscriptions-transfer.md.
class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const SubscriptionsScreen());
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    return SectionPage(
      title: context.texts.importAndExport,
      children: [
        PageSection(
          text: context.texts.withLinkText,
          title: context.texts.withLink,
          children: [
            SectionButton(
              icon: Icons.checklist,
              label: context.texts.choosePodcasts,
              main: true,
              onPressed: () => _share(context, ref),
            ),
            SectionButton(
              icon: Icons.content_paste,
              label: context.texts.pasteLink,
              onPressed: () => _paste(context),
            ),
          ],
        ),
        PageSection(
          text: context.texts.withFileText,
          title: context.texts.withFile,
          children: [
            SectionButton(
              icon: Icons.file_open_outlined,
              label: context.texts.chooseAFile,
              onPressed: () => _import(context, ref),
            ),
            SectionButton(
              icon: Icons.upload_file,
              label: context.texts.export,
              onPressed: () => _chooseExport(context, ref),
            ),
          ],
        ),
      ],
    );
  }
}

/// The user chooses the podcasts of the file.
void _chooseExport(
  BuildContext context,
  WidgetRef ref,
) {
  final subscribed = ref.read(subscriptionsProvider).podcasts;
  if (subscribed.isEmpty) {
    ScaffoldMessenger.of(context).say(context.texts.noSubscriptionsToExport);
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
        label: (_) => context.texts.exportNow,
        onAction: (chosen) => _export(context, chosen, exportFolder),
        podcasts: podcasts,
        title: context.texts.exportPodcasts,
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
  final texts = context.texts;
  final folder = await exportFolder();
  messenger.sayNow(switch (await exportSubscriptions(podcasts, folder)) {
    Err(failure: ExportNotWritten(:final cause)) => texts.exportFailed(cause: cause),
    Ok(value: final file) => texts.exported(
      count: podcasts.length,
      file: savedAt(folder, file),
    ),
  });
}

Future<void> _import(
  BuildContext context,
  WidgetRef ref,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final texts = context.texts;
  final feeds = ref.read(feedsProvider);
  final subscriptions = ref.read(subscriptionsProvider);
  final String? opml;
  switch (await ref.read(textFilePickerProvider)()) {
    case Err(failure: PickedFileNotRead(:final cause)):
      messenger.say(texts.fileNotRead(cause: cause));
      return;
    case Ok(:final value):
      opml = value;
  }
  if (opml == null) return;
  messenger.say(switch (await importSubscriptions(
    feeds: feeds,
    opml: opml,
    subscriptions: subscriptions,
  )) {
    Err(failure: NotOpml()) => texts.notOpml,
    Ok(value: ImportCount(added: 0, already: 0)) => texts.noPodcastsInFile,
    Ok(value: ImportCount(added: 0, :final already)) => texts.alreadySubscribed(count: already),
    Ok(value: ImportCount(:final added, already: 0)) => texts.podcastsAdded(count: added),
    Ok(value: ImportCount(:final added, :final already)) => texts.podcastsAddedAndKnown(count: added, known: already),
  });
}

Future<void> _paste(BuildContext context) async {
  final copied = await Clipboard.getData(Clipboard.kTextPlain);
  if (context.mounted) openShareLink(context, copied?.text ?? '');
}

void _share(
  BuildContext context,
  WidgetRef ref,
) {
  if (ref.read(subscriptionsProvider).podcasts.isEmpty) {
    ScaffoldMessenger.of(context).say(context.texts.noSubscriptionsToShare);
    return;
  }
  Navigator.of(context).push(SharePodcastsScreen.route());
}
