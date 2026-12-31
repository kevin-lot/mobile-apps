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
        _choice(
          context.texts,
          folder,
          access: access,
          missing: folderMissing,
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
PageSection _choice(
  PodkastTexts texts,
  RootFolder? folder, {
  required LocalAccess access,
  required bool missing,
  required VoidCallback onChoose,
}) {
  PageSection section({
    required String text,
    required String title,
    String? action,
  }) {
    return PageSection(
      text: text,
      title: title,
      children: [
        SectionButton(
          icon: Icons.folder_open,
          label: action ?? texts.chooseAFolder,
          main: true,
          onPressed: onChoose,
        ),
      ],
    );
  }

  return switch (folder) {
    null => section(
      text: texts.chooseTheFolderText,
      title: texts.chooseTheFolder,
    ),
    RootFolder(:final value) when access == .lost => section(
      text: texts.folderLostText(folder: value),
      title: texts.noMoreAccess,
    ),
    RootFolder(:final value) when missing => section(
      text: texts.folderGone(folder: value),
      title: texts.folderNotFound,
    ),
    RootFolder(:final value) => section(
      action: texts.changeFolder,
      text: texts.folderText,
      title: value,
    ),
  };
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
