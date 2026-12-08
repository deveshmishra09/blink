import 'package:material_ui/material_ui.dart';

import '../domain/settings.dart';

/// BreakTimer's default break colour (`#16a085`).
const Color blinkTeal = Color(0xFF16A085);

/// Design tokens from `docs/ui-overhaul/v5/v5-redesign.html`.
///
/// One neutral grey family (shadcn Zinc), one highlight colour (the user's
/// choice, Sage by default) that means "on, active, progress", and one
/// shape rule: every rounded rectangle is a squircle (continuous corner)
/// from [BlinkRadii], nested shapes concentric (inner = outer - inset).
@immutable
class BlinkTokens extends ThemeExtension<BlinkTokens> {
  const BlinkTokens({
    required this.page,
    required this.card,
    required this.wash,
    required this.border,
    required this.divider,
    required this.muted,
    required this.tileBg,
    required this.innerHighlight,
    required this.text1,
    required this.text2,
    required this.text3,
    required this.solid,
    required this.onSolid,
    required this.scrim,
    required this.tick,
    required this.highlight,
    required this.onHighlight,
    required this.navBg,
    required this.navShadow,
  });

  factory BlinkTokens.of(Brightness brightness, HighlightColor highlight) {
    final hi = Color(highlight.argb);
    final onHi = Color(highlight.onArgb);
    if (brightness == Brightness.light) {
      return BlinkTokens(
        page: const Color(0xFFFFFFFF),
        card: const Color(0xFFFFFFFF),
        wash: const Color(0x05000000),
        border: const Color(0xFFE4E4E7),
        divider: const Color(0x80E4E4E7),
        muted: const Color(0xFFF4F4F5),
        tileBg: const Color(0x66F4F4F5),
        innerHighlight: const Color(0x99FFFFFF),
        text1: const Color(0xFF09090B),
        text2: const Color(0xFF71717A),
        text3: const Color(0xB371717A),
        solid: const Color(0xFF18181B),
        onSolid: const Color(0xFFFAFAFA),
        scrim: const Color(0x4D000000),
        tick: const Color(0x1F000000),
        highlight: hi,
        onHighlight: onHi,
        navBg: const Color(0xFFFFFFFF),
        navShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      );
    }
    return BlinkTokens(
      page: const Color(0xFF09090B),
      card: const Color(0xFF09090B),
      wash: const Color(0x09FFFFFF),
      border: const Color(0xFF27272A),
      divider: const Color(0x8027272A),
      muted: const Color(0xFF27272A),
      tileBg: const Color(0x6627272A),
      innerHighlight: const Color(0x0FFFFFFF),
      text1: const Color(0xFFFAFAFA),
      text2: const Color(0xFFA1A1AA),
      text3: const Color(0xB3A1A1AA),
      solid: const Color(0xFFFAFAFA),
      onSolid: const Color(0xFF18181B),
      scrim: const Color(0x99000000),
      tick: const Color(0x24FFFFFF),
      highlight: hi,
      onHighlight: onHi,
      navBg: const Color(0xFF18181B),
      navShadow: const [
        BoxShadow(
          color: Color(0x80000000),
          blurRadius: 20,
          offset: Offset(0, 6),
        ),
      ],
    );
  }

  /// The page, and the inner surface of every card.
  final Color page;
  final Color card;

  /// The outer ring of a card: a faint wash inside a 1 px border.
  final Color wash;
  final Color border;

  /// Hairline between rows.
  final Color divider;

  /// Tracks, segmented controls, off switches, neutral circles.
  final Color muted;

  /// Fill of the From / Until boxes.
  final Color tileBg;

  /// The 1 px light along the top of a card's inner surface.
  final Color innerHighlight;
  final Color text1;
  final Color text2;
  final Color text3;
  final Color solid;
  final Color onSolid;
  final Color scrim;
  final Color tick;
  final Color highlight;
  final Color onHighlight;
  final Color navBg;
  final List<BoxShadow> navShadow;

  @override
  BlinkTokens copyWith({Color? highlight, Color? onHighlight}) => BlinkTokens(
    page: page,
    card: card,
    wash: wash,
    border: border,
    divider: divider,
    muted: muted,
    tileBg: tileBg,
    innerHighlight: innerHighlight,
    text1: text1,
    text2: text2,
    text3: text3,
    solid: solid,
    onSolid: onSolid,
    scrim: scrim,
    tick: tick,
    highlight: highlight ?? this.highlight,
    onHighlight: onHighlight ?? this.onHighlight,
    navBg: navBg,
    navShadow: navShadow,
  );

