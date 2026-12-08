import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// How the stickers leave when the sphere is sent back down (types.ts ReturnMode).
enum ReturnMode {
  /// They dip, then float back up while fading once the dome is home.
  fall,

  /// They are drawn into the bottom centre in a tightening spiral, shedding stardust.
  vortex,
}

/// Blink: the page behind the glass is a still in two layers (the base, and a glow added as light that dissipates
/// through the glass as the sphere rises), each made by the host at run time for the given size in pixels, in place
/// of the original's asset paths and video clip.
class LayersBackground {
  const LayersBackground(this.base, this.glow);

  final Future<ui.Image> Function(ui.Size pixels) base;
  final Future<ui.Image> Function(ui.Size pixels) glow;
}

class CookbookColors {
  const CookbookColors({
    required this.page,
    required this.ink,
    required this.hint,
    required this.plus,
    required this.pillFrom,
    required this.pillTo,
    required this.pillText,
  });

  final Color page, ink, hint, plus, pillFrom, pillTo, pillText;
}

class CookbookCopy {
  const CookbookCopy({
    required this.hint,
    required this.headline,
    required this.struck,
    required this.kept,
    required this.phrases,
    required this.cta,
  });

  final String hint, headline, struck, kept, cta;
  final List<String> phrases;
}

/// Per-channel lens dispersion at button size and at dome size, and how far up the size ramp the dome value is reached.
class LensTuning {
  const LensTuning(this.buttonDispersion, this.domeDispersion, this.domeAt);

  final double buttonDispersion, domeDispersion, domeAt;
}

/// types.ts CookbookTheme, with Blink's own art supplied at run time.
class CookbookTheme {
  const CookbookTheme({
    required this.id,
    required this.background,
    required this.wordmark,
    required this.stickers,
    required this.returnMode,
    required this.releaseAt,
    required this.night,
    required this.lens,
    required this.colors,
    required this.darkStatusBarIcons,
    required this.copy,
  });

  final String id;
  final LayersBackground background;

  /// Blink: the gate's wordmark as a widget, given its box size.
  final Widget Function(double size) wordmark;

  /// Blink: exactly forty square sticker images, in plume order (sizes are authored per slot, stickerSizes), made by
  /// the host at run time.
  final Future<List<ui.Image>> Function() stickers;
  final ReturnMode returnMode;

  /// Where on the way down the plume is released: 0..1 of the sphere's travel.
  final double releaseAt;

  /// 0 = daylight glass tuning, 1 = night tuning.
  final double night;
  final LensTuning lens;
  final CookbookColors colors;
  final bool darkStatusBarIcons;
  final CookbookCopy copy;
}
