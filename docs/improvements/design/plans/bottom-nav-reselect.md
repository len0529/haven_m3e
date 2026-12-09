# Fix: Tapping the current tab again does nothing

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/bottom-nav-reselect
- **Needs new dependency**: none

## Why

Tapping the navigation item you're already on should scroll that page back to the top — it's muscle memory from every native app, and both Apple's HIG and Material spec it. In this app, tapping the highlighted item in the floating toolbar does nothing at all. When the page is already at the top, a second tap should focus the page's search field if it has one (only 動態 does).

## Context you need

- The project uses fvm: run Flutter/Dart through `fvm flutter …` / `fvm dart …`.
- Widgets come from `package:material_ui/material_ui.dart` (never import flutter/material.dart in this app) and `package:material_3_expressive/material_3_expressive.dart`.
- The main navigation is `M3EToolbar` in `lib/shell.dart`. **Why reselect is lost today:** when `onActiveIndexChanged` is set, the toolbar owns selection; a tap on the already-active item hits an early `return` inside the package (`_setActiveIndex`: `if (_activeIndex == index) return;`) and neither `onActiveIndexChanged` nor the action's `onPressed` is called. So the toolbar must be switched to the other supported mode: **no** `onActiveIndexChanged` / `activeIndex`, each `M3EToolbarAction` gets `active: <bool>`, and every tap runs that action's `onPressed` (which already calls `_go`). The package doc for this mode: "When null, taps only run the action — no internal selection", and `M3EToolbarAction.active` drives the highlighted look.
- Tabs: 0 = 我的家 (`HomePage`, a `CustomScrollView`), 1 = 場景 (`ScenesPage`, a `ListView`), 2 = 能源 (`EnergyPage`, a `ListView`), 3 = 動態 (`ActivityPage`, an `M3EList.scrollable` with a `M3ETextField` search above it). `M3EList.scrollable` takes `controller: ScrollController?`; `M3ETextField` takes `focusNode: FocusNode?`.
- Pages are rebuilt every time their tab is shown (the shell swaps them inside an `AnimatedSwitcher`), so the controllers must live outside the pages — static fields, exactly as in the article. They live as long as the app, because the toolbar is always on screen; don't dispose them.
- During the 280 ms tab cross-fade, an outgoing and an incoming copy of the same page can briefly both be attached to one controller; reading `offset` then would throw, so the helper bails out when more than one position is attached.

## Where

```dart
// lib/shell.dart:28 — current
  void _go(int i) => setState(() => _index = i);
```

```dart
// lib/shell.dart:113-153 — current (toolbar; only the lines this plan changes are relevant)
            child: M3EToolbar(
              alignment: Alignment.bottomCenter,
              colorStyle: M3EToolbarColorStyle.vibrant,
              safeArea: false,
              screenOffset: 0,
              activeIndex: _index,
              onActiveIndexChanged: _go,
              fabIcon: Icon(fabIcon),
              fabExpandsToolbar: false,
              onFabPressed: fabAction,
              semanticLabel: '主導覽',
              actions: <M3EToolbarItem>[
                M3EToolbarAction(
                  icon: M3EIcons.home,
                  label: '我的家',
                  tooltip: '我的家',
                  onPressed: () => _go(0),
                ),
                M3EToolbarAction(
                  icon: M3EIcons.auto_awesome,
                  label: '場景',
                  tooltip: '場景',
                  onPressed: () => _go(1),
                ),
                M3EToolbarAction(
                  icon: M3EIcons.bolt,
                  label: '能源',
                  tooltip: '能源',
                  onPressed: () => _go(2),
                ),
                M3EToolbarAction(
                  icon: store.unreadCount > 0
                      ? M3EIcons.notifications_active
                      : M3EIcons.notifications,
                  label: store.unreadCount > 0
                      ? '動態 ${store.unreadCount}'
                      : '動態',
                  tooltip: '動態',
                  onPressed: () => _go(3),
                ),
              ],
            ),
```

```dart
// lib/pages/home_page.dart:33-34 — current
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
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
// lib/pages/activity_page.dart:113-119 — current: search field
            child: M3ETextField(
              controller: _query,
              variant: M3ETextFieldVariant.outlined,
              label: '搜尋動態',
              leading: const Icon(M3EIcons.search),
              showClearButton: true,
            ),
```

```dart
// lib/pages/activity_page.dart:124-125 — current: results list
              child: M3EList.scrollable(
                outerRadius: 24,
```

## The fix

The article's `BottomNavigationReselect` shape, adapted to this app's four tabs. New file `lib/state/tab_reselect.dart`:

```dart
import 'package:material_ui/material_ui.dart';

/// Scroll-to-top / focus-search when the current tab is tapped again.
/// These live as long as the app, because the toolbar is always on screen.
class TabReselect {
  TabReselect._();

  static final ScrollController homeScrollController = ScrollController();
  static final ScrollController scenesScrollController = ScrollController();
  static final ScrollController energyScrollController = ScrollController();
  static final ScrollController activityScrollController = ScrollController();

  static final FocusNode activitySearchFocusNode = FocusNode();

  static void scrollToTopOrFocusSearch(int index) {
    // scroll to top
    final ScrollController scroller = switch (index) {
      0 => homeScrollController,
      1 => scenesScrollController,
      2 => energyScrollController,
      _ => activityScrollController,
    };

    // mid tab cross-fade two copies of a page can share the controller
    if (scroller.positions.length > 1) return;

    final bool atTop = !scroller.hasClients || scroller.offset <= 0;

    if (!atTop) {
      scroller.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    // already at top, focus search
    final FocusNode? searchFocus = switch (index) {
      3 => activitySearchFocusNode,
      _ => null,
    };

    searchFocus?.requestFocus();
  }
}
```

