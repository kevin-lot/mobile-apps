import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/app_lifecycle.dart';

void main() {
  testWidgets(
    'saves when the user leaves, refreshes on the return',
    (
      tester,
    ) async {
      final calls = <String>[];
      final listener = followAppLifecycle(
        refreshFeeds: () async => calls.add('refresh'),
        rescanFolder: () async => calls.add('rescan'),
        saveProgress: () async => calls.add('save'),
      );
      addTearDown(listener.dispose);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      expect(calls, ['save', 'save']);

      calls.clear();
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      expect(calls, ['refresh', 'rescan']);
    },
  );
}
