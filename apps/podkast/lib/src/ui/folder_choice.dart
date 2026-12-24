/// The choice of the podcasts folder, from the settings or before a download.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/messages.dart';

import '../local/folder_failure.dart';
import '../models/paths.dart';
import '../providers/services.dart';

/// The folder that the user picks in the screen of Android, which gives its
/// access too; null when there is none. `changeFolder` then scans it.
Future<RootFolder?> pickPodcastsFolder(
  BuildContext context,
  WidgetRef ref,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final picked = await ref.read(folderPickerProvider)(
    initialDirectory: ref.read(localLibraryProvider).folder,
  );
  switch (picked) {
    case Err(failure: FolderNotPicked(:final reason)):
      messenger.say('Can’t use this folder: $reason');
      return null;
    case Err(:final failure):
      messenger.say('Can’t use this folder: $failure');
      return null;
    case Ok(value: final folder):
      return folder;
  }
}

/// The podcasts folder, that the user picks first when the app has none, or
/// cannot open it any more.
Future<RootFolder?> podcastsFolderOrPick(
  BuildContext context,
  WidgetRef ref,
) async {
  final library = ref.read(localLibraryProvider);
  if (await library.canUseFolder()) return library.folder;
  if (!context.mounted) return null;
  final go = await confirm(
    context,
    action: 'Choose folder',
    icon: Icons.folder_open,
    text:
        'Choose the folder where Podkast keeps your podcasts. Podkast can read '
        'and write only this folder.',
    title: 'Podcasts folder',
  );
  if (!go || !context.mounted) return null;
  final folder = await pickPodcastsFolder(context, ref);
  // The download does not wait for the scan.
  if (folder != null) unawaited(library.changeFolder(folder));
  return folder;
}