Shell, wired in the tap handler exactly like the article's `onTap`:

```dart
// target — lib/shell.dart
  void _go(int i) {
    if (i == _index) {
      TabReselect.scrollToTopOrFocusSearch(i);
      return;
    }
    setState(() => _index = i);
  }
```

```dart
// target — lib/shell.dart toolbar: selection driven by `active`, so re-taps reach onPressed
            child: M3EToolbar(
              alignment: Alignment.bottomCenter,
              colorStyle: M3EToolbarColorStyle.vibrant,
              safeArea: false,
              screenOffset: 0,
              fabIcon: Icon(fabIcon),
              fabExpandsToolbar: false,
              onFabPressed: fabAction,
              semanticLabel: '主導覽',
              actions: <M3EToolbarItem>[
                M3EToolbarAction(
                  icon: M3EIcons.home,
                  label: '我的家',
                  tooltip: '我的家',
                  active: _index == 0,
                  onPressed: () => _go(0),
                ),
                // … same for 場景 (active: _index == 1), 能源 (active: _index == 2), 動態 (active: _index == 3) …
              ],
            ),
```

## Steps

1. Create `lib/state/tab_reselect.dart` with exactly the code in "The fix".
2. `lib/shell.dart`:
   - Add `import 'state/tab_reselect.dart';` after `import 'state/home_store.dart';`.
   - Replace line 28 with the target `_go` above. If `_go` already has a block body from another plan (for example a `HapticsHelper.light();` line), keep that line as the first statement and add the `if (i == _index) { … return; }` right after it.
   - In the `M3EToolbar(` call, delete the two lines `activeIndex: _index,` and `onActiveIndexChanged: _go,`.
   - Add `active: _index == 0,` to the 我的家 action, `active: _index == 1,` to 場景, `active: _index == 2,` to 能源, `active: _index == 3,` to 動態 — each right before that action's `onPressed:` line. Leave the `onPressed: () => _go(n)` lines as they are.
3. `lib/pages/home_page.dart`: add `import '../state/tab_reselect.dart';` after `import '../state/home_store.dart';`, and add `controller: TabReselect.homeScrollController,` as the first argument of `CustomScrollView(` (line 33).
4. `lib/pages/scenes_page.dart`: add `import '../state/tab_reselect.dart';` after `import '../state/home_store.dart';`, and add `controller: TabReselect.scenesScrollController,` as the first argument of the `ListView(` at line 45.
5. `lib/pages/energy_page.dart`: add `import '../state/tab_reselect.dart';` after `import '../state/home_store.dart';`, and add `controller: TabReselect.energyScrollController,` as the first argument of the `ListView(` at line 40.
6. `lib/pages/activity_page.dart`: add `import '../state/tab_reselect.dart';` after `import '../state/home_store.dart';`; add `focusNode: TabReselect.activitySearchFocusNode,` right after `controller: _query,` in the `M3ETextField(`; add `controller: TabReselect.activityScrollController,` right after `outerRadius: 24,` in `M3EList.scrollable(`.
7. On the simulator, for each tab: scroll down, tap the highlighted toolbar item → page scrolls to top. On 動態 at the top, tap 動態 again → search field focuses and keyboard opens. Also confirm switching tabs still highlights the right item and the FAB still changes per tab.

## Check it

- `fvm dart analyze` exits with "No issues found!".
- `grep -c "onActiveIndexChanged" lib/shell.dart` → 0
- `grep -c "active: _index ==" lib/shell.dart` → 4
- `grep -c "TabReselect.scrollToTopOrFocusSearch" lib/shell.dart` → 1
- `grep -c "TabReselect.homeScrollController" lib/pages/home_page.dart` → 1
- `grep -c "TabReselect.scenesScrollController" lib/pages/scenes_page.dart` → 1
- `grep -c "TabReselect.energyScrollController" lib/pages/energy_page.dart` → 1
- `grep -c "TabReselect.activity" lib/pages/activity_page.dart` → 2
- `fvm flutter test` passes.

## Don't touch

- The toolbar's bottom `Padding` (`math.max(12, … - 12)`), `alignment`, `colorStyle`, `safeArea`, `screenOffset`, `fabIcon`, `fabExpandsToolbar`, `onFabPressed`: unchanged.
- The `AnimatedSwitcher` around the pages.
- Don't dispose the `TabReselect` controllers or focus node anywhere.
- No new dependencies. No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt (the codebase moved on since this plan was written). Exceptions: list `padding:` lines already changed by another plan (bottom spacing), and `_go` already given a block body by another plan (see step 2).
- `M3EToolbarAction` has no `active` parameter, or after step 2 the selected item no longer shows as highlighted. Revert the toolbar edits and report.
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app now and one place to open to see it. Suggested: "Tapping the toolbar item you're already on now scrolls that page back to the top, and on 動態 a second tap at the top jumps into search. Scroll down 我的家 and tap 我的家 again to see it."
