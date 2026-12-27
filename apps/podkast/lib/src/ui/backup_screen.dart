import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/explanation.dart';
import 'package:shared_ui/messages.dart';

import '../library/backup.dart';
import '../providers/services.dart';
import 'actions_page.dart';
import 'formatting.dart';
import 'texts.dart';

/// What a backup is for, then its two actions:
/// design/podkast/feature/backup.md.
class BackupScreen extends ConsumerWidget {
  const BackupScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const BackupScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) => ActionsPage(
    header: [
      Explanation(context.texts.backupExplanation),
      ListTile(
        leading: const Icon(Icons.check),
        subtitle: Text(context.texts.backupHasText),
        title: Text(context.texts.backupHas),
      ),
      ListTile(
        leading: const Icon(Icons.close),
        subtitle: Text(context.texts.backupHasNotText),
        title: Text(context.texts.backupHasNot),
      ),
    ],
    sections: [
      ActionSection(
        actions: [
          PageAction(
            icon: Icons.save_outlined,
            label: context.texts.backUpNow,
            main: true,
            onPressed: () => _backUp(context, ref),
          ),
        ],
        text: context.texts.backUpText,
        title: context.texts.backUp,
      ),
      ActionSection(
        actions: [
          PageAction(
            icon: Icons.restore,
            label: context.texts.chooseABackup,
            onPressed: () => _restore(context, ref),
          ),
        ],
        text: context.texts.restoreText,
        title: context.texts.restore,
      ),
    ],
    title: context.texts.backupAndRestore,
  );
}

/// A second tap while a backup runs would only write a copy of it.
Future<void> _backUp(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final texts = context.texts;
  final backups = ref.read(backupsProvider);
  if (backups.exporting) return;
  messenger.say(texts.backingUp);
  final folder = await ref.read(exportFolderProvider)();
  messenger.sayNow(switch (await backups.export(folder)) {
    Err(:final failure) => texts.backupFailed(
      cause: _backupProblem(texts, failure),
    ),
    Ok(value: final file) => texts.backedUp(file: savedAt(folder, file)),
  });
}

String _backupProblem(PodkastTexts texts, BackupFailure failure) =>
    switch (failure) {
      BackupDamaged() => texts.backupDamaged,
      BackupNotWritten(:final cause) || DataNotRestored(:final cause) => cause,
      BackupTooNew() => texts.backupTooNew,
      NotBackup() => texts.notABackup,
    };

/// Checks the file before the question: a bad file never closes the app.
Future<void> _restore(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final texts = context.texts;
  // Now: the user can leave the page before the end, and ref ends with it.
  final appExit = ref.read(appExitProvider);
  final backups = ref.read(backupsProvider);
  final playback = ref.read(playbackProvider);
  final file = await ref.read(filePickerProvider)();
  if (file == null) return;
  if (await backups.check(file) case Err(:final failure)) {
    messenger.say(_backupProblem(texts, failure));
    return;
  }
  if (!context.mounted) return;
  final sure = await confirm(
    context,
    action: texts.restore,
    text: texts.restoreConfirmText,
    title: texts.restoreQuestion,
  );
  if (!sure) return;
  if (await backups.stageRestore(file) case Err(:final failure)) {
    messenger.say(texts.restoreFailed(cause: _backupProblem(texts, failure)));
    return;
  }
  try {
    await playback.stop();
  } finally {
    // The restore waits for the next start: the app must close anyway.
    await appExit();
  }
}
