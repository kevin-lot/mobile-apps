/// The base of the maps: Plan IGN in vector tiles, in gray (decision 0011).
library;

import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';

/// The style `gris` of Plan IGN, from the Géoplateforme, with no key.
const planIgnGray =
    'https://data.geopf.fr/annexes/ressources/vectorTiles/styles/PLAN.IGN/'
    'gris.json';

/// The style of the base map, with its tiles, fonts and icons. With an error,
/// the maps show their data with no base, until the next reading.
final baseMapStyleProvider = FutureProvider<vt.Style?>((ref) async {
  try {
    final style = await vt.StyleReader(
      httpClient: ref.watch(httpClientProvider),
      uri: planIgnGray,
    ).read();
    ref.onDispose(style.dispose);
    return style;
  } on Exception catch (e) {
    debugPrint('No base map: $e');
    rethrow;
  }
});

/// The base map, under the layers of a map. Nothing while its style loads.
class BaseMapLayer extends ConsumerWidget {
  const BaseMapLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(baseMapStyleProvider).value) {
        final style? => vt.VectorTileLayer(
          glyphs: style.glyphs,
          rasterSources: style.rasterSources,
          sprites: style.sprites,
          theme: style.theme,
          // The map is fixed: the tiles show at once.
          tileFadeDuration: Duration.zero,
          tileProviders: style.providers,
        ),
        null => const SizedBox.shrink(),
      };
}
