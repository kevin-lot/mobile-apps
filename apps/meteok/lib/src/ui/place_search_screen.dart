/// The search of a town by its name: see [PlaceSearchScreen].
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/content_message.dart';

import '../place_name.dart';
import '../providers.dart';
import '../rain/source_failure.dart';
import 'long_wait.dart';
import 'texts.dart';

/// A field for the name of a town, and the towns that have it. A tap on a town
/// closes the screen with it.
class PlaceSearchScreen extends ConsumerStatefulWidget {
  const PlaceSearchScreen({super.key});

  /// The wait after the last letter, before the search: one request for a word.
  static const pause = Duration(milliseconds: 300);

  /// Its answer is the town, or null.
  static Route<Town> route() {
    return MaterialPageRoute(builder: (_) => const PlaceSearchScreen());
  }

  @override
  ConsumerState<PlaceSearchScreen> createState() {
    return _PlaceSearchScreenState();
  }
}

class _PlaceSearchScreenState extends ConsumerState<PlaceSearchScreen> {
  /// The text of the last search: an older answer comes too late.
  var _asked = '';

  /// How many searches started: each has its loading animation.
  var _searches = 0;

  /// Null during a search.
  Result<List<Town>, SourceFailure>? _towns = const Ok([]);

  Timer? _pause;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LongWait(
            builder: (_, {required held}) => held ? const LinearProgressIndicator() : const SizedBox(height: 4),
            run: _asked.isEmpty ? null : _searches,
            waiting: _towns == null,
          ),
        ),
        title: TextField(
          autofocus: true,
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: context.texts.nameOfTown,
          ),
          onChanged: _changed,
          textInputAction: TextInputAction.search,
        ),
      ),
      body: switch (_towns) {
        Err() => ContentMessage.failed(
          onRetry: () => unawaited(_search(_asked)),
          text: context.texts.noTownSearch,
        ),
        Ok(:final value) when value.isEmpty && _asked.isNotEmpty => ContentMessage(
          icon: Icons.search_off,
          text: context.texts.noTown,
        ),
        Ok(:final value) => ListView(
          children: [
            for (final town in value)
              ListTile(
                leading: const Icon(Icons.place_outlined),
                onTap: () => Navigator.of(context).pop(town),
                subtitle: switch (town.department) {
                  final department? => Text(context.texts.department(code: '$department')),
                  null => null,
                },
                title: Text(town.name.value),
              ),
          ],
        ),
        null => const SizedBox.shrink(),
      },
    );
  }

  @override
  void dispose() {
    _pause?.cancel();
    super.dispose();
  }

  void _changed(String text) {
    _pause?.cancel();
    final name = text.trim();
    // One letter gives too many towns.
    if (name.length < 2) {
      setState(() {
        _asked = '';
        _towns = const Ok([]);
      });
      return;
    }
    _pause = Timer(
      PlaceSearchScreen.pause,
      () => unawaited(_search(name)),
    );
  }

  Future<void> _search(String name) async {
    setState(() {
      _asked = name;
      _searches++;
      _towns = null;
    });
    final towns = await searchTowns(name, ref.read(httpClientProvider));
    if (!mounted || _asked != name) return;
    setState(() => _towns = towns);
  }
}
