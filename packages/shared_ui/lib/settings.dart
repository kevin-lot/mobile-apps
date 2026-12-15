/// The frame of the settings of each app.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_version.dart';
import 'layout.dart';
import 'motion.dart';

/// The page of the settings: [children], then the name and the version of
/// the app.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.app,
    required this.children,
    this.target,
  });

  /// The name of the app.
  final String app;

  final List<Widget> children;

  /// The key of the child to show to the user: the page scrolls to it, and it
  /// blinks. Null: none.
  final Key? target;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    // Not a lazy list: the target must exist before the page scrolls to it.
    body: SingleChildScrollView(
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            for (final child in children)
              target != null && child.key == target
                  ? _Target(child: child)
                  : child,
            Padding(
              padding: const .all(screenMargin),
              child: Text(
                '$app $appVersion',
                style: TextTheme.of(context).bodySmall,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The title of a group of settings.
class SettingsSection extends StatelessWidget {
  const SettingsSection(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .fromLTRB(screenMargin, 16, screenMargin, 4),
    child: Text(
      title,
      style: TextTheme.of(context).titleSmall
          ?.copyWith(color: ColorScheme.of(context).primary),
    ),
  );
}

/// Where the data of the app comes from: [lines], each with what the app takes
/// from a service and its site. Some licences ask for this text.
class SourcesSection extends StatelessWidget {
  const SourcesSection(this.lines, {super.key});

  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      const SettingsSection('Sources'),
      ListTile(
        leading: const Icon(Icons.info_outline),
        // As the second line of the other settings.
        title: Text(
          lines.join('\n'),
          style: TextTheme.of(context).bodyMedium
              ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
        ),
        titleAlignment: .top,
      ),
    ],
  );
}

/// The line that the user must see: the page scrolls to it, and its background
/// blinks. With no animations, the background stays for the same time.
class _Target extends StatefulWidget {
  const _Target({required this.child});

  final Widget child;

  @override
  State<_Target> createState() => _TargetState();
}

class _TargetState extends State<_Target> with SingleTickerProviderStateMixin {
  static const _blinks = 3;

  late final _blink = AnimationController(
    // Its time is the same when the system removes the animations.
    animationBehavior: .preserve,
    duration: const Duration(milliseconds: 3000),
    vsync: this,
  );

  /// The page comes in first.
  late final _strength = CurvedAnimation(
    curve: const Interval(0.2, 1),
    parent: _blink,
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _strength,
    builder: (context, child) => Material(
      color: ColorScheme.of(context).secondaryContainer
          .withValues(alpha: _alpha(steady: animationsOff(context))),
      child: child,
    ),
    child: widget.child,
  );

  @override
  void dispose() {
    _strength.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_blink.forward());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          context,
          alignment: 0.5,
          duration: motionDuration(context, Durations.medium4),
        ),
      );
    });
  }

  double _alpha({required bool steady}) {
    if (steady) return _blink.isCompleted ? 0 : 1;
    return math
        .pow(math.sin(math.pi * _blinks * _strength.value), 2)
        .toDouble();
  }
}
