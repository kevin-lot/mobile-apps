/// The choice of the podcasts folder, from the settings or before a save.
library;

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/services.dart';
import 'messages.dart';

/// The folder that the user picks in the screen of Android, which gives its
/// access too; null when there is none. `changeFolder` then scans it.
Future<String?> pickPodcastsFolder(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    return await ref.read(folderPickerProvider)(
      initialDirectory: ref.read(localLibraryProvider).folder,
    );
  } on PlatformException catch (e) {
    // e.g. a folder on an SD card, which has no plain file path.
    messenger.say('Can’t use this folder: ${e.message}');
    return null;
  }
}

/// The podcasts folder, that the user picks first when the app has none, or
/// cannot open it any more.
Future<String?> podcastsFolderOrPick(
  BuildContext context,
  WidgetRef ref,
) async {
  final library = ref.read(localLibraryProvider);
  if (await library.canUseFolder()) return library.folder;
  if (!context.mounted) return null;
  final go = await showDialog<bool>(
    builder: (context) => AlertDialog(
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Choose folder'),
        ),
      ],
      content: const Text(
        'Choose the folder where Podkast keeps your podcasts. Podkast can read '
        'and write only this folder.',
      ),
      icon: const Icon(Icons.folder_open),
      title: const Text('Podcasts folder'),
    ),
    context: context,
  );
  if (go != true || !context.mounted) return null;
  final path = await pickPodcastsFolder(context, ref);
  // The save does not wait for the scan.
  if (path != null) library.changeFolder(path).ignore();
  return path;
}
