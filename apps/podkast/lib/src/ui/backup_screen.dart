import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/messages.dart';
import 'package:shared_ui/section_heading.dart';

import '../library/backup.dart';
import '../providers/services.dart';
import 'formatting.dart';

/// What a backup is for, then its two actions:
/// design/podkast/feature/backup.md.
class BackupScreen extends ConsumerWidget {
  const BackupScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const BackupScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Backup and restore')),
    body: SingleChildScrollView(
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            const _Explanation(
              'A backup is one file with all your data. Use it to change '
              'phones, or before you uninstall Podkast.',
            ),
            const ListTile(
              leading: Icon(Icons.check),
              subtitle: Text('Subscriptions, progress, queue and settings'),
              title: Text('In the backup'),
            ),
            const ListTile(
              leading: Icon(Icons.close),
              subtitle: Text('Audio files and the Podcast Index key'),
              title: Text('Not in the backup'),
            ),
            const SectionHeading('Back up'),
            const _Explanation(
              'Podkast writes the file in the Download folder. Copy it to a '
              'safe place: another phone or a computer.',
            ),
            _Action(
              child: FilledButton.tonalIcon(
                icon: const Icon(Icons.save_outlined),
                label: const Text('Back up now'),
                onPressed: () => _backUp(context, ref),
              ),
            ),
            const SectionHeading('Restore'),
            const _Explanation(
              'Choose a backup file. It replaces all the data on this phone. '
              'Podkast then closes: open it again to finish.',
            ),
            _Action(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.restore),
                label: const Text('Choose a backup'),
                onPressed: () => _restore(context, ref),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The button of a section, at the right under its text.
class _Action extends StatelessWidget {
  const _Action({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .fromLTRB(screenMargin, 4, screenMargin, 8),
    child: Align(alignment: .centerRight, child: child),
  );
}

class _Explanation extends StatelessWidget {
  const _Explanation(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .symmetric(horizontal: screenMargin, vertical: 8),
    child: Text(
      text,
      style: TextTheme.of(context).bodyMedium
          ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
    ),
  );
}

/// A second tap while a backup runs would only write a copy of it.
Future<void> _backUp(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final backups = ref.read(backupsProvider);
  if (backups.exporting) return;
  messenger.say('Backing up…');
  final folder = await ref.read(exportFolderProvider)();
  messenger.sayNow(switch (await backups.export(folder)) {
    Err(:final failure) => 'Backup failed: ${_backupProblem(failure)}',
    Ok(value: final file) => 'Backed up to ${savedAt(folder, file)}.',
  });
}

String _backupProblem(BackupFailure failure) => switch (failure) {
  BackupDamaged() => 'This backup is damaged.',
  BackupNotWritten(:final cause) || DataNotRestored(:final cause) => cause,
  BackupTooNew() =>
    'This backup comes from a newer Podkast. Update the app first.',
  NotBackup() => 'Not a Podkast backup.',
};

/// Checks the file before the question: a bad file never closes the app.
Future<void> _restore(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  // Now: the user can leave the page before the end, and ref ends with it.
  final appExit = ref.read(appExitProvider);
  final backups = ref.read(backupsProvider);
  final playback = ref.read(playbackProvider);
  final file = await ref.read(filePickerProvider)();
  if (file == null) return;
  if (await backups.check(file) case Err(:final failure)) {
    messenger.say(_backupProblem(failure));
    return;
  }
  if (!context.mounted) return;
  final sure = await confirm(
    context,
    action: 'Restore',
    text:
        'It replaces all the data on this phone. Podkast closes: open it '
        'again to finish.',
    title: 'Restore this backup?',
  );
  if (!sure) return;
  if (await backups.stageRestore(file) case Err(:final failure)) {
    messenger.say('Restore failed: ${_backupProblem(failure)}');
    return;
  }
  try {
    await playback.stop();
  } finally {
    // The restore waits for the next start: the app must close anyway.
    await appExit();
  }
}
