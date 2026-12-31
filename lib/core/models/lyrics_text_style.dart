import 'package:flutter/material.dart';

/// The six lyric text styles (P10-01).
///
/// A style owns the typeface, the weight ramp, line height, spacing and how the
/// active line is marked. It does not own the size, the brightness of the other
/// lines or the alignment: those stay the user's own settings and apply on top,
/// so choosing a style never silently changes a slider the user set.
///
/// Every style names an Arabic companion because none of the Latin families
/// carry Arabic glyphs. Without it an Arabic line falls back to boxes, which is
/// the failure that already showed up once on a Home strip.
enum LyricsTextStyle {
  plain('plain', 'Plain', 'عادي'),
  editorial('editorial', 'Editorial', 'كلاسيكي'),
  karaoke('karaoke', 'Karaoke', 'كاريوكي'),
  mono('mono', 'Mono readout', 'شاشة'),
  sleeve('sleeve', 'Sleeve', 'غلاف'),
  large('large', 'Large print', 'كبير');

  const LyricsTextStyle(this.id, this.label, this.arabic);

  final String id;
  final String label;
  final String arabic;

  static LyricsTextStyle read(Object? raw) {
    for (final value in values) {
      if (value.id == raw) return value;
    }
    return plain;
  }

  /// Only the karaoke style animates word by word. The others stay still so a
  /// long song does not turn into a light show.
  bool get animates => this == LyricsTextStyle.karaoke;

  String get fontFamily => switch (this) {
        LyricsTextStyle.plain => 'Google Sans Flex',
        LyricsTextStyle.editorial => 'Fraunces',
        LyricsTextStyle.karaoke => 'Google Sans Flex',
        LyricsTextStyle.mono => 'SpaceMono',
        LyricsTextStyle.sleeve => 'LexendDeca',
        LyricsTextStyle.large => 'Inter',
      };

  String get arabicFamily => switch (this) {
        LyricsTextStyle.editorial => 'NotoNaskhArabic',
        LyricsTextStyle.large => 'NotoNaskhArabic',
        _ => 'PlexArabic',
      };

  /// Points added to the user's size setting.
  double get sizeOffset => switch (this) {
        LyricsTextStyle.plain => 2,
        LyricsTextStyle.editorial => 5,
        LyricsTextStyle.karaoke => 5,
        LyricsTextStyle.mono => 1,
        LyricsTextStyle.sleeve => 3,
        LyricsTextStyle.large => 6,
      };

  double get letterSpacing => switch (this) {
        LyricsTextStyle.mono => 0.6,
        LyricsTextStyle.sleeve => -0.2,
        _ => 0,
      };

  double get height => switch (this) {
        LyricsTextStyle.plain => 1.4,
        LyricsTextStyle.editorial => 1.5,
        LyricsTextStyle.karaoke => 1.3,
        LyricsTextStyle.mono => 1.45,
        LyricsTextStyle.sleeve => 1.18,
        LyricsTextStyle.large => 1.65,
      };

  /// Multiplier on the user's "brightness of other lines" choice: an editorial
  /// page wants quieter neighbours, large print wants louder ones.
  double get dimScale => switch (this) {
        LyricsTextStyle.editorial => 0.85,
        LyricsTextStyle.karaoke => 0.75,
        LyricsTextStyle.large => 1.35,
        _ => 1.0,
      };

  FontWeight get activeWeight => switch (this) {
        LyricsTextStyle.editorial => FontWeight.w600,
        LyricsTextStyle.karaoke => FontWeight.w700,
        LyricsTextStyle.mono => FontWeight.w700,
        LyricsTextStyle.sleeve => FontWeight.w800,
        LyricsTextStyle.large => FontWeight.w600,
        LyricsTextStyle.plain => FontWeight.bold,
      };

  FontWeight get inactiveWeight => switch (this) {
        LyricsTextStyle.editorial => FontWeight.w400,
        LyricsTextStyle.karaoke => FontWeight.w600,
        LyricsTextStyle.mono => FontWeight.w400,
        LyricsTextStyle.sleeve => FontWeight.w600,
        LyricsTextStyle.large => FontWeight.w500,
        LyricsTextStyle.plain => FontWeight.w600,
      };

  /// Paint-only growth of the active line, so a line never reflows when it
  /// becomes the current one.
  double get activeScale => switch (this) {
        LyricsTextStyle.sleeve => 1.08,
        LyricsTextStyle.karaoke => 1.06,
        _ => 1.0,
      };

  /// The mono style marks the current line with a drawn triangle instead of a
  /// character, because no bundled font carries a marker glyph reliably.
  bool get marksActiveLine => this == LyricsTextStyle.mono;

  /// The style an identity opens with the first time it is used.
  static LyricsTextStyle forStorageId(String storageId) => switch (storageId) {
        'mornye' => LyricsTextStyle.editorial,
        'liquid' => LyricsTextStyle.karaoke,
        'softTouch' => LyricsTextStyle.karaoke,
        'soft3d' => LyricsTextStyle.editorial,
        'cyberpunk' => LyricsTextStyle.mono,
        'monochrome' => LyricsTextStyle.mono,
        'retroAnalog' => LyricsTextStyle.sleeve,
        'amoledBlack' => LyricsTextStyle.plain,
        _ => LyricsTextStyle.plain,
      };
}
