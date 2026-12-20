part of 'map_options.dart';

/// A font file for the text that the style's glyphs can't draw, see
/// [MapOptions.fallbackFonts].
///
/// {@category Basic}
@immutable
class FontFace {
  /// Creates a [FontFace] of the font file at [url] for the characters of
  /// [unicodeRange].
  const FontFace({required this.url, this.unicodeRange = const []});

  /// The URL of the font file, such as a TrueType (`.ttf`) or OpenType
  /// (`.otf`) font. `file://` and `asset://` URLs load too, except on web.
  final String url;

  /// The characters that the font draws, as CSS `unicode-range` values such
  /// as `U+0900-097F` (Devanagari) or `U+1000-109F` (Myanmar). Defaults to
  /// every character the font has.
  final List<String> unicodeRange;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FontFace &&
          url == other.url &&
          listEquals(unicodeRange, other.unicodeRange);

  @override
  int get hashCode => Object.hash(url, Object.hashAll(unicodeRange));

  @override
  String toString() => 'FontFace(url: $url, unicodeRange: $unicodeRange)';
}
