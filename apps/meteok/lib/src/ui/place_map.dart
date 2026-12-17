/// The frame of each map of the app: the base of Plan IGN around the place,
/// at the zoom of its view. The rain and the temperature put their layers on it.
library;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../place.dart';
import 'base_map.dart';

/// The map around [place], in its middle: the base map, then [layers], then
/// [overlays] above the map. The finger does not move it: the place is where
/// the phone is. It moves with a new place.
class PlaceMap extends StatefulWidget {
  const PlaceMap({
    super.key,
    required this.label,
    required this.layers,
    this.overlays = const [],
    required this.place,
    this.under,
    required this.zoom,
  });

  /// What a screen reader says of the map.
  final String label;

  /// The layers of the map, above its base.
  final List<Widget> layers;

  /// Above the map, at a fixed place: a [Positioned] for each one.
  final List<Widget> overlays;

  final Place place;

  /// Under the map, if not null: a text or a scale.
  final Widget? under;

  final double zoom;

  /// To about 1 km: the noise of the position does not move the map.
  LatLng get center => LatLng(
    (place.latitude * 100).round() / 100,
    (place.longitude * 100).round() / 100,
  );

  @override
  State<PlaceMap> createState() => _PlaceMapState();
}

class _PlaceMapState extends State<PlaceMap> {
  final _map = MapController();

  @override
  Widget build(BuildContext context) {
    final under = widget.under;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Expanded(
          child: Semantics(
            image: true,
            label: widget.label,
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: .circular(12),
                child: Stack(
                  fit: .expand,
                  children: [
                    FlutterMap(
                      mapController: _map,
                      options: MapOptions(
                        backgroundGridOptions: null,
                        initialCenter: widget.center,
                        initialZoom: widget.zoom,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.none,
                        ),
                      ),
                      children: [const BaseMapLayer(), ...widget.layers],
                    ),
                    ...widget.overlays,
                  ],
                ),
              ),
            ),
          ),
        ),
        if (under != null) ...[const SizedBox(height: 8), under],
      ],
    );
  }

  @override
  void didUpdateWidget(PlaceMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.center == oldWidget.center && widget.zoom == oldWidget.zoom) {
      return;
    }
    // The layers follow the map, and it cannot move in a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _map.move(widget.center, widget.zoom);
    });
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }
}
