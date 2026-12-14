/// The settings, opened from the logo: downloads, the Podcast Index key, the
/// subscriptions as OPML, the backup, the podcasts folder, and the sources.
library;

import 'dart:io' show File, FileSystemException;

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_flavor.dart';
import 'package:shared_ui/settings.dart';

import '../library/backup.dart';
import '../library/subscriptions_transfer.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'downloads_screen.dart';
import 'formatting.dart';
import 'messages.dart';
import 'podcast_index_key_tile.dart';

/// A second tap while a backup runs would only write a copy of it.
Future<void> _backUp(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final backups = ref.read(backupsProvider);
  if (backups.exporting) return;
  messenger.say('Backing up…');
  String result;
  try {
    final folder = await ref.read(exportFolderProvider)();
    final file = await backups.export(folder);
    result = 'Backed up to ${_savedAt(folder, file)}.';
  } on Exception catch (e) {
    result = 'Backup failed: $e';
  }
  messenger.sayNow(result);
}

/// Lets the user pick the podcasts folder, then rescans it.
Future<void> _chooseFolder(BuildContext context, WidgetRef ref) async {
  final library = ref.read(localLibraryProvider);
  final pick = ref.read(folderPickerProvider);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final path = await pick(initialDirectory: library.folder);
    if (path == null) return;
    if (context.mounted) ref.invalidate(folderImagesProvider);
    await library.changeFolder(path);
  } on PlatformException catch (e) {
    // e.g. a folder on an SD card, which has no plain file path.
    messenger.say('Can’t use this folder: ${e.message}');
  }
}

String _episodes(int n) => n == 1 ? '1 episode' : '$n episodes';

Future<void> _export(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final subscriptions = ref.read(subscriptionsProvider);
  final count = subscriptions.podcasts.length;
  if (count == 0) {
    messenger.say('No subscriptions to export.');
    return;
  }
  try {
    final folder = await ref.read(exportFolderProvider)();
    final file = await exportSubscriptions(subscriptions, folder);
    messenger.say('${_podcasts(count)} exported to ${_savedAt(folder, file)}.');
  } on FileSystemException catch (e) {
    messenger.say('Export failed: ${e.osError?.message ?? e.message}');
  }
}

Future<void> _import(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final String? opml;
  try {
    opml = await ref.read(textFilePickerProvider)();
  } on Exception catch (e) {
    messenger.say('Can’t read it: $e');
    return;
  }
  if (opml == null) return;
  try {
    final (:added, :already) = await importSubscriptions(
      opml,
      ref.read(subscriptionsProvider),
      ref.read(feedsProvider),
    );
    final text = switch ((added, already)) {
      (0, 0) => 'No podcasts in this file.',
      (0, _) => 'Already subscribed to all ${_podcasts(already)}.',
      (_, 0) => '${_podcasts(added)} added.',
      _ => '${_podcasts(added)} added, $already already subscribed.',
    };
    messenger.say(text);
  } on FormatException {
    messenger.say('Not an OPML file.');
  }
}

String _podcasts(int n) => n == 1 ? '1 podcast' : '$n podcasts';

/// Checks the file before the question: a bad file never closes the app.
Future<void> _restore(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final backups = ref.read(backupsProvider);
  final path = await ref.read(filePathPickerProvider)();
  if (path == null) return;
  try {
    await backups.check(path);
  } on BackupException catch (e) {
    messenger.say(e.message);
    return;
  } on Object catch (e) {
    // The check runs in an isolate, which can send back any error.
    debugPrint('Backup check failed: $e');
    messenger.say('Can’t read this backup.');
    return;
  }
  if (!context.mounted) return;
  final sure = await showDialog<bool>(
    builder: (context) => AlertDialog(
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Restore'),
        ),
      ],
      content: const Text(
        'It replaces all the data on this device. Podkast closes: open it '
        'again to finish.',
      ),
      title: const Text('Restore this backup?'),
    ),
    context: context,
  );
  if (sure != true) return;
  try {
    await backups.stageRestore(path);
  } on Object catch (e) {
    messenger.say('Restore failed: $e');
    return;
  }
  try {
    await ref.read(playbackProvider).stop();
  } on Object catch (e) {
    // The restore waits for the next start: the app must close anyway.
    debugPrint('Stop before restore failed: $e');
  }
  await ref.read(appExitProvider)();
}

/// Where the user finds [file]: `Download/podkast-backup-2026-12-10.sqlite`.
String _savedAt(String folder, File file) =>
    '${folderName(folder)}/${file.uri.pathSegments.last}';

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
    final (:all, :bytesOnDisk) = ref.watch(downloadListProvider);
    final doneCount = all.where((d) => d.isDone).length;
    final folder = ref.watch(localFolderProvider).folder;
    final noImages =
        folder != null &&
        ref.watch(folderImagesProvider(folder)).value == false;
    return SettingsPage(
      app: appTitle('Podkast'),
      target: target,
      children: [
        const SettingsSection('Online'),
        ListTile(
          leading: const Icon(Icons.download_for_offline_outlined),
          onTap: () => Navigator.of(context).push(DownloadsScreen.route()),
          subtitle: Text(
            doneCount == 0
                ? 'Nothing downloaded'
                : '${_episodes(doneCount)} · ${formatBytes(bytesOnDisk)} '
                      'on this device',
          ),
          title: const Text('Downloads'),
        ),
        const PodcastIndexKeyTile(key: podcastIndexKeyLine),
        const SettingsSection('Subscriptions'),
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
        const SettingsSection('Backup'),
        ListTile(
          leading: const Icon(Icons.save_outlined),
          onTap: () => _backUp(context, ref),
          subtitle: const Text('All your data in one file in Download'),
          title: const Text('Back up'),
        ),
        ListTile(
          leading: const Icon(Icons.restore),
          onTap: () => _restore(context, ref),
          subtitle: const Text('Replaces all the data on this device'),
          title: const Text('Restore a backup'),
        ),
        const SettingsSection('On this device'),
        ListTile(
          key: folderLine,
          leading: const Icon(Icons.folder_open),
          onTap: () => _chooseFolder(context, ref),
          subtitle: Text(
            noImages
                ? '$folder\nChoose this folder once to show its cover images'
                : folder ?? 'None',
          ),
          title: const Text('Podcasts folder'),
        ),
        // Podcast Index asks for the source in its terms.
        const SourcesTile([
          'Search and trending: Podcast Index, podcastindex.org',
          'Search and ratings: Apple Podcasts, podcasts.apple.com',
          'Episodes, artwork and audio: the servers of each podcast',
        ]),
      ],
    );
  }
}
