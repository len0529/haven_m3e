# Fix: The keyboard stays up after the user scrolls away from a text field

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/dismiss-keyboard-on-scroll
- **Needs new dependency**: none

## Why

In two places the user types and then scrolls to see what's below: naming a scene in 新增場景 then scrolling down to tick devices, and searching 動態 then scrolling the results. The keyboard stays up and covers half the screen. Scrolling means they're done with the field, so it should close the keyboard for them.

## Context you need

- The project uses fvm: run Flutter/Dart through `fvm flutter …` / `fvm dart …`.
- Widgets come from `package:material_ui/material_ui.dart` (never import flutter/material.dart in this app). `ScrollViewKeyboardDismissBehavior` and `ScrollConfiguration` come from it.
- Every Flutter scroll view (`ListView`, `CustomScrollView`, …) takes `keyboardDismissBehavior`. Set to `ScrollViewKeyboardDismissBehavior.onDrag`, the focused field unfocuses the moment the user starts dragging.
- The activity list is `M3EList.scrollable` from `material_3_expressive`. It has **no** `keyboardDismissBehavior` parameter, but internally it builds a plain `ListView.builder` without setting one, so that `ListView` falls back to the inherited `ScrollConfiguration`'s behavior. Wrapping it in a `ScrollConfiguration` whose behavior has `keyboardDismissBehavior: onDrag` applies the same setting.
- This app has no chat screens, so `onDrag` is right everywhere it's applied here.

## Where

```dart
// lib/widgets/scene_editor.dart:64-73 — current: the 新增場景 form (name field, then devices list below)
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        M3ETextField(
          controller: draft.name,
          label: '場景名稱',
          supportingText: '例如：讀書時間、早晨咖啡',
          leading: const Icon(M3EIcons.edit),
          showClearButton: true,
        ),
```

```dart
// lib/pages/activity_page.dart:121-129 — current: search results list under the 搜尋動態 field
          Expanded(
            child: M3ERefreshIndicator(
              onRefresh: store.refresh,
              child: M3EList.scrollable(
                outerRadius: 24,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                itemCount: items.length,
                selection: true,
                selectionController: _selection,
```

## The fix

```dart
// target — lib/widgets/scene_editor.dart
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(16),
      // … children unchanged …
```

```dart
// target — lib/pages/activity_page.dart
          Expanded(
            child: M3ERefreshIndicator(
              onRefresh: store.refresh,
              child: ScrollConfiguration(
                // M3EList has no keyboardDismissBehavior parameter; its inner
                // ListView inherits this instead.
                behavior: ScrollConfiguration.of(context).copyWith(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                ),
                child: M3EList.scrollable(
                  // … every argument unchanged …
                ),
              ),
            ),
          ),
```

## Steps

1. `lib/widgets/scene_editor.dart` line 64: add `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,` as the first argument of `ListView(`. Change nothing else.
2. `lib/pages/activity_page.dart` lines 121-173: wrap the `M3EList.scrollable(...)` (the `child:` of `M3ERefreshIndicator`) in the `ScrollConfiguration(...)` shown in the target. Keep every argument of `M3EList.scrollable` exactly as it is; only re-indent and add the closing `),` for `ScrollConfiguration`.
3. On the simulator: open 場景 → the FAB (+) → tap 場景名稱, type, then drag the form up: the keyboard closes. Open 動態 → tap 搜尋動態, type a letter, then drag the list: the keyboard closes.

## Check it

- `fvm dart analyze` exits with "No issues found!".
- `grep -c "ScrollViewKeyboardDismissBehavior.onDrag" lib/widgets/scene_editor.dart` → 1
- `grep -c "ScrollViewKeyboardDismissBehavior.onDrag" lib/pages/activity_page.dart` → 1
- `grep -c "ScrollConfiguration(" lib/pages/activity_page.dart` → 1
- `fvm flutter test` passes.

## Don't touch

- `M3ERefreshIndicator`: it must stay the outermost wrapper of the list so pull-to-refresh keeps working.
- Other scroll views (home, scenes, energy): they contain no text field.
- Don't set `keyboardDismissBehavior` app-wide on `M3EMaterialApp`; apply it only where a text field sits above scrollable content.
- No new dependencies. No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt (the codebase moved on since this plan was written). Exception: the `padding:` values in these two calls may already have been changed by another plan (bottom spacing); that's fine, keep whatever is there.
- After step 2 dragging the activity list doesn't close the keyboard (the package started setting its own keyboardDismissBehavior). Report it; don't fork the package.
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app now and one place to open to see it. Suggested: "Scrolling now closes the keyboard in the 新增場景 form and the 動態 search results, so it no longer covers what the user scrolled to see. Search 動態 and then drag the list to see it."
