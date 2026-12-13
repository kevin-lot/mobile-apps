import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_flavor.dart';

/// The Meteok icon, as on the launcher (sources in `assets/icon/`).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 32});

  static const asset = isDevApp
      ? 'assets/icon/meteok_dev.png'
      : 'assets/icon/meteok.png';

  /// The middle of the gradient of `meteok.svg`: under the icon, its edge
  /// blends in. It is also the seed of the theme. A test checks it.
  static const color = Color(0xFF2A4C7C);

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    asset,
    // Keep the layout if the asset is ever missing.
    errorBuilder: (_, _, _) => Icon(
      Icons.umbrella,
      color: ColorScheme.of(context).primary,
      size: size,
    ),
    filterQuality: .medium,
    height: size,
    semanticLabel: 'Meteok',
    width: size,
  );
}
