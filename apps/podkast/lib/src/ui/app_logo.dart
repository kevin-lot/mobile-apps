import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_flavor.dart';
import 'package:shared_ui/spinning_refresh.dart';

/// The Podkast icon, as on the launcher (sources in `assets/icon/`).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 32});

  static const asset = isDevApp
      ? 'assets/icon/podkast_dev.png'
      : 'assets/icon/podkast.png';

  /// The middle of the gradient of `podkast.svg`: under the icon, its edge
  /// blends in. A test checks it against the SVG.
  static const color = Color(0xFF5E35B1);

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      // Keep the layout if the asset is ever missing.
      errorBuilder: (_, _, _) => Icon(
        Icons.podcasts,
        color: Theme.of(context).colorScheme.primary,
        size: size,
      ),
      filterQuality: FilterQuality.medium,
      height: size,
      semanticLabel: 'Podkast',
      width: size,
    );
  }
}

/// The loader of the app: its icon in the disc of [SpinningRefresh].
class LogoRefresh extends StatelessWidget {
  const LogoRefresh({
    super.key,
    required this.child,
    this.onRefresh,
    this.refreshing = false,
  });

  final Widget child;

  /// What a pull does: no pull when null.
  final RefreshCallback? onRefresh;

  /// A wait that the user did not pull, for example the first one.
  final bool refreshing;

  @override
  Widget build(BuildContext context) => SpinningRefresh(
    // The icon fills the disc: its gradient reaches the edge.
    color: AppLogo.color,
    mark: const AppLogo(size: SpinningRefresh.size),
    onRefresh: onRefresh,
    refreshing: refreshing,
    child: child,
  );
}