  @override
  BlinkTokens lerp(BlinkTokens? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return BlinkTokens(
      page: c(page, other.page),
      card: c(card, other.card),
      wash: c(wash, other.wash),
      border: c(border, other.border),
      divider: c(divider, other.divider),
      muted: c(muted, other.muted),
      tileBg: c(tileBg, other.tileBg),
      innerHighlight: c(innerHighlight, other.innerHighlight),
      text1: c(text1, other.text1),
      text2: c(text2, other.text2),
      text3: c(text3, other.text3),
      solid: c(solid, other.solid),
      onSolid: c(onSolid, other.onSolid),
      scrim: c(scrim, other.scrim),
      tick: c(tick, other.tick),
      highlight: c(highlight, other.highlight),
      onHighlight: c(onHighlight, other.onHighlight),
      navBg: c(navBg, other.navBg),
      navShadow: t < .5 ? navShadow : other.navShadow,
    );
  }
}

/// The radius scale. Card ring 30, the card's inner surface 24 (30 less
/// the 6 px ring), content boxes 14, switches and segments 10, knobs 7.
abstract final class BlinkRadii {
  static const double card = 30;
  static const double inner = 24;
  static const double mid = 14;
  static const double small = 10;
  static const double knob = 7;
  static const double sheet = 30;
}

/// Layout lines shared by every screen (v5 alignment rules).
abstract final class BlinkSpace {
  /// Screen edge to every container, in portrait.
  static const double edge = 16;

  /// Screen edge in landscape on the camera side.
  static const double edgeLandscape = 26;

  /// Container edge to its content: 1 border + 6 ring + 14.
  static const double inset = 14;

  /// The card's outer ring.
  static const double ring = 6;

  /// Space between blocks.
  static const double gap = 12;
}

/// A squircle (continuous-corner) shape of [radius].
RoundedSuperellipseBorder squircle(double radius, {BorderSide? side}) =>
    RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(radius)),
      side: side ?? BorderSide.none,
    );

extension BlinkTokensContext on BuildContext {
  BlinkTokens get tokens => Theme.of(this).extension<BlinkTokens>()!;

  /// One device pixel-independent dp in design pixels. [DesignScale] draws
  /// the app larger than the phone's own scale (about 1.3 times on a 411 dp
  /// phone), so a 1 design-pixel border would land at 1.3 dp; edges drawn
  /// [hairline] wide stay at 1 dp on every phone.
  double get hairline {
    final scaled = MediaQuery.maybeDevicePixelRatioOf(this);
    if (scaled == null) return 1;
    return (View.of(this).devicePixelRatio / scaled).clamp(.5, 1.0);
  }
}

/// Type ramp (v5): Urbanist. 300 for big numbers, 500 for titles, 600 for
/// row titles and labels. Tabular figures wherever a number counts.
abstract final class BlinkType {
  static const _tabular = [FontFeature.tabularFigures()];

  /// The arc's countdown, the break disc.
  static const display = TextStyle(
    fontSize: 56,
    fontWeight: FontWeight.w300,
    letterSpacing: -2.5,
    height: 1,
    fontFeatures: _tabular,
  );

  /// Home's "Next break at 14:32".
  static const title = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w500,
    letterSpacing: -.6,
    height: 1.15,
    fontFeatures: _tabular,
  );

  /// Onboarding headings.
  static const pageTitle = TextStyle(
    fontSize: 27,
    fontWeight: FontWeight.w600,
    letterSpacing: -.8,
    height: 1.12,
  );

  /// Sheet titles.
  static const heading = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    letterSpacing: -.4,
    height: 1.2,
  );

  /// The top bar's centred title.
  static const barTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  /// Setpoint values ("28 min").
  static const value = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w300,
    letterSpacing: -.66,
    height: 1.1,
    fontFeatures: _tabular,
  );
  static const body = TextStyle(fontSize: 13.5, height: 1.5);

  /// A row's title.
  static const label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  /// A row's sub-line.
  static const sub = TextStyle(
    fontSize: 11.5,
    height: 1.35,
    fontFeatures: _tabular,
  );
  static const action = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );
  static const caption = TextStyle(
    fontSize: 12,
    height: 1.35,
    fontFeatures: _tabular,
  );

  /// Section labels ("WORKING HOURS").
  static const eyebrow = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.2,
    height: 1.2,
  );
}

/// Light and dark themes in Urbanist, carrying [BlinkTokens] (PRD FR-UI-9).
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
        surfaceContainerLowest: t.card,
        surfaceContainerLow: t.card,
        surfaceContainer: t.card,
        surfaceContainerHigh: t.muted,
        surfaceContainerHighest: t.muted,
        outline: t.border,
        outlineVariant: t.divider,
        scrim: t.scrim,
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: t.page,
    canvasColor: t.page,
    fontFamily: 'Urbanist',
    extensions: [t],
    splashFactory: NoSplash.splashFactory,
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.page,
      modalBackgroundColor: t.page,
      showDragHandle: false,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BlinkRadii.sheet),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.page,
      shape: squircle(BlinkRadii.card, side: BorderSide(color: t.border)),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: t.text1,
      selectionColor: t.highlight.withValues(alpha: .5),
      selectionHandleColor: t.text1,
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
