import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Custom shadcn [ColorScheme] definitions for the Murmr app.
///
/// Use [MurmrColorSchemes.warmPeach] as the [ThemeData.colorScheme] in
/// [ShadcnApp] to apply the warm soft-peach palette app-wide.
class MurmrColorSchemes {
  MurmrColorSchemes._();

  /// A warm, earthy light scheme built from soft-peach, cornsilk, ivory,
  /// alabaster-grey, and sandy-clay palettes.
  ///
  /// Background is always soft-peach-50 (#fef6e7).
  static const ColorScheme warmPeach = ColorScheme(
    brightness: Brightness.light,
    // ── Surfaces ──────────────────────────────────────────────────────────
    background: Color(0xFFFEF6E7), // soft-peach-50
    foreground: Color(0xFF18191B), // alabaster-grey-900
    card: Color(0xFFFEF7E7), // cornsilk-50
    cardForeground: Color(0xFF18191B),
    popover: Color(0xFFFEF6E7), // soft-peach-50
    popoverForeground: Color(0xFF18191B),
    // ── Brand ─────────────────────────────────────────────────────────────
    primary: Color(0xFFE48A1B), // sandy-clay-500
    primaryForeground: Color(0xFFFEF6E7),
    secondary: Color(0xFFFDEDCE), // soft-peach-100
    secondaryForeground: Color(0xFF895310), // sandy-clay-700
    // ── Muted / accent ────────────────────────────────────────────────────
    muted: Color(0xFFFCEFCF), // cornsilk-100
    mutedForeground: Color(0xFF797D86), // alabaster-grey-500
    accent: Color(0xFFE8EDAB), // ivory-200
    accentForeground: Color(0xFF4F5412), // ivory-800
    // ── Destructive ───────────────────────────────────────────────────────
    destructive: Color(0xFFEF4444),
    destructiveForeground: Color(0xFFFEF6E7),
    // ── Borders / inputs ──────────────────────────────────────────────────
    border: Color(0xFFFBDA9D), // soft-peach-200
    input: Color(0xFFFBDA9D), // soft-peach-200
    ring: Color(0xFFE48A1B), // sandy-clay-500
    // ── Charts ────────────────────────────────────────────────────────────
    chart1: Color(0xFFE48A1B), // sandy-clay-500
    chart2: Color(0xFFC6D12E), // ivory-500
    chart3: Color(0xFF797D86), // alabaster-grey-500
    chart4: Color(0xFFF7B53B), // soft-peach-400
    chart5: Color(0xFFF4C03E), // cornsilk-400
  );
}

/// This provides easy access to app defaults.
class AppColours {
  /// text, lettering
  static Color black = HexColor.fromHex('#000000');

  /// for wadls
  static Color stoneBrown = HexColor.fromHex('#544B3D');

  /// for pings
  static Color granite = HexColor.fromHex('#5C6F68');

  /// For backgrounds
  static Color background = HexColor.fromHex('#fef6e7');
}

/// Hex Colour extension to colour class
///
/// Input colours directly as hex codes (e.g. https://coolors.co)

// Source - https://stackoverflow.com/a
// Posted by creativecreatorormaybenot, modified by community. See post 'Timeline' for change history
// Retrieved 2025-12-08, License - CC BY-SA 4.0

extension HexColor on Color {
  /// String is in the format "aabbcc" or "ffaabbcc" with an optional leading "#".
  static Color fromHex(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  /// Prefixes a hash sign if [leadingHashSign] is set to `true` (default is `true`).
  String toHex({bool leadingHashSign = true}) =>
      '${leadingHashSign ? '#' : ''}'
      '${(255 * a).toInt().toRadixString(16).padLeft(2, '0')}'
      '${(255 * r).toInt().toRadixString(16).padLeft(2, '0')}'
      '${(255 * g).toInt().toRadixString(16).padLeft(2, '0')}'
      '${(255 * b).toInt().toRadixString(16).padLeft(2, '0')}';
}
