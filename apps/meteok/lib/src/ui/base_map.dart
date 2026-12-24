/// The base of the maps: Plan IGN in vector tiles, in gray (decision 0011).
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/providers.dart';
import 'package:shared_result/result.dart';

import '../providers.dart';

/// The style `gris` of Plan IGN, from the Géoplateforme, with no key.
const planIgnGray =
    'https://data.geopf.fr/annexes/ressources/vectorTiles/styles/PLAN.IGN/'
    'gris.json';

/// The style of the base map, with its tiles, fonts and icons. With an error,
/// the maps show their data with no base, until the next reading.
final baseMapStyleProvider = FutureProvider<vt.Style?>((ref) async {
  final read = await _planIgn(ref.watch(httpClientProvider));
  if (read case Err(:final failure)) debugPrint(failure.message);
  final style = valueOrThrow(read);
  ref.onDispose(style.dispose);
  return style;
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

/// The style of the base map does not read.
final class BaseMapFailure implements Failure {
  const BaseMapFailure(this.cause);

  final String cause;

  @override
  String get message => 'No base map: $cause';

  @override
  String toString() => message;
}

Future<Result<vt.Style, BaseMapFailure>> _planIgn(http.Client client) async {
  try {
    return Ok(
      await vt.StyleReader(httpClient: client, uri: planIgnGray).read(),
    );
  } on vt.StyleReaderException catch (error) {
    return Err(BaseMapFailure('$error'));
  } on http.ClientException catch (error) {
    return Err(BaseMapFailure('$error'));
  } on IOException catch (error) {
    return Err(BaseMapFailure('$error'));
  } on TimeoutException catch (error) {
    return Err(BaseMapFailure('$error'));
  } on FormatException catch (error) {
    return Err(BaseMapFailure('$error'));
  }
}
