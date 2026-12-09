# Fix: Users never discover the swipe actions on the activity list

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/flutter-slidable-controller
- **Needs new dependency**: `shared_preferences` — to remember on disk that the swipe hint was already shown, so it plays only once ever (the article uses the `once` package for this; `shared_preferences` is the Flutter team's own package and does the same with one boolean). The article's `flutter_slidable` is **not** needed: this app's list (`M3EList` from `material_3_expressive`) already ships a controller that opens and closes swipe actions programmatically.

## Why

Each row on the 動態 (activity) tab hides two actions: swipe right to mark it read, swipe left to delete it. Users without that muscle memory never find them. The first time someone opens the tab, briefly slide the first row open to one side, close it, then the other side, so they see the gesture once.

## Context you need

- The project uses fvm: run Flutter/Dart through `fvm flutter …` / `fvm dart …`.
- Widgets come from `package:material_ui/material_ui.dart` (never import flutter/material.dart in this app) and `package:material_3_expressive/material_3_expressive.dart`.
- `M3EList.scrollable(...)` takes `dismissController: M3EDismissibleListController?`. That controller (in the package at `lib/components/lists/controllers/m3e_dismissible_list_controller.dart`) has:
  - `void reveal(int index, {bool leading = true})` — animates row `index` open to its leading (swipe-right) actions when `leading: true`, or trailing (swipe-left) actions when `leading: false`.
  - `void close()` — animates any open row closed.
  - `bool get isAttached`.
  It has no `dispose()`; it does not need one.
- `ActivityPage` is re-created every time the user switches to the 動態 tab, so `initState` runs on each visit. The "already shown" flag on disk is what makes the hint play only once.

## Where

```dart
// lib/pages/activity_page.dart:17-32 — current
class _ActivityPageState extends State<ActivityPage> {
  final M3ESelectionController _selection = M3ESelectionController();
  final TextEditingController _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(_selection.clear));
  }

  @override
  void dispose() {
    _selection.dispose();
    _query.dispose();
    super.dispose();
  }
```

```dart
// lib/pages/activity_page.dart:124-129 — current
              child: M3EList.scrollable(
                outerRadius: 24,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                itemCount: items.length,
                selection: true,
                selectionController: _selection,
```

The rows' swipe actions (unchanged by this plan) are at `lib/pages/activity_page.dart:151-169`: leading = mark read, trailing = delete.

## The fix

The article's preview sequence (wait for the page to settle → open start side → hold → close → pause → open end side → hold → close), driven by `M3EDismissibleListController` instead of `SlidableController`, and gated by a persisted flag instead of `Once.runOnce`:

```dart
// target — additions to _ActivityPageState
  final M3EDismissibleListController _swipe = M3EDismissibleListController();

  static const String _swipeHintKey = 'activity_swipe_hint_shown';

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(_selection.clear));
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowSwipeHint());
  }

  /// Plays the swipe preview on the first row, once ever.
  Future<void> _maybeShowSwipeHint() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_swipeHintKey) ?? false) return;
    if (!mounted || HomeScope.of(context).events.isEmpty) return;
    await prefs.setBool(_swipeHintKey, true);

    // let the page finish settling first
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    // peek the mark-read action (leading = swipe right)
    _swipe.reveal(0, leading: true);

    // hold it open long enough for the user to notice
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    _swipe.close();

    // brief pause before showing the other side
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    // peek the delete action (trailing = swipe left)
    _swipe.reveal(0, leading: false);

    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    _swipe.close();
  }
```

(The pause before the second side is 700 ms instead of the article's 400 ms because `close()` here doesn't return a Future: 700 ms covers the ~300 ms close animation plus the article's 400 ms pause.)

And the list gets the controller:

```dart
// target — lib/pages/activity_page.dart
              child: M3EList.scrollable(
                outerRadius: 24,
                dismissController: _swipe,
                // … every other argument unchanged …
```

## Steps

1. From the project root run `fvm flutter pub add shared_preferences`. Confirm `pubspec.yaml` now lists `shared_preferences:` under `dependencies:`.
2. In `lib/pages/activity_page.dart`, add `import 'package:shared_preferences/shared_preferences.dart';` after `import 'package:material_ui/material_ui.dart';`.
3. In `_ActivityPageState`, add the `_swipe` field and the `_swipeHintKey` constant right after `final TextEditingController _query = TextEditingController();`.
4. Replace the `initState` (lines 21-25) with the target `initState` above (the existing `_query.addListener(...)` line stays, the `addPostFrameCallback` line is added after it).
5. Add the `_maybeShowSwipeHint` method right after `initState`. Do not change `dispose`.
6. In the `M3EList.scrollable(` call (line 124), add `dismissController: _swipe,` right after `outerRadius: 24,`. Change nothing else in that call.
7. Run the app on the iOS simulator (`fvm flutter run`), open the 動態 tab, and watch the first row slide right (blue "mark read"), close, slide left (red "delete"), close. Switch tabs and come back: it must not play again. To replay it during testing, uninstall the app from the simulator.

## Check it

- `fvm dart analyze` exits with "No issues found!".
- `grep -c "shared_preferences:" pubspec.yaml` → 1
- `grep -c "dismissController: _swipe" lib/pages/activity_page.dart` → 1
- `grep -c "_swipe.reveal(0" lib/pages/activity_page.dart` → 2
- `grep -c "activity_swipe_hint_shown" lib/pages/activity_page.dart` → 1
- `fvm flutter test` passes. (The widget test opens the home tab only; if it fails with a `MissingPluginException` from shared_preferences, add `SharedPreferences.setMockInitialValues(<String, Object>{});` as the first line of the test body in `test/widget_test.dart`, with the matching import, and re-run.)
- Step 7 shows the preview once and only once.

## Don't touch

- The scene cards on the 場景 tab (`lib/pages/scenes_page.dart`, `_SceneCard`) also have swipe actions, but they are `M3ECard(swipeMode: M3ECardSwipeMode.reveal)`. `M3ECard`'s `controller` (`M3ECardController`) only opens/closes the card's container transform; it cannot reveal swipe actions. There is no supported way to preview them, so leave them alone.
- The swipe actions themselves (`lib/pages/activity_page.dart:151-169`): don't change their icons, colors or callbacks.
- Don't add `flutter_slidable` or `once`.
- No other new dependencies. No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt (the codebase moved on since this plan was written). Exception: if the bottom padding value in the `M3EList.scrollable` call has already been changed by another plan, that's fine; just add the `dismissController` line.
- `M3EList.scrollable` has no `dismissController` parameter, or `M3EDismissibleListController` has no `reveal`/`close`.
- In step 7 the row doesn't move at all (the controller isn't attached to these rows). Don't try another mechanism; report it.
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app now and one place to open to see it. Suggested: "The first time someone opens 動態, the top row briefly slides open to show 'mark read' and then 'delete', teaching the swipe once. Uninstall and reinstall the app, then open 動態 to see it."
