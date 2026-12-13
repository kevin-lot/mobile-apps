/// An image in latitude and longitude, on a map in Mercator.
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// An image with its place: an old image keeps its own one.
typedef _Placed = ({LatLngBounds bounds, ImageInfo image});

/// An image with as many pixels for each degree (EPSG:4326), in an
/// [OverlayImageLayer]. [OverlayImage] puts its corners at their place, but it
/// stretches the pixels between them. This one puts each slice at its place.
class MercatorOverlayImage extends BaseOverlayImage {
  const MercatorOverlayImage({
    super.key,
    required this.bounds,
    required super.imageProvider,
    super.filterQuality,
    this.onError,
    this.onLoaded,
    super.opacity,
  });

  final LatLngBounds bounds;

  /// The image did not load, and no old one shows the same [bounds]. Never in a
  /// build.
  final VoidCallback? onError;

  /// The image is there. Never in a build.
  final VoidCallback? onLoaded;

  @override
  Widget build(BuildContext context) => layout(context, child: _Slices(this));

  @override
  Widget layout(BuildContext context, {required Widget child}) =>
      Positioned.fill(child: child);
}

class _Slices extends StatefulWidget {
  const _Slices(this.overlay);

  final MercatorOverlayImage overlay;

  @override
  State<_Slices> createState() => _SlicesState();
}

class _SlicesPainter extends CustomPainter {
  const _SlicesPainter({
    required this.bounds,
    required this.camera,
    required this.filterQuality,
    required this.image,
    required this.opacity,
  });

  /// The height of a slice, in pixels of the image.
  static const _height = 10;

  final LatLngBounds bounds;

  final MapCamera camera;

  final FilterQuality filterQuality;

  final ui.Image image;

  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Color.fromRGBO(0, 0, 0, opacity)
      ..filterQuality = filterQuality
      // The slices touch: smooth sides would draw a line between them.
      ..isAntiAlias = false;
    final degrees = (bounds.north - bounds.south) / image.height;
    for (var top = 0; top < image.height; top += _height) {
      final bottom = (top + _height).clamp(0, image.height);
      canvas.drawImageRect(
        image,
        Rect.fromLTRB(0, top * 1.0, image.width * 1.0, bottom * 1.0),
        Rect.fromPoints(
          _onMap(LatLng(bounds.north - top * degrees, bounds.west)),
          _onMap(LatLng(bounds.north - bottom * degrees, bounds.east)),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SlicesPainter old) =>
      bounds != old.bounds ||
      camera != old.camera ||
      filterQuality != old.filterQuality ||
      image != old.image ||
      opacity != old.opacity;

  Offset _onMap(LatLng point) =>
      camera.projectAtZoom(point) - camera.pixelOrigin;
}

class _SlicesState extends State<_Slices> {
  late final _listener = ImageStreamListener(_show, onError: _fail);

  _Placed? _placed;

  ImageStream? _stream;

  @override
  Widget build(BuildContext context) => switch (_placed) {
    null => const SizedBox.shrink(),
    (:final bounds, :final image) => CustomPaint(
      painter: _SlicesPainter(
        bounds: bounds,
        camera: MapCamera.of(context),
        filterQuality: widget.overlay.filterQuality,
        image: image.image,
        opacity: widget.overlay.opacity,
      ),
    ),
  };

  @override
  void didUpdateWidget(_Slices oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.overlay.imageProvider != oldWidget.overlay.imageProvider) {
      _load();
    }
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
    _placed = (bounds: widget.overlay.bounds, image: image);
    // The image can be there already: then a build follows.
    if (!synchronousCall) setState(() {});
    _tell(widget.overlay.onLoaded);
  }

  void _tell(VoidCallback? callback) => scheduleMicrotask(() {
    if (mounted) callback?.call();
  });
}
