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
import 'layer_state.dart';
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
  int get hashCode {
    return Object.hash(address, client, reading);
  }

  @override
  ImageStreamCompleter loadImage(
    AromeImage key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);
  }

  @override
  Future<AromeImage> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture(this);
  }

  @override
  bool operator ==(Object other) {
    return other is AromeImage && address == other.address && client == other.client && reading == other.reading;
  }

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

  void _keep(
    Uint8List bytes,
    String url,
  ) {
    final metadata = CachedMapTileMetadata(
      etag: null,
      lastModified: null,
      staleAt: DateTime.timestamp().add(freshness),
    );
    unawaited(
      cache.putTile(
        bytes: bytes,
        metadata: metadata,
        url: url,
      ),
    );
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
        scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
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
    required this.onState,
    required this.opacity,
    required this.program,
    required this.reading,
    required this.time,
  });

  final MapCachingProvider cache;

  final AromeClient client;

  /// See [MercatorOverlayImage.onState].
  final ValueChanged<LayerState> onState;

  final double opacity;

  /// The shader of the rain.
  final ui.FragmentProgram program;

  /// Another value loads the image again, and keeps the old one.
  final int reading;

  final DateTime time;

  @override
  Widget build(BuildContext context) {
    return AromeZoneLayer(
      builder: (context, zone) => OverlayImageLayer(
        overlayImages: [
          MercatorOverlayImage(
            bounds: zone,
            imageProvider: AromeImage(
              aromeImage(zone, time: time),
              cache: cache,
              client: client,
              reading: reading,
            ),
            onState: onState,
            opacity: opacity,
            program: program,
          ),
        ],
      ),
      onState: onState,
    );
  }
}

/// The layer of [builder], in the zone of AROME that the map shows. Out of it,
/// the model knows nothing: no data to wait for.
class AromeZoneLayer extends StatelessWidget {
  const AromeZoneLayer({
    super.key,
    required this.builder,
    required this.onState,
  });

  final Widget Function(BuildContext context, LatLngBounds zone) builder;

  /// Only for a map out of the zone. Never called in a build.
  final ValueChanged<LayerState> onState;

  @override
  Widget build(BuildContext context) {
    return switch (aromeZone(MapCamera.of(context).visibleBounds)) {
      final zone? => builder(context, zone),
      null => _OutOfZone(onState: onState),
    };
  }
}

/// Shows nothing, and tells the map to wait no more.
class _OutOfZone extends StatefulWidget {
  const _OutOfZone({required this.onState});

  final ValueChanged<LayerState> onState;

  @override
  State<_OutOfZone> createState() {
    return _OutOfZoneState();
  }
}

class _OutOfZoneState extends State<_OutOfZone> {
  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }

  @override
  void initState() {
    super.initState();
    scheduleMicrotask(() {
      if (mounted) widget.onState(.ready);
    });
  }
}
