import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/app_flavor.dart';
import 'package:shared_app/providers.dart';
import 'package:shared_language/app_language.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_storage/settings.dart';
import 'package:shared_ui/app_theme.dart';

import 'src/api_key.dart';
import 'src/providers.dart';
import 'src/saved_places.dart';
import 'src/slow_loading.dart';
import 'src/ui/app_logo.dart';
import 'src/ui/rain_colors.dart';
import 'src/ui/rain_screen.dart';
import 'src/ui/texts.dart';

/// The root of the app: its theme and the first screen.
class MeteokApp extends StatelessWidget {
  const MeteokApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      darkTheme: _theme(.dark),
      home: const RainScreen(),
      localizationsDelegates: meteokTextsDelegates,
      supportedLocales: AppLanguage.locales,
      theme: _theme(.light),
      title: appTitle('Meteok'),
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Before the first screen: if not, it asks for a key that is there.
  const secrets = DeviceSecretStorage();
  final settings = SharedPreferencesSettings();
  final portalKey = ApiKeyStore.portal(secrets);
  final rainbowKey = ApiKeyStore.rainbow(secrets);
  final savedPlaces = SavedPlacesStore(settings);
  final (_, _, _, rainProgram, slowLoading) = await (
    portalKey.load(),
    rainbowKey.load(),
    savedPlaces.load(),
    loadRainProgram(),
    SlowLoading.stored(settings),
  ).wait;
  runApp(
    ProviderScope(
      overrides: [
        portalKeyStoreProvider.overrideWithValue(portalKey),
        rainProgramProvider.overrideWithValue(rainProgram),
        rainbowKeyStoreProvider.overrideWithValue(rainbowKey),
        savedPlacesStoreProvider.overrideWithValue(savedPlaces),
        slowLoadingProvider.overrideWith(() => SlowLoading(settings, slowLoading)),
      ],
      retry: noRetry,
      child: const MeteokApp(),
    ),
  );
}

ThemeData _theme(Brightness brightness) {
  return appTheme(
    brightness: brightness,
    seed: AppLogo.color,
  );
}
