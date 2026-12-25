/// An image of AROME, in latitude and longitude, on a map in Mercator.
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

import '../place.dart';
import 'rain_colors.dart';

/// An image with its place: an old image keeps its own one.
extension type const _Placed._(
  ({LatLngBounds bounds, ImageInfo image}) _value,
) {
  const _Placed({required LatLngBounds bounds, required ImageInfo image})
    : this._((bounds: bounds, image: image));

  LatLngBounds get bounds => _value.bounds;

  ImageInfo get image => _value.image;
}

/// An image of AROME for an [OverlayImageLayer], in the colors of the app, each
/// row at its place. [OverlayImage] stretches the pixels between the corners.
class MercatorOverlayImage extends BaseOverlayImage {
  const MercatorOverlayImage({
    super.key,
    required this.bounds,
    required super.imageProvider,
    required this.program,
    this.onError,
    this.onLoaded,
    this.onLoads,
    super.opacity,
  });

  final LatLngBounds bounds;

  /// The image did not load, and no old one shows the same [bounds]. Never in a
  /// build.
  final VoidCallback? onError;

  /// The image is there. Never in a build.
  final VoidCallback? onLoaded;

  /// The image loads, and no old one shows the same [bounds]. Never in a build.
  final VoidCallback? onLoads;

  final ui.FragmentProgram program;

  @override
  Widget build(BuildContext context) =>
      layout(context, child: _PlacedImage(this));

  @override
  Widget layout(BuildContext context, {required Widget child}) =>
      Positioned.fill(child: child);
}

class _PlacedImage extends StatefulWidget {
  const _PlacedImage(this.overlay);

  final MercatorOverlayImage overlay;

  @override
  State<_PlacedImage> createState() => _PlacedImageState();
}

class _PlacedImageState extends State<_PlacedImage> {
  late final _listener = ImageStreamListener(_show, onError: _fail);

  _Placed? _placed;

  ImageStream? _stream;

  @override
  Widget build(BuildContext context) {
    final placed = _placed;
    if (placed == null) return const SizedBox.shrink();
    final _Placed(:bounds, :image) = placed;
    final camera = MapCamera.of(context);
    return CustomPaint(
      painter: RainPainter(
        format: AromeFormat(
          north: Latitude(bounds.north),
          south: Latitude(bounds.south),
        ),
        image: image.image,
        opacity: widget.overlay.opacity,
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
        program: widget.overlay.program,
        zone: Rect.fromPoints(
          camera.projectAtZoom(bounds.northWest) - camera.pixelOrigin,
          camera.projectAtZoom(bounds.southEast) - camera.pixelOrigin,
        ),
      ),
    );
  }

  @override
  void didUpdateWidget(_PlacedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.overlay.imageProvider != oldWidget.overlay.imageProvider) {
      _load();
    }
    if (widget.overlay.bounds != oldWidget.overlay.bounds) _tellLoads();
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _placed?.image.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
    _tellLoads();
  }

  void _fail(Object error, StackTrace? stackTrace) {
    final placed = _placed;
    if (placed?.bounds == widget.overlay.bounds) return;
    // The image of another place: the rest of the map would look dry.
    placed?.image.dispose();
    _placed = null;
    _tell(() {
      setState(() {});
      widget.overlay.onError?.call();
    });
  }

  void _load() {
    _stream?.removeListener(_listener);
    _stream = widget.overlay.imageProvider.resolve(ImageConfiguration.empty)
      ..addListener(_listener);
  }

  void _show(ImageInfo image, bool synchronousCall) {
    _placed?.image.dispose();
    _placed = _Placed(bounds: widget.overlay.bounds, image: image);
    // The image can be there already: then a build follows.
    if (!synchronousCall) setState(() {});
    _tell(widget.overlay.onLoaded);
  }

  void _tell(VoidCallback? callback) => scheduleMicrotask(() {
    if (mounted) callback?.call();
  });

  /// Not when the image was there already.
  void _tellLoads() {
    if (_placed?.bounds != widget.overlay.bounds) _tell(widget.overlay.onLoads);
  }
}
