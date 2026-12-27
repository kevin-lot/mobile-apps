/// The settings: the logo of the first screen opens them.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/app_flavor.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/settings.dart';

import '../local/local_library.dart';
import '../providers/state.dart';
import 'backup_screen.dart';
import 'formatting.dart';
import 'key_screen.dart';
import 'podcasts_folder_screen.dart';
import 'storage_screen.dart';
import 'subscriptions_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const SettingsScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DownloadList(:all, :bytesOnDisk) = ref.watch(downloadListProvider);
    final doneCount = all.where((d) => d.isDone).length;
    final LocalFolderState(:access, :folder) = ref.watch(localFolderProvider);
    return SettingsPage(
      app: appTitle('Podkast'),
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
        ListTile(
          leading: const Icon(Icons.key),
          onTap: () => Navigator.of(context).push(KeyScreen.route()),
          subtitle: Text(
            ref.watch(podcastIndexCredentialsProvider) == null
                ? 'Podcast Index: not set'
                : 'Podcast Index: set',
          ),
          title: const Text('API key'),
        ),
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
          leading: const Icon(Icons.folder_open),
          onTap: () => Navigator.of(context).push(PodcastsFolderScreen.route()),
          subtitle: Text(
            access == LocalAccess.lost
                ? '${folder?.value}\nNo more access: choose the folder again'
                : folder?.value ?? 'Not chosen',
          ),
          title: const Text('Podcasts folder'),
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
