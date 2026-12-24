/// The settings: the logo of the first screen opens them.
library;

import 'dart:io' show Directory, File;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/app_flavor.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/messages.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/settings.dart';

import '../library/backup.dart';
import '../library/opml.dart';
import '../library/picked_file.dart';
import '../library/subscriptions_transfer.dart';
import '../local/local_library.dart';
import '../models/paths.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'folder_choice.dart';
import 'formatting.dart';
import 'podcast_index_key_tile.dart';
import 'storage_screen.dart';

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
        const SectionHeading('Subscriptions'),
        ListTile(
          leading: const Icon(Icons.upload_file),
          onTap: () => _export(context, ref),
          subtitle: const Text('An OPML file in Download, for any app'),
          title: const Text('Export subscriptions'),
        ),
        ListTile(
          leading: const Icon(Icons.file_open_outlined),
          onTap: () => _import(context, ref),
          subtitle: const Text('From an OPML file of any podcast app'),
          title: const Text('Import subscriptions'),
        ),
        const SectionHeading('Backup'),
        ListTile(
          leading: const Icon(Icons.save_outlined),
          onTap: () => _backUp(context, ref),
          subtitle: const Text('All your data in one file in Download'),
          title: const Text('Back up'),
        ),
        ListTile(
          leading: const Icon(Icons.restore),
          onTap: () => _restore(context, ref),
          subtitle: const Text('Replaces all the data on this phone'),
          title: const Text('Restore a backup'),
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

/// A second tap while a backup runs would only write a copy of it.
Future<void> _backUp(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final backups = ref.read(backupsProvider);
  if (backups.exporting) return;
  messenger.say('Backing up…');
  final folder = await ref.read(exportFolderProvider)();
  messenger.sayNow(switch (await backups.export(folder)) {
    Err(:final failure) => 'Backup failed: ${_backupProblem(failure)}',
    Ok(value: final file) => 'Backed up to ${_savedAt(folder, file)}.',
  });
}

String _backupProblem(BackupFailure failure) => switch (failure) {
  BackupDamaged() => 'This backup is damaged.',
  BackupNotWritten(:final cause) || DataNotRestored(:final cause) => cause,
  BackupTooNew() =>
    'This backup comes from a newer Podkast. Update the app first.',
  NotBackup() => 'Not a Podkast backup.',
};

/// Lets the user pick the podcasts folder, then rescans it.
Future<void> _chooseFolder(BuildContext context, WidgetRef ref) async {
  final library = ref.read(localLibraryProvider);
  final folder = await pickPodcastsFolder(context, ref);
  if (folder != null) await library.changeFolder(folder);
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
      '${_podcasts(count)} exported to ${_savedAt(folder, file)}.',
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

/// Checks the file before the question: a bad file never closes the app.
Future<void> _restore(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  // Now: the user can leave the page before the end, and ref ends with it.
  final appExit = ref.read(appExitProvider);
  final backups = ref.read(backupsProvider);
  final playback = ref.read(playbackProvider);
  final file = await ref.read(filePickerProvider)();
  if (file == null) return;
  if (await backups.check(file) case Err(:final failure)) {
    messenger.say(_backupProblem(failure));
    return;
  }
  if (!context.mounted) return;
  final sure = await confirm(
    context,
    action: 'Restore',
    text:
        'It replaces all the data on this phone. Podkast closes: open it '
        'again to finish.',
    title: 'Restore this backup?',
  );
  if (!sure) return;
  if (await backups.stageRestore(file) case Err(:final failure)) {
    messenger.say('Restore failed: ${_backupProblem(failure)}');
    return;
  }
  try {
    await playback.stop();
  } finally {
    // The restore waits for the next start: the app must close anyway.
    await appExit();
  }
}

/// Where the user finds [file]: `Download/podkast-backup-2026-12-10.sqlite`.
String _savedAt(Directory folder, File file) =>
    '${folderName(folder)}/${file.uri.pathSegments.last}';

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
