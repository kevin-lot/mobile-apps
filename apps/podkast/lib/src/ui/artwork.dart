import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/providers.dart';

import '../library/artworks.dart';
import '../models/addresses.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'motion.dart';

/// Square podcast artwork with rounded corners. Without an image, shows
/// [fallbackTitle] on a colour, or a podcast icon.
class Artwork extends ConsumerStatefulWidget {
  const Artwork({
    super.key,
    required this.url,
    this.fallbackTitle,
    this.size = 56,
  });

  /// Shown in place of a missing image, e.g. in podcast tiles.
  final String? fallbackTitle;

  final double size;
  final ArtworkUrl? url;

  /// The corner radius of an artwork of [size].
  static double radiusOf(double size) {
    return size / 8;
  }

  @override
  ConsumerState<Artwork> createState() {
    return _ArtworkState();
  }
}

/// The image at [url], from the app's copy. When the image changes, the
/// revision makes it another image, so it loads again.
@immutable
class ArtworkImage extends ImageProvider<ArtworkImage> {
  ArtworkImage(
    this._artworks,
    this.url,
  ) : _revision = _artworks.revisionOf(url);

  final ArtworkUrl url;
  final Artworks _artworks;
  final int _revision;

  @override
  int get hashCode {
    return Object.hash(url, _revision);
  }

  @override
  ImageStreamCompleter loadImage(
    ArtworkImage key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(codec: _load(key, decode), scale: 1);
  }

  @override
  Future<ArtworkImage> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture(this);
  }

  @override
  bool operator ==(Object other) {
    return other is ArtworkImage && other.url == url && other._revision == _revision;
  }

  Future<ui.Codec> _load(
    ArtworkImage key,
    ImageDecoderCallback decode,
  ) async {
    final bytes = valueOrThrow(await _artworks.load(url));
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }
}

/// A podcast's title on a coloured square, for podcasts without artwork. The
/// title sets the colour, so it is always the same.
class TitleArtwork extends StatelessWidget {
  const TitleArtwork({
    super.key,
    required this.size,
    required this.title,
  });

  final double size;
  final String title;

  /// The square's colour for [title].
  static Color colorOf(String title) {
    return HSLColor.fromAHSL(1, hueOf(title), 0.45, 0.40).toColor();
  }

  /// Stable across runs (unlike `String.hashCode`, which isn't guaranteed).
  static double hueOf(String text) {
    var hash = 0;
    for (final unit in text.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return (hash % 360).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final background = colorOf(title);
    return ColoredBox(
      color: background,
      child: Padding(
        padding: EdgeInsets.all(size * 0.1),
        child: Center(
          child: Text(
            title,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: (size * 0.13).clamp(9.0, 22.0),
              fontWeight: FontWeight.w600,
              height: 1.15,
            ),
            textAlign: .center,
          ),
        ),
      ),
    );
  }
}

class _ArtworkState extends ConsumerState<Artwork> {
  /// The image has been on screen: a reload (see `gaplessPlayback`) doesn't
  /// fade it in again.
  var _shown = false;

  @override
  Widget build(BuildContext context) {
    final Artwork(:size, :fallbackTitle, :url) = widget;
    final colors = Theme.of(context).colorScheme;
    final Widget placeholder = switch (fallbackTitle) {
      final title? => TitleArtwork(size: size, title: title),
      null => ColoredBox(
        color: colors.surfaceContainerHighest,
        child: Icon(
          Icons.podcasts,
          color: colors.onSurfaceVariant,
        ),
      ),
    };

    final cacheWidth = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ClipRRect(
      borderRadius: BorderRadius.circular(Artwork.radiusOf(size)),
      child: SizedBox.square(
        dimension: size,
        child: url == null
            ? placeholder
            : Image(
                errorBuilder: (_, _, _) => placeholder,
                fit: BoxFit.cover,
                frameBuilder: (_, child, frame, sync) {
                  // Checked before noting this frame, so the first one
                  // still fades in.
                  if (sync || _shown) return child;
                  if (frame != null) _shown = true;
                  // First load only: fade in over the placeholder.
                  return Stack(
                    fit: .expand,
                    children: [
                      placeholder,
                      AnimatedOpacity(
                        duration: motionDuration(
                          context,
                          const Duration(milliseconds: 150),
                        ),
                        opacity: frame == null ? 0 : 1,
                        child: child,
                      ),
                    ],
                  );
                },
                // Android clears decoded images in the background. On
                // return, keep the old frame while it reloads: no flash.
                gaplessPlayback: true,
                // Decoded at display size.
                image: ResizeImage(
                  artworkImage(ref, url),
                  width: cacheWidth,
                ),
              ),
      ),
    );
  }

  @override
  void didUpdateWidget(Artwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _shown = false;
  }
}

/// The image at [url]. The widget builds again when the image changes.
ImageProvider artworkImage(
  WidgetRef ref,
  ArtworkUrl url,
) {
  ref.watch(artworkRevisionProvider(url));
  return ArtworkImage(ref.watch(artworksProvider), url);
}
