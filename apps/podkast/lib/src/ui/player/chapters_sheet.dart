/// The chapters in the full player: the one that plays, and their list.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/chapter.dart';
import '../../playback/playback.dart';
import '../../providers/state.dart';
import '../formatting.dart';
import '../motion.dart';
import 'controls.dart';

/// The chapter that plays, over the seek bar. A tap opens the list of
/// chapters. It unfolds when the chapters come, and takes no room without.
class ChapterLine extends ConsumerWidget {
  const ChapterLine({super.key, required this.playback});

  final Playback playback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasChapters = ref.watch(
      chaptersProvider.select((chapters) => chapters.isNotEmpty),
    );
    final current = ref.watch(currentChapterProvider);
    final duration = motionDuration(context, const Duration(milliseconds: 300));
    return AnimatedSize(
      curve: Curves.easeOutCubic,
      duration: duration,
      child: !hasChapters
          ? const SizedBox(width: double.infinity)
          // The label is the title: the tooltip tells what a tap does.
          : Tooltip(
              message: 'Chapters',
              child: TextButton.icon(
                icon: const Icon(Icons.toc),
                label: AnimatedSwitcher(
                  duration: duration,
                  // The new title rises into place as the old one fades.
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.5),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Text(
                    current?.title ?? 'Chapters',
                    key: ValueKey(current),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                onPressed: () => showChapters(context, playback),
              ),
            ),
    );
  }
}

class _ChapterList extends ConsumerStatefulWidget {
  const _ChapterList({required this.playback});

  final Playback playback;

  @override
  ConsumerState<_ChapterList> createState() => _ChapterListState();
}

class _ChapterListState extends ConsumerState<_ChapterList> {
  /// One line per chapter: the list opens at the one that plays.
  static const _rowHeight = 56.0;

  late final ScrollController _scroll;

  @override
  Widget build(BuildContext context) {
    final chapters = ref.watch(chaptersProvider);
    final current = ref.watch(currentChapterProvider);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ConstrainedBox(
      // Up to about two thirds of the screen: the player shows above it.
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.66,
      ),
      child: ListView.builder(
        controller: _scroll,
        itemBuilder: (context, index) {
          final chapter = chapters[index];
          return ListTile(
            leading: Text(
              formatPosition(chapter.start),
              style: TextStyle(
                color: muted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            onTap: () => _play(chapter),
            selected: chapter == current,
            title: Text(
              chapter.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
        },
        itemCount: chapters.length,
        itemExtent: _rowHeight,
        shrinkWrap: true,
      ),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final chapters = ref.read(chaptersProvider);
    final index = switch (ref.read(currentChapterProvider)) {
      final current? => chapters.indexOf(current),
      null => 0,
    };
    // The chapter before the current one shows too: the list has a context.
    _scroll = ScrollController(
      initialScrollOffset: (index - 1).clamp(0, chapters.length) * _rowHeight,
    );
  }

  Future<void> _play(Chapter chapter) async {
    Navigator.pop(context);
    await seekTo(ref, widget.playback, chapter.start);
  }
}

/// The chapters of the episode in the player, in a sheet: a tap plays from
/// the start of one, on the phone or on the Cast speaker.
Future<void> showChapters(BuildContext context, Playback playback) =>
    showModalBottomSheet<void>(
      builder: (_) => _ChapterList(playback: playback),
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
    );
