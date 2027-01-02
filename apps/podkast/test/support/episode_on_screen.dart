/// An episode in a list of the app, as the user sees it and touches it.
/// Only this file knows how its row is built.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/podcast/episode_tile.dart';
import 'package:podkast/src/ui/progress_play_button.dart';
import 'package:shared_testing/support/frames_tester.dart';

class EpisodeOnScreen {
  const EpisodeOnScreen(
    this._tester,
    this._title,
  );

  final WidgetTester _tester;

  final String _title;

  /// Selected, or in the player when nothing is selected.
  bool get isHighlighted {
    return _tester.widget<ListTile>(inRow(find.byType(ListTile))).selected;
  }

  /// The icon of the play button, with the listened share.
  ProgressPlayIcon get progressIcon {
    return _tester.widget(inRow(find.byType(ProgressPlayIcon)));
  }

  Finder get row {
    return find.ancestor(
      matching: find.byType(EpisodeTile),
      of: find.text(_title),
    );
  }

  Finder inRow(Finder matching) {
    return find.descendant(matching: matching, of: row);
  }

  Future<void> longPress() async {
    await _tester.longPress(inRow(find.text(_title)));
    await _tester.settle();
  }

  Future<void> openMenu() async {
    await _tester.tap(inRow(find.byTooltip('More')));
    await _tester.settle();
  }

  /// From the mini player: the episode must be in it.
  Future<void> openPlayer() async {
    await _tester.tap(
      find.descendant(
        matching: find.text(_title),
        of: find.byType(MiniPlayer),
      ),
    );
    await _tester.settle();
    expect(
      find.byType(PlayerScreen),
      findsOneWidget,
    );
  }

  Future<void> pickFromMenu(String item) async {
    await openMenu();
    await _tester.tap(find.text(item));
    await _tester.settle();
  }

  /// Plays, pauses, or selects while the list has a selection.
  Future<void> tap() async {
    await _tester.tap(inRow(find.text(_title)));
    await _tester.settle();
  }
}

extension EpisodesOnScreen on WidgetTester {
  EpisodeOnScreen episode(String title) {
    return EpisodeOnScreen(this, title);
  }
}
