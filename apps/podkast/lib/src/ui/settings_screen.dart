/// The settings: the logo of the first screen opens them.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/app_flavor.dart';
import 'package:shared_ui/choice_tile.dart';
import 'package:shared_ui/language_tile.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/settings.dart';
import 'package:shared_ui/texts.dart';

import '../local/local_library.dart';
import '../providers/state.dart';
import 'backup_screen.dart';
import 'formatting.dart';
import 'key_screen.dart';
import 'podcasts_folder_screen.dart';
import 'storage_screen.dart';
import 'subscriptions_screen.dart';
import 'texts.dart';
import 'tips/tips_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const SettingsScreen());
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final DownloadList(:all, :bytesOnDisk) = ref.watch(downloadListProvider);
    final doneCount = all.where((d) => d.isDone).length;
    final LocalFolderState(:access, :folder) = ref.watch(localFolderProvider);
    return SettingsPage(
      app: appTitle('Podkast'),
      // Podcast Index asks for the source in its terms.
      sources: [
        context.texts.sourceTrending,
        context.texts.sourceRatings,
        context.texts.sourceEpisodes,
      ],
      children: [
        ListTile(
          leading: const Icon(Icons.lightbulb_outline),
          onTap: () => Navigator.of(context).push(TipsScreen.route()),
          subtitle: Text(context.texts.tipsText),
          title: Text(context.sharedTexts.tips),
        ),
        SectionHeading(context.texts.sectionOnline),
        ListTile(
          leading: const Icon(Icons.key),
          onTap: () => Navigator.of(context).push(KeyScreen.route()),
          subtitle: Text(
            ref.watch(podcastIndexCredentialsProvider) == null
                ? context.texts.indexKeyNotSet
                : context.texts.indexKeySet,
          ),
          title: Text(context.texts.apiKey),
        ),
        SectionHeading(context.texts.sectionData),
        ListTile(
          leading: const Icon(Icons.swap_horiz),
          onTap: () => Navigator.of(context).push(SubscriptionsScreen.route()),
          subtitle: Text(context.texts.importAndExportText),
          title: Text(context.texts.importAndExportSubscriptions),
        ),
        ListTile(
          leading: const Icon(Icons.settings_backup_restore),
          onTap: () => Navigator.of(context).push(BackupScreen.route()),
          subtitle: Text(context.texts.backupAndRestoreText),
          title: Text(context.texts.backupAndRestore),
        ),
        SectionHeading(context.texts.sectionPhone),
        ListTile(
          leading: const Icon(Icons.sd_storage_outlined),
          onTap: () => Navigator.of(context).push(StorageScreen.route()),
          subtitle: Text(
            doneCount == 0
                ? context.texts.nothingOnPhone
                : context.texts.storageUsed(
                    count: doneCount,
                    size: context.texts.formatBytes(bytesOnDisk),
                  ),
          ),
          title: Text(context.texts.storage),
        ),
        ListTile(
          leading: const Icon(Icons.folder_open),
          onTap: () => Navigator.of(context).push(PodcastsFolderScreen.route()),
          subtitle: Text(
            access == LocalAccess.lost
                ? context.texts.folderLost(folder: '${folder?.value}')
                : folder?.value ?? context.texts.folderNotChosen,
          ),
          title: Text(context.texts.podcastsFolder),
        ),
        ChoiceTile(
          choices: CategoryLines.values,
          icon: Icons.table_rows_outlined,
          label: (lines) => context.texts.categoryLinesCount(count: lines.count),
          onChosen: ref.read(categoryLinesProvider.notifier).choose,
          title: context.texts.categoryLines,
          value: ref.watch(categoryLinesProvider),
        ),
        const LanguageTile(),
      ],
    );
  }
}
