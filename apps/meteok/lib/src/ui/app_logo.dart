import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/logo_layers.dart';

/// The Meteok icon, as on the launcher (sources in `assets/icon/`).
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 32,
  });

  /// The middle of the gradient of `background.svg`: under the icon, its edge
  /// blends in. It is also the seed of the theme. A test checks it.
  static const color = Color(0xFF2A4C7C);

  final double size;

  @override
  Widget build(BuildContext context) {
    return LogoLayers(label: 'Meteok', size: size);
  }
}
