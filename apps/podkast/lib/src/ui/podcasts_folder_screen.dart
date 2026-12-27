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
          const Explanation(
            'Podkast saves your downloads in this folder, and plays the audio '
            'files that you put there.',
          ),
          ListTile(
            leading: const Icon(Icons.folder_open),
            subtitle: Text(folder?.value ?? 'Not chosen'),
            title: const Text('Folder now'),
          ),
        ],
        if (!problem && folder != null)
          const ListTile(
            leading: Icon(Icons.lock_outline),
            subtitle: Text('Podkast can read and write only this folder'),
            title: Text('Access'),
          ),
      ],
      sections: [
        _choice(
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
                label: 'Stop using',
                onPressed: () => _stopUsing(context, ref, folder),
              ),
            ],
            text:
                'Podkast gives up its access, and the podcasts of the folder '
                'leave the list. Your files stay on this phone.',
            title: 'Stop using this folder',
          ),
      ],
      title: 'Podcasts folder',
    );
  }
}

/// The section that opens the picker: its words tell why to choose a folder.
ActionSection _choice(
  RootFolder? folder, {
  required LocalAccess access,
  required bool missing,
  required VoidCallback onChoose,
}) {
  final actions = [
    PageAction(
      icon: Icons.folder_open,
      label: 'Choose a folder',
      main: true,
      onPressed: onChoose,
    ),
  ];
  return switch (folder) {
    null => ActionSection(
      actions: actions,
      text:
          'Each subfolder is a podcast. Podkast can read and write only the '
          'folder that you choose.',
      title: 'Choose the folder',
    ),
    RootFolder(:final value) when access == .lost => ActionSection(
      actions: actions,
      text:
          'Podkast cannot open $value. Choose the folder again to get your '
          'podcasts back.',
      title: 'No more access',
    ),
    RootFolder(:final value) when missing => ActionSection(
      actions: actions,
      text:
          '$value is gone, or has another name. Choose it again, or choose '
          'another folder.',
      title: 'Folder not found',
    ),
    _ => ActionSection(
      actions: actions,
      text:
          'Podkast shows the podcasts of the new folder. Your files stay in '
          'the old one: choose it again to resume where you were.',
      title: 'Change the folder',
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
    action: 'Stop using',
    text:
        'Podkast gives up its access to ${folder.name.value}, and its podcasts '
        'leave the list. Your files stay on this phone. Choose the folder again '
        'to resume where you were.',
    title: 'Stop using this folder?',
  );
  if (sure) await library.stopUsingFolder();
}
