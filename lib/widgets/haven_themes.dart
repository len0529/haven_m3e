import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'haven_ui.dart';

/// List rows: bold headline (w600; Noto Sans TC's w500 barely reads as bold) and tabular trailing numbers.
/// The package default is a regular-weight bodyLarge.
///
/// No shape change on press: the package hard-codes the list row radius animation to zero, so a pressed
/// radius would snap instead of morphing like cards do. Rows keep their segmented radius and only show
/// the colour feedback. The selected state in multi-select still uses the 28 radius: that's a state, not a press.
class HavenListItemTheme extends M3EListItemTheme {
  const HavenListItemTheme() : super(selectedRadius: 28);

  @override
  BorderRadius radiusFor({
    required BorderRadius resting,
    required bool selected,
    required bool hovered,
    required bool focused,
    required bool pressed,
    required bool dragged,
  }) => super.radiusFor(
    resting: resting,
    selected: selected,
    hovered: false,
    focused: false,
    pressed: false,
    dragged: dragged,
  );

  @override
  TextStyle headlineStyle(M3ETypeScale type, M3EColorScheme scheme, {bool selected = false}) =>
      super.headlineStyle(type, scheme, selected: selected).copyWith(fontWeight: FontWeight.w600);

  @override
  TextStyle trailingStyle(M3ETypeScale type, M3EColorScheme scheme, {bool selected = false}) =>
      super.trailingStyle(type, scheme, selected: selected).copyWith(fontFeatures: kHavenTabular);
}

/// The app bar title is each page's face, so it uses the BunPod-style wide bold title, one step above section headers.
class HavenAppBarTheme extends M3EAppBarTheme {
  const HavenAppBarTheme() : super();

  @override
  TextStyle titleStyle(
    M3ETypeScale type, {
    bool collapsed = true,
    M3EAppBarVariant variant = M3EAppBarVariant.medium,
  }) => havenBrand(
    collapsed || variant == M3EAppBarVariant.small
        ? type.headlineMedium
        : super.titleStyle(type, collapsed: collapsed, variant: variant),
  );

  /// The bar never tints when content scrolls under it. On Activity the search bar sits below
  /// the app bar, so only the strip above the search field changed colour, which looked broken.
  @override
  Color scrolledBackgroundColor(M3EColorScheme scheme) => backgroundColor(scheme);
}

/// Google Sans Flex ships with tracking tuned per size; the positive tracking in the M3 baseline scale is meant
/// for Roboto and makes small Flex text loose. Drop only the positive tracking and keep the negative tracking
/// on large text. Also turn on ss02 (double-story g, from Tomato) app-wide for a bit more character.
M3ETypography havenTypography(M3ETypography t) =>
    M3ETypography(baseline: _noPositiveTracking(t.baseline), emphasized: _noPositiveTracking(t.emphasized));

M3ETypeScale _noPositiveTracking(M3ETypeScale s) {
  TextStyle f(TextStyle x) => x.copyWith(
    letterSpacing: (x.letterSpacing ?? 0) > 0 ? 0 : x.letterSpacing,
    fontFeatures: <FontFeature>[...?x.fontFeatures, kHavenStylistic],
  );
  return M3ETypeScale(
    displayLarge: f(s.displayLarge),
    displayMedium: f(s.displayMedium),
    displaySmall: f(s.displaySmall),
    headlineLarge: f(s.headlineLarge),
    headlineMedium: f(s.headlineMedium),
    headlineSmall: f(s.headlineSmall),
    titleLarge: f(s.titleLarge),
    titleMedium: f(s.titleMedium),
    titleSmall: f(s.titleSmall),
    bodyLarge: f(s.bodyLarge),
    bodyMedium: f(s.bodyMedium),
    bodySmall: f(s.bodySmall),
    labelLarge: f(s.labelLarge),
    labelMedium: f(s.labelMedium),
    labelSmall: f(s.labelSmall),
  );
}
