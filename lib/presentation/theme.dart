import 'package:material_ui/material_ui.dart';

import '../domain/settings.dart';

/// BreakTimer's default break colour (`#16a085`).
const Color blinkTeal = Color(0xFF16A085);

/// Design tokens from `docs/ui-overhaul/v2/v2-final.html`.
///
/// One warm-neutral grey family made of ink at alphas, one highlight colour
/// (the user's choice, Sage by default) that means "on, active, progress",
/// and a shape lock: controls are pills or circles, cards 28, inner cards
/// 20, sheets 32.
@immutable
class BlinkTokens extends ThemeExtension<BlinkTokens> {
  const BlinkTokens({
    required this.page,
    required this.tile,
    required this.raised,
    required this.sunk,
    required this.text1,
    required this.text2,
    required this.text3,
    required this.line,
    required this.lineStrong,
    required this.solid,
    required this.onSolid,
    required this.scrim,
    required this.tick,
    required this.highlight,
    required this.onHighlight,
    required this.floatShadow,
  });

  factory BlinkTokens.of(Brightness brightness, HighlightColor highlight) {
    final hi = Color(highlight.argb);
    final onHi = Color(highlight.onArgb);
    if (brightness == Brightness.light) {
      const ink = Color(0xFF050505);
      return BlinkTokens(
        page: const Color(0xFFE9E7E2),
        tile: const Color(0xFFF6F5F2),
        raised: const Color(0xFFFFFFFF),
        sunk: ink.withValues(alpha: .05),
        text1: ink.withValues(alpha: .86),
        text2: ink.withValues(alpha: .60),
        text3: ink.withValues(alpha: .42),
        line: ink.withValues(alpha: .08),
        lineStrong: ink.withValues(alpha: .16),
        solid: const Color(0xFF111111),
        onSolid: const Color(0xFFFFFFFF),
        scrim: ink.withValues(alpha: .28),
        tick: ink.withValues(alpha: .14),
        highlight: hi,
        onHighlight: onHi,
        floatShadow: [
          BoxShadow(
            color: ink.withValues(alpha: .12),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      );
    }
    const ink = Color(0xFFF4F4F3);
    return BlinkTokens(
      page: const Color(0xFF0D0D0D),
      tile: const Color(0xFF1A1A1A),
      raised: const Color(0xFF242424),
      sunk: ink.withValues(alpha: .06),
      text1: ink,
      text2: ink.withValues(alpha: .62),
      text3: ink.withValues(alpha: .42),
      line: ink.withValues(alpha: .08),
      lineStrong: ink.withValues(alpha: .18),
      solid: ink,
      onSolid: const Color(0xFF0D0D0D),
      scrim: const Color(0x99000000),
      tick: ink.withValues(alpha: .16),
      highlight: hi,
      onHighlight: onHi,
      floatShadow: const [
        BoxShadow(
          color: Color(0x80000000),
          blurRadius: 20,
          offset: Offset(0, 6),
        ),
      ],
    );
  }

  final Color page;
  final Color tile;
  final Color raised;
  final Color sunk;
  final Color text1;
  final Color text2;
  final Color text3;
  final Color line;
  final Color lineStrong;
  final Color solid;
  final Color onSolid;
  final Color scrim;
  final Color tick;
  final Color highlight;
  final Color onHighlight;
  final List<BoxShadow> floatShadow;

  static const double radiusCard = 28;
  static const double radiusInner = 20;
  static const double radiusSheet = 32;

  @override
  BlinkTokens copyWith({Color? highlight, Color? onHighlight}) => BlinkTokens(
    page: page,
    tile: tile,
    raised: raised,
    sunk: sunk,
    text1: text1,
    text2: text2,
    text3: text3,
    line: line,
    lineStrong: lineStrong,
    solid: solid,
    onSolid: onSolid,
    scrim: scrim,
    tick: tick,
    highlight: highlight ?? this.highlight,
    onHighlight: onHighlight ?? this.onHighlight,
    floatShadow: floatShadow,
  );

  @override
  BlinkTokens lerp(BlinkTokens? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return BlinkTokens(
      page: c(page, other.page),
      tile: c(tile, other.tile),
      raised: c(raised, other.raised),
      sunk: c(sunk, other.sunk),
      text1: c(text1, other.text1),
      text2: c(text2, other.text2),
      text3: c(text3, other.text3),
      line: c(line, other.line),
      lineStrong: c(lineStrong, other.lineStrong),
      solid: c(solid, other.solid),
      onSolid: c(onSolid, other.onSolid),
      scrim: c(scrim, other.scrim),
      tick: c(tick, other.tick),
      highlight: c(highlight, other.highlight),
      onHighlight: c(onHighlight, other.onHighlight),
      floatShadow: t < .5 ? floatShadow : other.floatShadow,
    );
  }
}

extension BlinkTokensContext on BuildContext {
  BlinkTokens get tokens => Theme.of(this).extension<BlinkTokens>()!;
}

/// Type ramp: Geist at 300 for display numbers and titles, 400 for text,
/// 500 for labels. Tabular figures wherever a number counts.
abstract final class BlinkType {
  static const _tabular = [FontFeature.tabularFigures()];
  static const display = TextStyle(
    fontSize: 56,
    fontWeight: FontWeight.w300,
    letterSpacing: -2.5,
    height: 1,
    fontFeatures: _tabular,
  );
  static const title = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w300,
    letterSpacing: -.8,
    height: 1.15,
    fontFeatures: _tabular,
  );
  static const pageTitle = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w300,
    letterSpacing: -1.2,
    height: 1.08,
  );
  static const heading = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w400,
    letterSpacing: -.55,
    height: 1.2,
  );
  static const value = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w300,
    letterSpacing: -.66,
    height: 1.1,
    fontFeatures: _tabular,
  );
  static const body = TextStyle(fontSize: 14, height: 1.45);
  static const label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );
  static const action = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.2,
  );
  static const caption = TextStyle(
    fontSize: 12,
    height: 1.35,
    fontFeatures: _tabular,
  );
}

/// Light and dark themes in Geist, carrying [BlinkTokens] (PRD FR-UI-9).
ThemeData blinkTheme(
  Brightness brightness, {
  HighlightColor highlight = HighlightColor.sage,
}) {
  final t = BlinkTokens.of(brightness, highlight);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: t.highlight,
        brightness: brightness,
      ).copyWith(
        primary: t.solid,
        onPrimary: t.onSolid,
        secondary: t.highlight,
        onSecondary: t.onHighlight,
        surface: t.page,
        onSurface: t.text1,
        onSurfaceVariant: t.text2,
        surfaceContainerLowest: t.raised,
        surfaceContainerLow: t.tile,
        surfaceContainer: t.tile,
        surfaceContainerHigh: t.raised,
        surfaceContainerHighest: t.raised,
        outline: t.lineStrong,
        outlineVariant: t.line,
        scrim: t.scrim,
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: t.page,
    canvasColor: t.page,
    fontFamily: 'Geist',
    extensions: [t],
    splashFactory: NoSplash.splashFactory,
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: t.tile,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlinkTokens.radiusInner),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.page,
      modalBackgroundColor: t.page,
      showDragHandle: true,
      dragHandleColor: t.text3,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BlinkTokens.radiusSheet),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.tile,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlinkTokens.radiusCard),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.raised,
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.solid,
      contentTextStyle: BlinkType.body.copyWith(color: t.onSolid),
      shape: const StadiumBorder(),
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
