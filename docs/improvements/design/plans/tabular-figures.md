# Fix: Live numbers jiggle sideways as they change

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/tabular-figures
- **Needs new dependency**: none

## Why

In most fonts a `1` is thinner than an `8`, so when a number changes, everything after it shifts. In this app the thermostat target (tap ± and it goes 23.5 → 24.0), the live wattage in the 我的家 header, the room card's stats, and the energy total / budget (drag the budget slider) all visibly jump left and right. Tabular figures give every digit the same width so changing numbers stay still.

## Context you need

- The project uses fvm: run Flutter/Dart through `fvm flutter …` / `fvm dart …`.
- Widgets come from `package:material_ui/material_ui.dart` (never import flutter/material.dart in this app); `FontFeature` and `TextStyle` come from it.
- The article's rule: if the number **changes** or **lines up with others**, give it tabular figures. If it just sits in a sentence and never changes, leave it. It is not a global setting.
- All the styles below are `TextStyle`s from `M3ETheme.of(context)` (`theme.typography…` / `theme.typeScale…`), so `.copyWith(fontFeatures: …)` works on them.
- `M3EAppBar.top` accepts either `subtitleText: String` or `subtitle: Widget`. A `subtitle` widget is wrapped in the app bar's own `DefaultTextStyle`, so a `Text` with only `fontFeatures` in its style inherits the app bar's size and color.

## Where

```dart
// lib/pages/home_page.dart:308-311 — current: thermostat target, changes on every ± tap
                          Text(
                            store.targetTemp.toStringAsFixed(1),
                            style: theme.typography.emphasized.displaySmall.copyWith(color: scheme.onSurface),
                          ),
```

```dart
// lib/pages/home_page.dart:205-208 — current: room card stats, changes as devices toggle
                  Text(
                    '$on/$switchable 開啟 · ${store.indoorTemp}°C · ${watts.round()} W',
                    style: theme.typeScale.bodyMedium.copyWith(color: onContainer.withValues(alpha: 0.8)),
                  ),
```

```dart
// lib/shell.dart:79-81 — current: header live count + wattage, changes as devices toggle
              subtitleText: _index == 0
                  ? '${store.activeCount} 台裝置運作中 · ${store.liveWatts.round()} W'
                  : null,
```

```dart
// lib/pages/energy_page.dart:81-90 — current: energy total and budget, change with the period tabs and budget slider
                              Text(
                                total.toStringAsFixed(total < 100 ? 1 : 0),
                                style: theme.typography.emphasized.displayMedium.copyWith(
                                  color: over ? scheme.error : scheme.onSurface,
                                ),
                              ),
                              Text(
                                'kWh / ${budget.toStringAsFixed(budget < 100 ? 1 : 0)}',
                                style: theme.typeScale.labelLarge.copyWith(color: scheme.onSurfaceVariant),
                              ),
```

```dart
// lib/pages/energy_page.dart:97-100 — current: remaining-budget percent, changes with the slider
                    Text(
                      over ? '已超出預算 ${((ratio - 1) * 100).round()}%' : '預算剩餘 ${((1 - ratio) * 100).round()}%',
                      style: theme.typeScale.bodyMedium.copyWith(color: over ? scheme.error : scheme.primary),
                    ),
```

```dart
// lib/pages/energy_page.dart:110 — current: monthly budget label, changes while dragging the slider
                    Text('每月預算 ${store.monthlyBudget.round()} kWh', style: theme.typeScale.titleSmall),
```

## The fix

Add `fontFeatures: const <FontFeature>[FontFeature.tabularFigures()]` to each of those styles. For example:

```dart
// target — lib/pages/home_page.dart thermostat
                          Text(
                            store.targetTemp.toStringAsFixed(1),
                            style: theme.typography.emphasized.displaySmall.copyWith(
                              color: scheme.onSurface,
                              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                            ),
                          ),
```

```dart
// target — lib/shell.dart header subtitle
              subtitle: _index == 0
                  ? Text(
                      '${store.activeCount} 台裝置運作中 · ${store.liveWatts.round()} W',
                      style: const TextStyle(fontFeatures: <FontFeature>[FontFeature.tabularFigures()]),
                    )
                  : null,
```

## Steps

1. `lib/pages/home_page.dart` line 310: change the style to `theme.typography.emphasized.displaySmall.copyWith(color: scheme.onSurface, fontFeatures: const <FontFeature>[FontFeature.tabularFigures()])`.
2. `lib/pages/home_page.dart` line 207: change the style to `theme.typeScale.bodyMedium.copyWith(color: onContainer.withValues(alpha: 0.8), fontFeatures: const <FontFeature>[FontFeature.tabularFigures()])`.
3. `lib/shell.dart` lines 79-81: replace the `subtitleText: …` argument with the `subtitle: …` target shown above. Remove `subtitleText` entirely (don't pass both).
4. `lib/pages/energy_page.dart` lines 83-85: change the style to `theme.typography.emphasized.displayMedium.copyWith(color: over ? scheme.error : scheme.onSurface, fontFeatures: const <FontFeature>[FontFeature.tabularFigures()])`.
5. `lib/pages/energy_page.dart` line 89: change the style to `theme.typeScale.labelLarge.copyWith(color: scheme.onSurfaceVariant, fontFeatures: const <FontFeature>[FontFeature.tabularFigures()])`.
6. `lib/pages/energy_page.dart` line 99: change the style to `theme.typeScale.bodyMedium.copyWith(color: over ? scheme.error : scheme.primary, fontFeatures: const <FontFeature>[FontFeature.tabularFigures()])`.
7. `lib/pages/energy_page.dart` line 110: change the style to `theme.typeScale.titleSmall.copyWith(fontFeatures: const <FontFeature>[FontFeature.tabularFigures()])`.

## Check it

- `fvm dart analyze` exits with "No issues found!".
- `grep -c "FontFeature.tabularFigures()" lib/pages/home_page.dart` → 2
- `grep -c "FontFeature.tabularFigures()" lib/shell.dart` → 1
- `grep -c "subtitleText:" lib/shell.dart` → 0
- `grep -c "FontFeature.tabularFigures()" lib/pages/energy_page.dart` → 4
- `fvm flutter test` passes (it looks for the text 我的家, which this doesn't touch).
- On the simulator: tap ± on the thermostat repeatedly and drag the 能源 budget slider; the digits should no longer shift sideways.

## Don't touch

- The per-category `trailingText: '${e.value.toStringAsFixed(1)} kWh'` in `lib/pages/energy_page.dart` (`M3EListItem`): `trailingText` is a plain String styled privately by the package, so it can't take a font feature without restyling the row. Leave it.
- Time labels like `formatTime(...)` on buttons and numbers inside static sentences (snackbar messages, `'${d.watts.round()} W 額定功率'`): they don't change while visible.
- Don't set `fontFeatures` globally in the theme: the article says tabular digits look loose in normal text.
- No new dependencies. No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt (the codebase moved on since this plan was written).
- `M3EAppBar.top` has no `subtitle` parameter, or the subtitle loses its size/color after step 3 (then revert step 3 and report).
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app now and one place to open to see it. Suggested: "Changing numbers — the thermostat target, live wattage, room stats and the energy total/budget — now use equal-width digits, so they stay still as they update. Tap ± on the thermostat in 我的家 to see it."
