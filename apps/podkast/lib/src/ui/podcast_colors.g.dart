// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'podcast_colors.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The dominant colour of the cover at its [revision], read at 48 px.
/// [CoverSeeds] keeps it, so later starts do not read the cover again.

@ProviderFor(coverSeed)
final coverSeedProvider = CoverSeedFamily._();

/// The dominant colour of the cover at its [revision], read at 48 px.
/// [CoverSeeds] keeps it, so later starts do not read the cover again.

final class CoverSeedProvider
    extends $FunctionalProvider<AsyncValue<int>, int, FutureOr<int>>
    with $FutureModifier<int>, $FutureProvider<int> {
  /// The dominant colour of the cover at its [revision], read at 48 px.
  /// [CoverSeeds] keeps it, so later starts do not read the cover again.
  CoverSeedProvider._({
    required CoverSeedFamily super.from,
    required (Uri, int) super.argument,
  }) : super(
         retry: null,
         name: r'coverSeedProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$coverSeedHash();

  @override
  String toString() {
    return r'coverSeedProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<int> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int> create(Ref ref) {
    final argument = this.argument as (Uri, int);
    return coverSeed(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is CoverSeedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$coverSeedHash() => r'e76ac39e08f5cdbf2f4f6187dc10a76e75d6cf39';

/// The dominant colour of the cover at its [revision], read at 48 px.
/// [CoverSeeds] keeps it, so later starts do not read the cover again.

final class CoverSeedFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<int>, (Uri, int)> {
  CoverSeedFamily._()
    : super(
        retry: null,
        name: r'coverSeedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// The dominant colour of the cover at its [revision], read at 48 px.
  /// [CoverSeeds] keeps it, so later starts do not read the cover again.

  CoverSeedProvider call(Uri artworkUrl, int revision) =>
      CoverSeedProvider._(argument: (artworkUrl, revision), from: this);

  @override
  String toString() => r'coverSeedProvider';
}

/// A podcast's colour scheme from its [seed], readable for [brightness], with
/// the seed kept close (`fidelity`).

@ProviderFor(seedColors)
final seedColorsProvider = SeedColorsFamily._();

/// A podcast's colour scheme from its [seed], readable for [brightness], with
/// the seed kept close (`fidelity`).

final class SeedColorsProvider
    extends $FunctionalProvider<ColorScheme, ColorScheme, ColorScheme>
    with $Provider<ColorScheme> {
  /// A podcast's colour scheme from its [seed], readable for [brightness], with
  /// the seed kept close (`fidelity`).
  SeedColorsProvider._({
    required SeedColorsFamily super.from,
    required (int, ui.Brightness) super.argument,
  }) : super(
         retry: null,
         name: r'seedColorsProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$seedColorsHash();

  @override
  String toString() {
    return r'seedColorsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $ProviderElement<ColorScheme> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ColorScheme create(Ref ref) {
    final argument = this.argument as (int, ui.Brightness);
    return seedColors(ref, argument.$1, argument.$2);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ColorScheme value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ColorScheme>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SeedColorsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$seedColorsHash() => r'776852bee825b41c181e80728857a6a75d9dbbcd';

/// A podcast's colour scheme from its [seed], readable for [brightness], with
/// the seed kept close (`fidelity`).

final class SeedColorsFamily extends $Family
    with $FunctionalFamilyOverride<ColorScheme, (int, ui.Brightness)> {
  SeedColorsFamily._()
    : super(
        retry: null,
        name: r'seedColorsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// A podcast's colour scheme from its [seed], readable for [brightness], with
  /// the seed kept close (`fidelity`).

  SeedColorsProvider call(int seed, ui.Brightness brightness) =>
      SeedColorsProvider._(argument: (seed, brightness), from: this);

  @override
  String toString() => r'seedColorsProvider';
}
