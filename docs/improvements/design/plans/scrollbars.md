# Fix: Long pages show no scrollbar on phones

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/scrollbars
- **Needs new dependency**: none

## Why

A scrollbar tells the user where they are in a page and how much is left. Flutter only adds one automatically on desktop and web; on iPhone and Android it's the app's job, and this app has none anywhere — not on 我的家, 場景, 能源, 動態, nor in the 新增場景 form.

## Context you need

- The project uses fvm: run Flutter/Dart through `fvm flutter …` / `fvm dart …`.
- Widgets come from `package:material_ui/material_ui.dart` (a drop-in for `package:flutter/material.dart`; never import flutter/material.dart in this app). It provides `MaterialScrollBehavior`, `Scrollbar`, `ScrollableDetails`, `axisDirectionToAxis`.
- The app root is `M3EMaterialApp` in `lib/main.dart`. It forwards a `scrollBehavior:` argument to the underlying `MaterialApp`, so one override there reaches every scroll view in the app.
- The article offers two approaches; this plan uses the **automatic** one (app-wide `scrollBehavior`), because every vertical scrollable in the app should get one and there are no hand-added scrollbars that could clash.
- `Scrollbar` from material_ui is adaptive: on iOS it renders the thin Cupertino-style bar, on Android the Material one.
- Only **vertical** scrollables get a bar (the catalog rule is about vertical lists). The horizontal category-chip row on 我的家 must stay bar-free, so the behavior returns the child untouched for horizontal axes.

## Where

No scroll view in the app has a scrollbar. The app root, where the fix goes:

```dart
// lib/main.dart:38-51 — current
            child: M3EMaterialApp(
              title: 'Haven',
              debugShowCheckedModeBanner: false,
              drawUnderSystemBars: true,
              // 卡片改用 M3E extra-large 圓角（28），比預設 12 更貼近官方 Expressive 示範。
              data: M3EThemeData.light(
                seedColor: _settings.seed,
              ).copyWith(cardTheme: M3ECardTheme.defaults.copyWith(radius: 28)),
              autoTheming: _settings.mode == AppearanceMode.system,
              initialTheme: _settings.mode == AppearanceMode.dark ? Brightness.dark : Brightness.light,
              dynamicColoring: _settings.dynamicColoring,
              controller: _settings.themeController,
              home: const HavenShell(),
            ),
```

Vertical scrollables this will cover: `lib/pages/home_page.dart:33` (`CustomScrollView`), `lib/pages/scenes_page.dart:45` (`ListView`), `lib/pages/energy_page.dart:40` (`ListView`), `lib/pages/activity_page.dart:124` (`M3EList.scrollable`, a `ListView` inside), `lib/widgets/scene_editor.dart:64` (`ListView`), plus package-internal scrollables (bottom sheets, side sheet, pickers).

## The fix

The article's `AlwaysScrollbarBehavior`, limited to vertical axes. New file `lib/widgets/always_scrollbar_behavior.dart`:

```dart
import 'package:material_ui/material_ui.dart';

/// Shows a scrollbar on every vertical scrollable, on mobile too
/// (Flutter only does it automatically on desktop and web).
class AlwaysScrollbarBehavior extends MaterialScrollBehavior {
  const AlwaysScrollbarBehavior();

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) {
    // Horizontal rows (e.g. the category chips) stay bar-free.
    if (axisDirectionToAxis(details.direction) == Axis.horizontal) {
      return child;
    }

    return Scrollbar(
      controller: details.controller,
      child: child,
    );
  }
}
```

```dart
// target — lib/main.dart
            child: M3EMaterialApp(
              title: 'Haven',
              debugShowCheckedModeBanner: false,
              drawUnderSystemBars: true,
              scrollBehavior: const AlwaysScrollbarBehavior(),
              // … everything else unchanged …
```

## Steps

1. Create `lib/widgets/always_scrollbar_behavior.dart` with exactly the code in "The fix".
2. `lib/main.dart`: add `import 'widgets/always_scrollbar_behavior.dart';` after `import 'state/home_store.dart';`.
3. `lib/main.dart`: add `scrollBehavior: const AlwaysScrollbarBehavior(),` right after `drawUnderSystemBars: true,` (line 41). Change nothing else.
4. On the iOS simulator, scroll 我的家, 場景, 能源, 動態 and the 新增場景 form: a thin scrollbar appears on the right while scrolling. Scroll the category chips sideways on 我的家: no bar appears under them. Pull-to-refresh on 我的家 and 動態 still works.

## Check it

- `fvm dart analyze` exits with "No issues found!".
- `grep -c "scrollBehavior: const AlwaysScrollbarBehavior()" lib/main.dart` → 1
- `grep -c "Axis.horizontal" lib/widgets/always_scrollbar_behavior.dart` → 1
- `fvm flutter test` passes.

## Don't touch

- Don't wrap individual pages in `Scrollbar` as well: a manual scrollbar plus the app-wide one clash and both stop working right.
- `M3EMaterialApp`'s other arguments (`data`, `autoTheming`, `initialTheme`, `dynamicColoring`, `controller`, `home`).
- No new dependencies. No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt (the codebase moved on since this plan was written).
- `M3EMaterialApp` has no `scrollBehavior` parameter.
- A scrollbar shows twice on any page, or the scrollbar throws "ScrollController not attached" / "attached to multiple scroll views" errors in the debug console. Revert and report.
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app now and one place to open to see it. Suggested: "Every vertical page now shows a slim scrollbar while scrolling, so users can see where they are and how much is left; the sideways chip row stays clean. Scroll 動態 or 能源 to see it."
