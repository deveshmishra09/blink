# liquid_glass (vendored)

The swipe-up liquid-glass welcome screen, from carryover-flutter's
`packages/liquid_glass`, a Flutter port of Appllama's Liquid Glass Screens
(GPL-3.0, see `LICENSE`; read `NOTICE.md`). Used for Blink's onboarding
welcome only, where `ui.ImageFilter.isShaderFilterSupported` (Impeller).

Files: `liquid_glass_screen.dart` (the gesture, sphere and copy),
`orb_field.dart` (the sticker plume), `cookbook.dart` (the theme model);
the shaders live in `/shaders` (registered in `pubspec.yaml`).

## Blink's changes

- No bundled assets and no video: the theme's backdrop layers and the
  forty stickers are images the host draws at run time, the wordmark is a
  widget (`cookbook.dart`). Blink's art, colours and copy are in
  `lib/presentation/onboarding/astro_art.dart`; no original artwork is
  shipped. The Sky theme, `video_player` and `LiquidGlassAction` are gone.
- Shaders load from Blink's own asset path.
- An animated swipe-up cue (three climbing chevrons) above the hint, still
  under Reduce Motion.
- The lens is skipped where shader filters are unsupported.
- Lints: braces on two single-line ifs.
- lens.frag: the OpenGLES y-flip is removed (Flutter 3.50 already gives the backdrop upright).
