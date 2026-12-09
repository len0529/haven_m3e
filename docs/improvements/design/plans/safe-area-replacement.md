# Fix: The end of each list can sit under the floating toolbar and the system home bar

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/safe-area-replacement
- **Needs new dependency**: none

## Why

Every tab's list ends with a hard-coded gap (`120` or `140`) meant to clear the floating toolbar. That number ignores the height of the phone's own bottom system bar (home indicator / gesture bar), so on some devices the last item is cramped against the toolbar, on others there's wasted space. The gap should be computed from the real bottom system-bar height, with a fixed extra for the floating toolbar on top.

## Context you need

- The project uses fvm: run Flutter/Dart through `fvm flutter …` / `fvm dart …`.
- Widgets come from `package:material_ui/material_ui.dart` (a drop-in for `package:flutter/material.dart`; never import flutter/material.dart in this app) and `package:material_3_expressive/material_3_expressive.dart`.
- The main navigation is a floating `M3EToolbar` drawn **on top of** every tab's content (see `lib/shell.dart:106-112`). It is 64 logical pixels tall and sits `max(12, bottomSystemBar - 12)` above the screen bottom. So a list must end with: the bottom system bar height + the toolbar (64) + breathing room (24) = system bar + 88.
- Each page is the `body` of a `Scaffold` with no `bottomNavigationBar`, so `MediaQuery.viewPaddingOf(context).bottom` inside the pages is the real bottom system-bar height.

## Where

```dart
// lib/pages/home_page.dart:105-106 — current
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
```

```dart
// lib/pages/scenes_page.dart:45-46 — current
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 140),
```

```dart
// lib/pages/energy_page.dart:40-41 — current
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
```

```dart
// lib/pages/activity_page.dart:124-126 — current
              child: M3EList.scrollable(
                outerRadius: 24,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
```

```dart
// lib/widgets/scene_editor.dart:64-65 — current (full-screen dialog, no toolbar above it)
    return ListView(
      padding: const EdgeInsets.all(16),
```

## The fix

The article's `BottomPadding` helper, plus one constant for the floating toolbar. New file `lib/widgets/bottom_padding.dart`:

```dart
import 'package:material_ui/material_ui.dart';

/// Breathing room at the end of a scrollable: as tall as the bottom system
/// bar (home indicator / gesture bar), or [minimum] when there is none.
/// Use this instead of SafeArea around scrollables: SafeArea shrinks the
/// viewport and cuts items off; this only pads the end.
class BottomPadding extends StatelessWidget {
  const BottomPadding({super.key});

  /// Extra space for the floating M3EToolbar drawn over every tab
  /// (64 toolbar height + 24 breathing room).
  static const double floatingToolbar = 88;

  static double of(BuildContext context, {double minimum = 16}) {
    // Size of the bottom system bar.
    final double viewPadding = MediaQuery.viewPaddingOf(context).bottom;

    // Use the system bar size if it's bigger than the minimum,
    // otherwise fall back to the minimum.
    return viewPadding > minimum ? viewPadding : minimum;
  }

  @override
  Widget build(BuildContext context) => SizedBox(height: of(context));
}
```

Then each tab list ends with `BottomPadding.of(context) + BottomPadding.floatingToolbar`, and the scene editor (no toolbar over it) ends with `BottomPadding.of(context)`.

## Steps

1. Create `lib/widgets/bottom_padding.dart` with exactly the code in "The fix".
2. `lib/pages/home_page.dart`:
   - Add `import '../widgets/bottom_padding.dart';` after `import '../widgets/device_sheet.dart';`.
   - Replace lines 105-106 with:
     ```dart
               SliverPadding(
                 padding: EdgeInsets.fromLTRB(16, 16, 16, BottomPadding.of(context) + BottomPadding.floatingToolbar),
     ```
     (`const` is removed because the value is now computed.)
3. `lib/pages/scenes_page.dart`:
   - Add `import '../widgets/bottom_padding.dart';` after `import '../widgets/scene_editor.dart';`.
   - Replace line 46 with:
     ```dart
           padding: EdgeInsets.fromLTRB(16, 8, 16, BottomPadding.of(context) + BottomPadding.floatingToolbar),
     ```
4. `lib/pages/energy_page.dart`:
   - Add `import '../widgets/bottom_padding.dart';` after `import '../state/home_store.dart';`.
   - Replace line 41 with:
     ```dart
                 padding: EdgeInsets.fromLTRB(16, 16, 16, BottomPadding.of(context) + BottomPadding.floatingToolbar),
     ```
5. `lib/pages/activity_page.dart`:
   - Add `import '../widgets/bottom_padding.dart';` after `import '../state/home_store.dart';`.
   - Replace line 126 with:
     ```dart
                     padding: EdgeInsets.fromLTRB(16, 4, 16, BottomPadding.of(context) + BottomPadding.floatingToolbar),
     ```
6. `lib/widgets/scene_editor.dart`:
   - Add `import 'bottom_padding.dart';` after `import '../state/home_store.dart';`.
   - Replace line 65 with:
     ```dart
           padding: const EdgeInsets.all(16).copyWith(bottom: BottomPadding.of(context, minimum: 16)),
     ```
     If the analyzer complains about `const` here, drop `const` from `EdgeInsets.all(16)`.

## Check it

- `fvm dart analyze` exits with "No issues found!".
- `grep -c "BottomPadding.floatingToolbar" lib/pages/home_page.dart` → 1
- `grep -c "BottomPadding.floatingToolbar" lib/pages/scenes_page.dart` → 1
- `grep -c "BottomPadding.floatingToolbar" lib/pages/energy_page.dart` → 1
- `grep -c "BottomPadding.floatingToolbar" lib/pages/activity_page.dart` → 1
- `grep -c "BottomPadding.of" lib/widgets/scene_editor.dart` → 1
- `grep -cE "16, (120|140)\)" lib/pages/home_page.dart lib/pages/scenes_page.dart lib/pages/energy_page.dart lib/pages/activity_page.dart` → every file reports 0.
- `fvm flutter test` passes.

## Don't touch

- `lib/shell.dart`: the toolbar's own bottom offset (`math.max(12, … - 12)`) is deliberate and tuned; do not change it.
- `lib/widgets/device_sheet.dart` and `lib/widgets/theme_sheet.dart`: bottom sheets manage their own insets.
- Don't add `SafeArea` anywhere: that's exactly what this fix replaces.
- No new dependencies. No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt (the codebase moved on since this plan was written).
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app now and one place to open to see it. Suggested: "Every tab's list now ends with space computed from the phone's real bottom bar plus the floating toolbar, so the last item always clears both. Scroll to the very bottom of 動態 or 能源 to see it."
