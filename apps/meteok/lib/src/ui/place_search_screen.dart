/// The search of a town by its name: see [PlaceSearchScreen].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/content_message.dart';
import 'package:shared_ui/typed_search.dart';

import '../place_name.dart';
import '../providers.dart';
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
  final _typedSearch = TypedSearch(
    minLength: 2,
    pause: PlaceSearchScreen.pause,
  );

  /// How many searches started: each has its loading animation.
  var _searches = 0;

  @override
  Widget build(BuildContext context) {
    final query = _typedSearch.query;
    final towns = query == null ? null : ref.watch(townsProvider(query));
    return Scaffold(
      appBar: AppBar(
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LongWait(
            builder: (_, {required held}) => held ? const LinearProgressIndicator() : const SizedBox(height: 4),
            run: query == null ? null : _searches,
            waiting: towns?.isLoading ?? false,
          ),
        ),
        title: TextField(
          autofocus: true,
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: context.texts.nameOfTown,
          ),
          onChanged: _typedSearch.type,
          onSubmitted: _typedSearch.submit,
          textInputAction: TextInputAction.search,
        ),
      ),
      body: switch (towns) {
        // Also a new try: the old problem does not stay.
        null || AsyncValue(isLoading: true) => const SizedBox.shrink(),
        AsyncData(:final value) when value.isEmpty => ContentMessage(
          icon: Icons.search_off,
          text: context.texts.noTown,
        ),
        AsyncData(:final value) => ListView(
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
        _ => ContentMessage.failed(
          onRetry: _tryAgain,
          text: context.texts.noTownSearch,
        ),
      },
    );
  }

  @override
  void dispose() {
    _typedSearch.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _typedSearch.addListener(_searchStarted);
  }

  void _searchStarted() {
    setState(() => _searches++);
  }

  void _tryAgain() {
    final query = _typedSearch.query;
    if (query == null) return;
    ref.invalidate(townsProvider(query));
    _searchStarted();
  }
}
