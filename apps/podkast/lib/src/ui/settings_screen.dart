/// The settings: the logo of the first screen opens them.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/app_flavor.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/settings.dart';

import '../local/local_library.dart';
import '../models/paths.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'backup_screen.dart';
import 'folder_choice.dart';
import 'formatting.dart';
import 'podcast_index_key_tile.dart';
import 'storage_screen.dart';
import 'subscriptions_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.target});

  static const folderLine = ValueKey('podcasts-folder');
  static const podcastIndexKeyLine = ValueKey('podcast-index-key');

  /// The line that blinks: see [SettingsPage.target].
  final Key? target;

  static Route<void> route({Key? target}) =>
      MaterialPageRoute(builder: (_) => SettingsScreen(target: target));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DownloadList(:all, :bytesOnDisk) = ref.watch(downloadListProvider);
    final doneCount = all.where((d) => d.isDone).length;
    final LocalFolderState(:access, :folder) = ref.watch(localFolderProvider);
    return SettingsPage(
      app: appTitle('Podkast'),
      target: target,
      children: [
        const SectionHeading('Online'),
        ListTile(
          leading: const Icon(Icons.sd_storage_outlined),
          onTap: () => Navigator.of(context).push(StorageScreen.route()),
          subtitle: Text(
            doneCount == 0
                ? 'Nothing on this phone'
                : '${formatEpisodeCount(doneCount)} · ${formatBytes(bytesOnDisk)} '
                      'on this phone',
          ),
          title: const Text('Storage'),
        ),
        const PodcastIndexKeyTile(key: podcastIndexKeyLine),
        const SectionHeading('Your data'),
        ListTile(
          leading: const Icon(Icons.swap_horiz),
          onTap: () => Navigator.of(context).push(SubscriptionsScreen.route()),
          subtitle: const Text('Move your podcasts from or to another app'),
          title: const Text('Import and export subscriptions'),
        ),
        ListTile(
          leading: const Icon(Icons.settings_backup_restore),
          onTap: () => Navigator.of(context).push(BackupScreen.route()),
          subtitle: const Text('Keep your data in a file, or get it back'),
          title: const Text('Backup and restore'),
        ),
        const SectionHeading('On this phone'),
        ListTile(
          key: folderLine,
          leading: const Icon(Icons.folder_open),
          onTap: () => _chooseFolder(context, ref),
          subtitle: Text(
            access == LocalAccess.lost
                ? '${folder?.value}\nNo more access: choose the folder again'
                : folder?.value ?? 'Not chosen',
          ),
          title: const Text('Podcasts folder'),
        ),
        if (folder != null)
          ListTile(
            leading: const Icon(Icons.folder_off_outlined),
            onTap: () => _stopUsingFolder(context, ref, folder),
            subtitle: const Text('Your files stay on this phone'),
            title: const Text('Stop using this folder'),
          ),
        // Podcast Index asks for the source in its terms.
        const SourcesSection([
          'Search and trending: Podcast Index, podcastindex.org',
          'Search and ratings: Apple Podcasts, podcasts.apple.com',
          'Episodes, artwork and audio: the servers of each podcast',
        ]),
      ],
    );
  }
}

/// Lets the user pick the podcasts folder, then rescans it.
Future<void> _chooseFolder(BuildContext context, WidgetRef ref) async {
  final library = ref.read(localLibraryProvider);
  final folder = await pickPodcastsFolder(context, ref);
  if (folder != null) await library.changeFolder(folder);
}

Future<void> _stopUsingFolder(
  BuildContext context,
  WidgetRef ref,
  RootFolder folder,
) async {
  final library = ref.read(localLibraryProvider);
  final sure = await confirm(
    context,
    action: 'Stop using',
    text:
        'Podkast gives up its access to ${folder.name.value}, and its podcasts '
        'leave the list. Your files stay on this phone. Choose the folder again '
        'to resume where you were.',
    title: 'Stop using this folder?',
  );
  if (sure) await library.stopUsingFolder();
}
