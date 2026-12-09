# Fix: The device-category chip row doesn't look scrollable

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/shader-mask
- **Needs new dependency**: none

## Why

On the home tab, the row of category chips (全部 / 燈光 / 空調 / 安全 / 影音) scrolls sideways, but nothing signals that. When the visible chips happen to end cleanly, users assume that's all there is. Fading the trailing edge hints that more is off-screen.

## Context you need

- The project uses fvm: run Flutter/Dart through `fvm flutter …` / `fvm dart …`.
- Widgets come from `package:material_ui/material_ui.dart` (a drop-in for `package:flutter/material.dart`; never import flutter/material.dart in this app). `ShaderMask`, `LinearGradient`, `BlendMode`, `Axis` all come from it.
- The mask is alpha-only (white = visible, transparent = faded), so it works the same in light and dark mode and with every theme seed color.

## Where

There is exactly one horizontal scrollable in the app:

```dart
// lib/pages/home_page.dart:75-100 — current
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: <Widget>[
                  M3EChip(
                    label: '全部',
                    type: M3EChipType.filter,
                    selected: _filter == null,
                    onPressed: () => setState(() => _filter = null),
                  ),
                  for (final DeviceKind k in DeviceKind.values) ...<Widget>[
                    const SizedBox(width: 8),
                    M3EChip(
                      label: k.label,
                      type: M3EChipType.filter,
                      leading: Icon(k.icon),
                      selected: _filter == k,
                      onPressed: () => setState(() => _filter = _filter == k ? null : k),
                    ),
                  ],
                ],
              ),
            ),
          ),
```

## The fix

The article's reusable `Edgy` widget. New file `lib/widgets/edgy.dart`:

```dart
import 'package:material_ui/material_ui.dart';

/// Fades the edges of a scrollable so it reads as "there's more".
/// The mask is alpha-only, so it works in light and dark mode.
class Edgy extends StatelessWidget {
  const Edgy({
    super.key,
    required this.child,
    this.axis = Axis.vertical,
    this.fadeStart = true,
    this.fadeEnd = true,
  });

  final Widget child;
  final Axis axis;
  final bool fadeStart;
  final bool fadeEnd;

  @override
  Widget build(BuildContext context) {
    final bool isVertical = axis == Axis.vertical;

    return ShaderMask(
      shaderCallback: (Rect bounds) {
        return LinearGradient(
          begin: isVertical ? Alignment.topCenter : Alignment.centerLeft,
          end: isVertical ? Alignment.bottomCenter : Alignment.centerRight,
          colors: <Color>[
            fadeStart ? const Color(0x00FFFFFF) : const Color(0xFFFFFFFF),
            const Color(0xFFFFFFFF),
            const Color(0xFFFFFFFF),
            fadeEnd ? const Color(0x00FFFFFF) : const Color(0xFFFFFFFF),
          ],
          stops: const <double>[0.0, 0.12, 0.88, 1.0],
        ).createShader(bounds);
      },
      blendMode: BlendMode.dstIn,
      child: child,
    );
  }
}
```

Wrap the chip row's `SingleChildScrollView` in it, fading only the trailing (right) edge — the article recommends fading only the side where more content waits:

```dart
// target — lib/pages/home_page.dart
          SliverToBoxAdapter(
            child: Edgy(
              axis: Axis.horizontal,
              fadeStart: false,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  // … children unchanged …
                ),
              ),
            ),
          ),
```

## Steps

1. Create `lib/widgets/edgy.dart` with exactly the code in "The fix".
2. In `lib/pages/home_page.dart`, add `import '../widgets/edgy.dart';` right after `import '../widgets/device_sheet.dart';`.
3. In `lib/pages/home_page.dart` lines 75-100, wrap the `SingleChildScrollView(...)` (the `child:` of that `SliverToBoxAdapter`) in `Edgy(axis: Axis.horizontal, fadeStart: false, child: …)`. Keep the `SingleChildScrollView`, its `padding`, the `Row` and every chip exactly as they are; only re-indent.

## Check it

- `fvm dart analyze` exits with "No issues found!".
- `grep -c "Edgy(" lib/pages/home_page.dart` → 1
- `grep -c "fadeStart: false" lib/pages/home_page.dart` → 1
- `grep -c "BlendMode.dstIn" lib/widgets/edgy.dart` → 1
- `fvm flutter test` passes.

## Don't touch

- The room picker button group at the top of `home_page.dart` (lines 37-60): it isn't scrollable.
- The vertical lists on other tabs: this fix is only for the horizontal chip row.
- No new dependencies. No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt (the codebase moved on since this plan was written).
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app now and one place to open to see it. Suggested: "The category chips on 我的家 now fade out at the right edge, so it's obvious the row scrolls. Open 我的家 and look under the room card."
