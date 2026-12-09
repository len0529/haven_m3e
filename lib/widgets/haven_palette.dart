import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Haven's fixed palette: warm cream background, white cards, charcoal primary, plus soft pastels
/// derived from the seed colour. The seed only affects the pastels, never the background or primary,
/// so the screen stays "neutral base + one or two accents".
///
/// The package's dark theme recomputes the whole scheme from the seed and would replace the warm
/// background, so the app decides brightness itself and passes the matching scheme in.
M3EColorScheme havenScheme(Color seed, Brightness brightness) {
  final bool dark = brightness == Brightness.dark;
  // The neutral variant has very low chroma; its tone-90 containers are exactly the soft sage-like pastels we want.
  ColorScheme from(Color c, Brightness b) =>
      ColorScheme.fromSeed(seedColor: c, brightness: b, dynamicSchemeVariant: DynamicSchemeVariant.neutral);
  final ColorScheme tone = from(seed, brightness);
  // Pastel cards stay light in dark mode (just slightly dimmed), like bento blocks on charcoal, not muddy dark blocks.
  final ColorScheme toneLight = from(seed, Brightness.light);
  Color pastel(Color c) => dark ? Color.lerp(c, Colors.black, 0.1)! : c;

  final ColorScheme scheme = tone.copyWith(
    // Primary is charcoal (cream in dark mode): main buttons, switches and progress stay monochrome and let the pastels lead.
    primary: dark ? const Color(0xFFF1EDE6) : const Color(0xFF1F1E1C),
    onPrimary: dark ? const Color(0xFF1F1E1C) : const Color(0xFFFFFFFF),
    primaryContainer: pastel(toneLight.primaryContainer),
    onPrimaryContainer: toneLight.onPrimaryContainer,
    // Secondary is a mid sage with dark text, lighter than a solid dark green.
    secondary: pastel(Color.lerp(toneLight.primaryContainer, toneLight.primary, 0.3)!),
    onSecondary: toneLight.onPrimaryContainer,
    // Secondary container is sand: quieter than the seed colour.
    secondaryContainer: dark ? const Color(0xFF38342E) : const Color(0xFFEBE5DB),
    onSecondaryContainer: dark ? const Color(0xFFE9E2D7) : const Color(0xFF3B352D),
    // No separate accent hue: the old peach clashed with the sage/cream palette. Tertiary
    // mirrors the seed tones so package widgets that reach for it still fit in.
    tertiary: toneLight.primary,
    onTertiary: toneLight.onPrimary,
    tertiaryContainer: pastel(Color.lerp(toneLight.primaryContainer, toneLight.primary, 0.3)!),
    onTertiaryContainer: toneLight.onPrimaryContainer,
    surface: dark ? const Color(0xFF141311) : const Color(0xFFF4F1EC),
    onSurface: dark ? const Color(0xFFECE8E1) : const Color(0xFF1F1E1C),
    onSurfaceVariant: dark ? const Color(0xFFA8A298) : const Color(0xFF6F6A62),
    surfaceContainerLowest: dark ? const Color(0xFF0E0D0C) : const Color(0xFFFFFFFF),
    surfaceContainerLow: dark ? const Color(0xFF1A1917) : const Color(0xFFF8F6F2),
    surfaceContainer: dark ? const Color(0xFF1E1D1A) : const Color(0xFFFBFAF7),
    // Cards use High: pure white on cream in light mode, a slightly lighter charcoal in dark mode.
    surfaceContainerHigh: dark ? const Color(0xFF252421) : const Color(0xFFFFFFFF),
    surfaceContainerHighest: dark ? const Color(0xFF302E2A) : const Color(0xFFEAE6DF),
    surfaceDim: dark ? const Color(0xFF141311) : const Color(0xFFE6E2DB),
    surfaceBright: dark ? const Color(0xFF3A3835) : const Color(0xFFFAF8F5),
    inverseSurface: dark ? const Color(0xFFF1EDE6) : const Color(0xFF1F1E1C),
    onInverseSurface: dark ? const Color(0xFF1F1E1C) : const Color(0xFFF4F1EC),
    inversePrimary: dark ? const Color(0xFF1F1E1C) : const Color(0xFFF1EDE6),
    outline: dark ? const Color(0xFF78726A) : const Color(0xFF9C968C),
    outlineVariant: dark ? const Color(0xFF3B3834) : const Color(0xFFE2DDD4),
    surfaceTint: Colors.transparent,
  );
  return M3EColorScheme.fromColorScheme(scheme);
}
