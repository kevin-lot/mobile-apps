/// The settings: the places, the keys, the display, and the sources of the
/// data.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/app_flavor.dart';
import 'package:shared_ui/language_tile.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/settings.dart';
import 'package:shared_ui/tips_page.dart';

import '../key_source.dart';
import '../providers.dart';
import '../slow_loading.dart';
import 'keys_screen.dart';
import 'places_screen.dart';
import 'texts.dart';
import 'tips/tips_screen.dart';

/// The logo of the first screen opens it.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const SettingsScreen());
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPage(
      app: appTitle('Meteok'),
      // Rainbow and the Licence Ouverte ask for the source. Plan IGN may use
      // OpenStreetMap out of France: IGN does not tell.
      sources: [
        context.texts.sourceRainbow,
        context.texts.sourceMaps,
        context.texts.sourcePlaceNames,
        context.texts.sourceBaseMap,
        context.texts.sourceOpenStreetMap,
      ],
      children: [
        const TipsTile(app: 'Meteok', route: TipsScreen.route),
        SectionHeading(context.texts.sectionPlaces),
        const _PlacesTile(),
        SectionHeading(context.texts.sectionOnline),
        const _KeysTile(),
        SectionHeading(context.texts.sectionDisplay),
        const LanguageTile(),
        const _SlowLoadingTile(),
      ],
    );
  }
}

/// The keys of the sources, and which ones are set. A tap opens their page.
class _KeysTile extends ConsumerWidget {
  const _KeysTile();

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    String state(
      KeySource source, {
      required bool isSet,
    }) {
      return isSet ? context.texts.keySet(source: source.label) : context.texts.keyNotSet(source: source.label);
    }

    return ListTile(
      leading: const Icon(Icons.key),
      onTap: () => Navigator.of(context).push(KeysScreen.route()),
      subtitle: Text(
        [
          state(
            .rainbow,
            isSet: ref.watch(rainbowKeyProvider) != null,
          ),
          state(
            .portal,
            isSet: ref.watch(portalKeyProvider) != null,
          ),
        ].join(' · '),
      ),
      title: Text(context.texts.apiKeys),
    );
  }
}

class _PlacesTile extends ConsumerWidget {
  const _PlacesTile();

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final count = ref.watch(savedPlacesProvider).length;
    return ListTile(
      leading: const Icon(Icons.place_outlined),
      onTap: () => Navigator.of(context).push(PlacesScreen.route()),
      subtitle: Text(context.texts.savedPlacesCount(count: count)),
      title: Text(context.texts.savedPlaces),
    );
  }
}

class _SlowLoadingTile extends ConsumerWidget {
  const _SlowLoadingTile();

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    return SwitchListTile(
      onChanged: (on) => unawaited(ref.read(slowLoadingProvider.notifier).change(on: on)),
      secondary: const Icon(Icons.slow_motion_video),
      subtitle: Text(context.texts.slowLoadingText(seconds: SlowLoading.shortest.inSeconds)),
      title: Text(context.texts.slowLoading),
      value: ref.watch(slowLoadingProvider),
    );
  }
}
