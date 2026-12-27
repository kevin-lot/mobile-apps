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
import 'texts.dart';

/// The folder that the user picks in the screen of Android, which gives its
/// access too; null when there is none. `changeFolder` then scans it.
Future<RootFolder?> pickPodcastsFolder(
  BuildContext context,
  WidgetRef ref,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final texts = context.texts;
  final picked = await ref.read(folderPickerProvider)(
    initialDirectory: ref.read(localLibraryProvider).folder,
  );
  switch (picked) {
    case Err(failure: FolderNotPicked(:final reason)):
      messenger.say(texts.folderRefused(cause: '$reason'));
      return null;
    case Err(:final failure):
      messenger.say(texts.folderRefused(cause: '$failure'));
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
    action: context.texts.chooseFolder,
    icon: Icons.folder_open,
    text: context.texts.chooseFolderText,
    title: context.texts.podcastsFolder,
  );
  if (!go || !context.mounted) return null;
  final folder = await pickPodcastsFolder(context, ref);
  // The download does not wait for the scan.
  if (folder != null) unawaited(library.changeFolder(folder));
  return folder;
}
