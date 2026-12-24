/// The search of a town by its name: see [PlaceSearchScreen].
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_result/result.dart';

import '../place_name.dart';
import '../providers.dart';
import '../rain/source_failure.dart';
import 'long_wait.dart';

/// A field for the name of a town, and the towns that have it. A tap on a town
/// closes the screen with it.
class PlaceSearchScreen extends ConsumerStatefulWidget {
  const PlaceSearchScreen({super.key});

  /// The wait after the last letter, before the search: one request for a word.
  static const pause = Duration(milliseconds: 300);

  /// Its answer is the town, or null.
  static Route<Town> route() =>
      MaterialPageRoute(builder: (_) => const PlaceSearchScreen());

  @override
  ConsumerState<PlaceSearchScreen> createState() => _PlaceSearchScreenState();
}

/// A [text] in place of the towns, with an [action] if one can help.
class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final Widget? action;

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .start,
      children: [
        Text(text, style: TextTheme.of(context).titleMedium),
        if (action case final action?) ...[const SizedBox(height: 16), action],
      ],
    ),
  );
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(4),
        child: LongWait(
          builder: (_, {required held}) => held
              ? const LinearProgressIndicator()
              : const SizedBox(height: 4),
          run: _asked.isEmpty ? null : _searches,
          waiting: _towns == null,
        ),
      ),
      title: TextField(
        autofocus: true,
        decoration: const InputDecoration(
          border: InputBorder.none,
          hintText: 'Name of a town',
        ),
        onChanged: _changed,
        textInputAction: TextInputAction.search,
      ),
    ),
    body: switch (_towns) {
      Err() => _Message(
        action: FilledButton.tonal(
          onPressed: () => unawaited(_search(_asked)),
          child: const Text('Try again'),
        ),
        text: "Can't search the towns. Check the connection, then try again.",
      ),
      Ok(:final value) when value.isEmpty && _asked.isNotEmpty =>
        const _Message(text: 'No town in France with this name.'),
      Ok(:final value) => ListView(
        children: [
          for (final town in value)
            ListTile(
              leading: const Icon(Icons.place_outlined),
              onTap: () => Navigator.of(context).pop(town),
              subtitle: switch (town.department) {
                final department? => Text('Department $department'),
                null => null,
              },
              title: Text(town.name.value),
            ),
        ],
      ),
      null => const SizedBox.shrink(),
    },
  );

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
    _pause = Timer(PlaceSearchScreen.pause, () => unawaited(_search(name)));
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
