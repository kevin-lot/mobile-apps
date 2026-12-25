/// The layer of the rain of AROME: it loads its image, and draws it.
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/providers.dart';
import 'package:shared_result/result.dart';

import '../rain/arome.dart';
import '../rain/source_failure.dart';
import 'mercator_overlay_image.dart';

/// An image of AROME, from the disk cache of flutter_map or from its server.
/// Another [reading] asks the disk again: there, the image has an end.
@immutable
class AromeImage extends ImageProvider<AromeImage> {
  const AromeImage(
    this.address, {
    required this.cache,
    required this.client,
    required this.reading,
  });

  /// The server gives no end, and flutter_map would keep the image for 7 days.
  /// A new run of the model comes each 3 hours.
  static const freshness = Duration(hours: 1);

  final Uri address;

  final MapCachingProvider cache;

  final AromeClient client;

  final int reading;

  @override
  int get hashCode => Object.hash(address, client, reading);

  @override
  ImageStreamCompleter loadImage(AromeImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  @override
  Future<AromeImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  bool operator ==(Object other) =>
      other is AromeImage &&
      address == other.address &&
      client == other.client &&
      reading == other.reading;

  Future<Result<Uint8List, SourceFailure>> _bytes() async {
    if (!cache.isSupported) return client.image(address);
    final url = '$address';
    final kept = await _kept(url);
    // The app can stop while the disk writes: a part of an image is no image.
    if (kept != null && !kept.metadata.isStale && isPng(kept.bytes)) {
      return Ok(kept.bytes);
    }
    final image = await client.image(address);
    if (image case Ok(value: final bytes)) _keep(bytes, url);
    return image;
  }

  void _keep(Uint8List bytes, String url) {
    final metadata = CachedMapTileMetadata(
      etag: null,
      lastModified: null,
      staleAt: DateTime.timestamp().add(freshness),
    );
    unawaited(cache.putTile(bytes: bytes, metadata: metadata, url: url));
  }

  Future<CachedMapTile?> _kept(String url) async {
    try {
      return await cache.getTile(url);
    } on CachedMapTileReadFailure {
      // The new image replaces it.
      return null;
    }
  }

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    var loaded = false;
    try {
      final bytes = valueOrThrow(await _bytes());
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final codec = await decode(buffer);
      loaded = true;
      return codec;
    } finally {
      // If not, the next layer gets this failure, and not a new try.
      if (!loaded) {
        scheduleMicrotask(
          () => PaintingBinding.instance.imageCache.evict(this),
        );
      }
    }
  }
}

/// The rain of AROME at [time], on the part of the map that shows.
class AromeLayer extends StatelessWidget {
  const AromeLayer({
    super.key,
    required this.cache,
    required this.client,
    required this.onError,
    required this.onLoaded,
    required this.onLoads,
    required this.opacity,
    required this.program,
    required this.reading,
    required this.time,
  });

  final MapCachingProvider cache;

  final AromeClient client;

  final VoidCallback onError;

  final VoidCallback onLoaded;

  /// The image of a new part of the map loads: the old one does not cover it.
  final VoidCallback onLoads;

  final double opacity;

  /// The shader of the rain.
  final ui.FragmentProgram program;

  /// Another value loads the image again, and keeps the old one.
  final int reading;

  final DateTime time;

  @override
  Widget build(BuildContext context) {
    final zone = aromeZone(MapCamera.of(context).visibleBounds);
    if (zone == null) return _OutOfZone(onLoaded: onLoaded);
    return OverlayImageLayer(
      overlayImages: [
        MercatorOverlayImage(
          bounds: zone,
          imageProvider: AromeImage(
            aromeImage(zone, time: time),
            cache: cache,
            client: client,
            reading: reading,
          ),
          onError: onError,
          onLoaded: onLoaded,
          onLoads: onLoads,
          opacity: opacity,
          program: program,
        ),
      ],
    );
  }
}

/// The model knows nothing here: no image to wait for.
class _OutOfZone extends StatefulWidget {
  const _OutOfZone({required this.onLoaded});

  final VoidCallback onLoaded;

  @override
  State<_OutOfZone> createState() => _OutOfZoneState();
}

class _OutOfZoneState extends State<_OutOfZone> {
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();

  @override
  void initState() {
    super.initState();
    scheduleMicrotask(() {
      if (mounted) widget.onLoaded();
    });
  }
}
