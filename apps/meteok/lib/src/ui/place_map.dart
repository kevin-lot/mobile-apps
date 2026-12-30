/// The frame of each map of the app: the base of Plan IGN around the place,
/// at the zoom of its view. The rain and the temperature put their layers on it.
library;

import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/motion.dart';

import '../place.dart';
import 'base_map.dart';
import 'layer_state.dart';
import 'long_wait.dart';
import 'view_skeleton.dart';

/// The refreshes that the user asked for: their number, and if the last one
/// still runs.
extension type const HandRefresh._(({int count, bool runs}) _value) {
  const HandRefresh({required int count, required bool runs})
    : this._((count: count, runs: runs));

  int get count => _value.count;

  bool get runs => _value.runs;
}

/// No refresh by hand yet.
const HandRefresh noRefresh = HandRefresh(count: 0, runs: false);

/// The map around [place]: the base, [layers], then [overlays]. A new place
/// moves it. The loader covers it until the base and the layers show together.
class PlaceMap extends ConsumerStatefulWidget {
  const PlaceMap({
    super.key,
    required this.label,
    required this.layers,
    required this.place,
    required this.state,
    required this.zoom,
    this.overlays = const [],
    this.refresh = noRefresh,
    this.under,
  });

  /// What a screen reader says of the map.
  final String label;

  /// The layers of the map, above its base.
  final List<Widget> layers;

  /// Above the map, at a fixed place: a [Positioned] for each one.
  final List<Widget> overlays;

  final Place place;

  /// The last refresh by hand: the loader covers the map again.
  final HandRefresh refresh;

  /// The one of the layers. Nothing holds the loader over a problem.
  final LayerState state;

  /// Under the map, if not null: a text or a scale.
  final Widget? under;

  final double zoom;

  /// To about 1 km: the noise of the position does not move the map.
  LatLng get center => LatLng(
    (place.latitude.value * 100).round() / 100,
    (place.longitude.value * 100).round() / 100,
  );

  @override
  ConsumerState<PlaceMap> createState() => _PlaceMapState();
}

class _PlaceMapState extends ConsumerState<PlaceMap> {
  final _map = MapController();

  /// The moves to a new center that did not end. Before their end, the layers
  /// are the ones of the old place.
  var _moves = 0;

  /// Once shown, the map stays until a refresh by hand: if not, new data
  /// replaces the old one on it.
  var _shown = false;

  @override
  Widget build(BuildContext context) {
    final under = widget.under;
    // With no style, the layers show with no base.
    final base = ref.watch(baseMapStyleProvider);
    final ready =
        widget.state != .loads &&
        _moves == 0 &&
        !widget.refresh.runs &&
        (base.hasValue || base.hasError);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Expanded(
          child: Semantics(
            image: true,
            label: widget.label,
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: cardRadius,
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
                    // Over the map, not instead of it: the layers load under.
                    // It fades out, then leaves the tree: it stops its wave.
                    IgnorePointer(
                      child: LongWait(
                        builder: (context, {required held}) {
                          final failed = ready && widget.state == .failed;
                          if (!held || failed) _shown = true;
                          return AnimatedSwitcher(
                            duration: motionDuration(
                              context,
                              const Duration(milliseconds: 200),
                            ),
                            child: _shown
                                ? const SizedBox.shrink()
                                : const MapSkeleton(),
                          );
                        },
                        run: widget.refresh.count,
                        waiting: !ready,
                      ),
                    ),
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
    if (widget.refresh.count != oldWidget.refresh.count) _shown = false;
    if (widget.center == oldWidget.center && widget.zoom == oldWidget.zoom) {
      return;
    }
    _moves++;
    // The layers follow the map, and it cannot move in a build.
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_move()));
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _move() async {
    if (!mounted) return;
    _map.move(widget.center, widget.zoom);
    // In the next frame, the layers tell if they load.
    final binding = WidgetsBinding.instance..scheduleFrame();
    await binding.endOfFrame;
    if (mounted) setState(() => _moves--);
  }
}
