import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/section_card.dart';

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

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const PodcastsFolderScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LocalFolderState(:access, :folder, :folderMissing) = ref.watch(
      localFolderProvider,
    );
    return CardPage(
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
          SectionCard(
            text: context.texts.stopUsingFolderText,
            title: context.texts.stopUsingFolder,
            children: [
              CardButton(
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

/// The card of the folder, with the button that opens the picker. A problem
/// takes the place of its name.
SectionCard _choice(
  PodkastTexts texts,
  RootFolder? folder, {
  required LocalAccess access,
  required bool missing,
  required VoidCallback onChoose,
}) {
  SectionCard card({
    required String text,
    required String title,
    String? action,
  }) => SectionCard(
    text: text,
    title: title,
    children: [
      CardButton(
        icon: Icons.folder_open,
        label: action ?? texts.chooseAFolder,
        main: true,
        onPressed: onChoose,
      ),
    ],
  );
  return switch (folder) {
    null => card(text: texts.chooseTheFolderText, title: texts.chooseTheFolder),
    RootFolder(:final value) when access == .lost => card(
      text: texts.folderLostText(folder: value),
      title: texts.noMoreAccess,
    ),
    RootFolder(:final value) when missing => card(
      text: texts.folderGone(folder: value),
      title: texts.folderNotFound,
    ),
    RootFolder(:final value) => card(
      action: texts.changeFolder,
      text: texts.folderText,
      title: value,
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
