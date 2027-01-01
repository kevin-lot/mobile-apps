import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/page_section.dart';

import '../local/local_library.dart';
import '../models/paths.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'folder_choice.dart';
import 'texts.dart';

/// The podcasts folder, then how to stop using it:
/// design/podkast/feature/device-folder.md.
class PodcastsFolderScreen extends ConsumerWidget {
  const PodcastsFolderScreen({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const PodcastsFolderScreen());
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final LocalFolderState(:access, :folder, :folderMissing) = ref.watch(localFolderProvider);
    return SectionPage(
      title: context.texts.podcastsFolder,
      children: [
        _FolderSection(
          access: access,
          folder: folder,
          isMissing: folderMissing,
          onChoose: () => _choose(context, ref),
        ),
        if (folder != null)
          PageSection(
            text: context.texts.stopUsingFolderText,
            title: context.texts.stopUsingFolder,
            children: [
              SectionButton(
                icon: Icons.folder_off_outlined,
                label: context.texts.stopUsing,
                onPressed: () => _stopUsing(context, ref, folder),
              ),
            ],
          ),
      ],
    );
  }
}

/// The section of the folder, with the button that opens the picker. A problem
/// takes the place of its name.
class _FolderSection extends StatelessWidget {
  const _FolderSection({
    required this.access,
    required this.folder,
    required this.isMissing,
    required this.onChoose,
  });

  final LocalAccess access;
  final RootFolder? folder;
  final bool isMissing;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final (title, text, action) = switch (folder?.value) {
      null => (texts.chooseTheFolder, texts.chooseTheFolderText, texts.chooseAFolder),
      final folder when access == .lost => (
        texts.noMoreAccess,
        texts.folderLostText(folder: folder),
        texts.chooseAFolder,
      ),
      final folder when isMissing => (texts.folderNotFound, texts.folderGone(folder: folder), texts.chooseAFolder),
      final folder => (folder, texts.folderText, texts.changeFolder),
    };
    return PageSection(
      text: text,
      title: title,
      children: [
        SectionButton(
          icon: Icons.folder_open,
          label: action,
          main: true,
          onPressed: onChoose,
        ),
      ],
    );
  }
}

/// Lets the user pick the podcasts folder, then rescans it.
Future<void> _choose(
  BuildContext context,
  WidgetRef ref,
) async {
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
