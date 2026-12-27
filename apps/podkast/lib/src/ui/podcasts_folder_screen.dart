import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/explanation.dart';

import '../local/local_library.dart';
import '../models/paths.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'actions_page.dart';
import 'folder_choice.dart';
import 'texts.dart';

/// What the podcasts folder is for, then its actions:
/// design/podkast/feature/device-folder.md.
class PodcastsFolderScreen extends ConsumerWidget {
  const PodcastsFolderScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const PodcastsFolderScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LocalFolderState(:access, :folder, :folderMissing) = ref.watch(
      localFolderProvider,
    );
    final problem = folder != null && (access == .lost || folderMissing);
    return ActionsPage(
      // A problem comes first: its section takes the place of the header.
      header: [
        if (!problem) ...[
          Explanation(context.texts.folderText),
          ListTile(
            leading: const Icon(Icons.folder_open),
            subtitle: Text(folder?.value ?? context.texts.folderNotChosen),
            title: Text(context.texts.folderNow),
          ),
        ],
        if (!problem && folder != null)
          ListTile(
            leading: const Icon(Icons.lock_outline),
            subtitle: Text(context.texts.accessText),
            title: Text(context.texts.access),
          ),
      ],
      sections: [
        _choice(
          context.texts,
          folder,
          access: access,
          missing: folderMissing,
          onChoose: () => _choose(context, ref),
        ),
        if (folder != null)
          ActionSection(
            actions: [
              PageAction(
                icon: Icons.folder_off_outlined,
                label: context.texts.stopUsing,
                onPressed: () => _stopUsing(context, ref, folder),
              ),
            ],
            text: context.texts.stopUsingFolderText,
            title: context.texts.stopUsingFolder,
          ),
      ],
      title: context.texts.podcastsFolder,
    );
  }
}

/// The section that opens the picker: its words tell why to choose a folder.
ActionSection _choice(
  PodkastTexts texts,
  RootFolder? folder, {
  required LocalAccess access,
  required bool missing,
  required VoidCallback onChoose,
}) {
  final actions = [
    PageAction(
      icon: Icons.folder_open,
      label: texts.chooseAFolder,
      main: true,
      onPressed: onChoose,
    ),
  ];
  return switch (folder) {
    null => ActionSection(
      actions: actions,
      text: texts.chooseTheFolderText,
      title: texts.chooseTheFolder,
    ),
    RootFolder(:final value) when access == .lost => ActionSection(
      actions: actions,
      text: texts.folderLostText(folder: value),
      title: texts.noMoreAccess,
    ),
    RootFolder(:final value) when missing => ActionSection(
      actions: actions,
      text: texts.folderGone(folder: value),
      title: texts.folderNotFound,
    ),
    _ => ActionSection(
      actions: actions,
      text: texts.changeFolderText,
      title: texts.changeFolder,
    ),
  };
}

/// Lets the user pick the podcasts folder, then rescans it.
Future<void> _choose(BuildContext context, WidgetRef ref) async {
  final library = ref.read(localLibraryProvider);
  final folder = await pickPodcastsFolder(context, ref);
  if (folder != null) await library.changeFolder(folder);
}

Future<void> _stopUsing(
  BuildContext context,
  WidgetRef ref,
  RootFolder folder,
) async {
  final library = ref.read(localLibraryProvider);
  final sure = await confirm(
    context,
    action: context.texts.stopUsing,
    text: context.texts.stopUsingQuestionText(folder: folder.name.value),
    title: context.texts.stopUsingQuestion,
  );
  if (sure) await library.stopUsingFolder();
}
