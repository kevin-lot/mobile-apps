/// The icons of the rain screen: the state, the level and the time.
library;

import 'package:material_ui/material_ui.dart';

import '../rain/rain_forecast.dart';

/// The color of [level]: stronger rain is darker.
Color levelColor(RainLevel level, ColorScheme colors) =>
    switch ((level, colors.brightness)) {
      (RainLevel.dry, _) => colors.outlineVariant,
      (RainLevel.heavy, Brightness.dark) => const Color(0xFF2070C8),
      (RainLevel.heavy, Brightness.light) => const Color(0xFF0C447C),
      (RainLevel.light, Brightness.dark) => const Color(0xFFB5D4F4),
      (RainLevel.light, Brightness.light) => const Color(0xFF85B7EB),
      (RainLevel.moderate, Brightness.dark) => const Color(0xFF5B9FE3),
      (RainLevel.moderate, Brightness.light) => const Color(0xFF378ADD),
    };

/// The height of one line of [style], with the text size of the phone.
double lineHeight(BuildContext context, TextStyle style) =>
    (MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!)
        .ceilToDouble();

/// The icon of the headline: a cloud with no rain, an umbrella for the
/// rain to come, a drop for the rain now.
IconData summaryIcon(RainSummary summary) => switch (summary) {
  ForecastEnded() => Icons.update,
  NoRain() => Icons.wb_cloudy_outlined,
  RainNow() => Icons.water_drop,
  RainSoon() => Icons.umbrella,
};

/// The level of [summary]: the rain to come or the rain now.
RainLevel summaryLevel(RainSummary summary) => switch (summary) {
  ForecastEnded() || NoRain() => RainLevel.dry,
  RainNow(:final level) || RainSoon(:final level) => level,
};

/// A fact beside the headline, for example its time. A screen reader says
/// [words].
class InfoChip extends StatelessWidget {
  const InfoChip({
    super.key,
    required this.icon,
    required this.text,
    required this.words,
  });

  static const _padding = EdgeInsets.symmetric(horizontal: 10, vertical: 4);

  final IconData icon;

  final String text;

  final String words;

  /// Its height, with the text size of the phone.
  static double heightOf(BuildContext context) =>
      lineHeight(context, TextTheme.of(context).titleMedium!) +
      _padding.vertical;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return Semantics(
      label: words,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: .circular(16),
            color: colors.secondaryContainer,
          ),
          child: Padding(
            padding: _padding,
            child: Row(
              mainAxisSize: .min,
              children: [
                Icon(icon, color: colors.onSecondaryContainer, size: 18),
                const SizedBox(width: 4),
                Text(
                  text,
                  style: TextTheme.of(context).titleMedium
                      ?.copyWith(color: colors.onSecondaryContainer),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
