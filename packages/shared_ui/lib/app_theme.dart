/// The theme of the apps: only the seed of the colors changes.
library;

import 'package:material_ui/material_ui.dart';

import 'layout.dart';
import 'motion.dart';

/// The new screen fades in from the right, as on Android 14; predictive back
/// stays.
const pageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: ReducibleTransitions(PredictiveBackPageTransitionsBuilder()),
  },
);

/// The handle of [sheetTheme].
const sheetHandleSize = Size(32, 4);

/// The frame of the sheets, from the bottom and from the left: the corners
/// and the handle. Their colours come from the colour scheme.
const sheetTheme = BottomSheetThemeData(
  dragHandleSize: sheetHandleSize,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(28),
    ),
  ),
);

/// Above the finger: below, the thumb hides them. Below only when there is
/// no room above, for example in the top bar.
const tooltips = TooltipThemeData(preferBelow: false, verticalOffset: 32);

/// The colors of the app. They stay when a part of a page takes other colors,
/// for example the ones of a podcast: design/decision/0006-design-system.md.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({required this.brand});

  /// The primary color of the app, from its seed: the section titles.
  final Color brand;

  @override
  int get hashCode {
    return brand.hashCode;
  }

  /// The colors of the app around [context]. Without [appTheme]: the primary
  /// color of the theme.
  static AppColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppColors>() ?? AppColors(brand: theme.colorScheme.primary);
  }

  @override
  AppColors copyWith({Color? brand}) {
    return AppColors(brand: brand ?? this.brand);
  }

  @override
  AppColors lerp(
    AppColors? other,
    double t,
  ) {
    return other == null ? this : AppColors(brand: Color.lerp(brand, other.brand, t) ?? other.brand);
  }

  @override
  bool operator ==(Object other) {
    return other is AppColors && other.brand == brand;
  }
}

/// [inner]'s transitions, none when the system removes animations.
class ReducibleTransitions extends PageTransitionsBuilder {
  const ReducibleTransitions(this.inner);

  final PageTransitionsBuilder inner;

  @override
  DelegatedTransitionBuilder? get delegatedTransition {
    final delegated = inner.delegatedTransition;
    if (delegated == null) return null;
    return (context, animation, secondaryAnimation, allowSnapshotting, child) {
      if (animationsOff(context)) return child;
      return delegated(
        context,
        animation,
        secondaryAnimation,
        allowSnapshotting,
        child,
      );
    };
  }

  @override
  Duration get reverseTransitionDuration {
    return inner.reverseTransitionDuration;
  }

  @override
  Duration get transitionDuration {
    return inner.transitionDuration;
  }

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (animationsOff(context)) return child;
    return inner.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

/// The theme of an app, with its own color: [seed].
ThemeData appTheme({
  required Brightness brightness,
  required Color seed,
}) {
  final colors = ColorScheme.fromSeed(brightness: brightness, seedColor: seed);
  return ThemeData(
    bottomSheetTheme: sheetTheme,
    colorScheme: colors,
    extensions: [AppColors(brand: colors.primary)],
    navigationBarTheme: const NavigationBarThemeData(height: bottomBarHeight),
    pageTransitionsTheme: pageTransitions,
    tooltipTheme: tooltips,
  );
}
