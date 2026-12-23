/// The logo of the app that runs, from the layers of its launcher icon.
library;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/app_flavor.dart';

/// The SVGs of `assets/icon/` of the app, one over the other, as the phone
/// shows them in the launcher.
class LogoLayers extends StatelessWidget {
  const LogoLayers({
    super.key,
    required this.label,
    required this.size,
    this.dev = isDevApp,
  });

  /// The place of the drawing over the DEV band, in parts of the layer: the
  /// same as in `ic_launcher_foreground.xml` of the dev app.
  static const devInsets = EdgeInsets.fromLTRB(0.19, 0.08, 0.19, 0.30);

  /// With the DEV band, as the dev app.
  final bool dev;

  /// What a screen reader says.
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    // Android shows the 72 dp in the middle of the 108 of a layer.
    final layer = size * 108 / 72;
    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: .circular(size * 0.22),
          child: SizedBox.square(
            dimension: size,
            child: OverflowBox(
              maxHeight: layer,
              maxWidth: layer,
              child: Stack(
                fit: .expand,
                children: [
                  SvgPicture.asset('assets/icon/background.svg'),
                  Padding(
                    padding: dev ? devInsets * layer : EdgeInsets.zero,
                    child: SvgPicture.asset('assets/icon/foreground.svg'),
                  ),
                  if (dev)
                    SvgPicture.asset(
                      'assets/dev_band.svg',
                      package: 'shared_ui',
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
