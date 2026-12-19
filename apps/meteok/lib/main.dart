import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_flavor.dart';
import 'package:shared_ui/app_theme.dart';

import 'src/api_key.dart';
import 'src/providers.dart';
import 'src/slow_loading.dart';
import 'src/ui/app_logo.dart';
import 'src/ui/rain_colors.dart';
import 'src/ui/rain_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Before the first screen: if not, it asks for a key that is there.
  final portalKey = ApiKeyStore.portal();
  final rainbowKey = ApiKeyStore.rainbow();
  final (_, _, rainProgram, slowLoading) = await (
    portalKey.load(),
    rainbowKey.load(),
    loadRainProgram(),
    SlowLoading.stored(),
  ).wait;
  runApp(
    ProviderScope(
      overrides: [
        portalKeyStoreProvider.overrideWithValue(portalKey),
        rainProgramProvider.overrideWithValue(rainProgram),
        rainbowKeyStoreProvider.overrideWithValue(rainbowKey),
        slowLoadingProvider.overrideWith(() => SlowLoading(slowLoading)),
      ],
      retry: noRetry,
      child: const MeteokApp(),
    ),
  );
}

ThemeData _theme(Brightness brightness) =>
    appTheme(brightness: brightness, seed: AppLogo.color);

/// The app: one screen, the rain of the next hour where the phone is.
class MeteokApp extends StatelessWidget {
  const MeteokApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    darkTheme: _theme(.dark),
    home: const RainScreen(),
    theme: _theme(.light),
    title: appTitle('Meteok'),
  );
}
