import 'package:material_ui/material_ui.dart';

/// BreakTimer's default primary colour (`#16a085`).
const Color blinkTeal = Color(0xFF16A085);

/// Light and dark themes with Inter (PRD FR-UI-9).
ThemeData blinkTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: blinkTeal,
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Inter',
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      isDense: true,
    ),
  );
}

/// Parses `#rrggbb`; null when invalid.
Color? parseHex(String hex) {
  final m = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(hex);
  if (m == null) return null;
  return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
}

String toHex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
