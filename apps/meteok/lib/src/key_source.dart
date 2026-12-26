/// The sources that ask for a key of the user: see [KeySource].
library;

import 'package:shared_storage/secret_storage.dart';

/// A source of the weather that answers only to a key.
enum KeySource {
  /// The API portal of Météo-France: the maps, and the temperature of now.
  portal(
    header: 'apikey',
    label: 'Météo-France',
    stored: SecretName('meteo_france_portal_key'),
  ),

  /// The forecasts, and the map of now.
  rainbow(
    header: 'Ocp-Apim-Subscription-Key',
    label: 'Rainbow',
    stored: SecretName('rainbow_key'),
  );

  const KeySource({
    required this.header,
    required this.label,
    required this.stored,
  });

  /// The header of the key. Never in the address: an error shows the address.
  final String header;

  /// Its name for the user.
  final String label;

  /// The name of the key in the storage. With another one, the user would lose
  /// the key.
  final SecretName stored;
}
