# Fix: Key moments happen in silence — no haptic feedback

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/haptic-feedback
- **Needs new dependency**: `haptic_feedback` (latest `^0.9.0+2` at time of writing) — the article's fix. Flutter's built-in `HapticFeedback` (and this app's `M3EHaptics`, which wraps it) only has light/medium/heavy impacts and a selection click; it has no **success / warning / error** patterns, which are what "scene finished", "form incomplete" and "deleted" should feel like.

## Why

Switching tabs, running a scene, saving, deleting and pull-to-refresh all happen with no physical response, so the app feels flat in the hand. A subtle vibration on these moments makes it feel responsive. Only the device tiles on 我的家 vibrate today (`haptic: M3EHapticFeedback.light` on `M3ECard`), which shows how much is missing elsewhere.

## Context you need

- The project uses fvm: run Flutter/Dart through `fvm flutter …` / `fvm dart …`.
- Widgets come from `package:material_ui/material_ui.dart` (never import flutter/material.dart in this app).
- Pairing guide from the article: **success** = task completed / form submitted; **warning** = incomplete form; **error** = failed request; **light** = tap a tab bar item, toggle a switch; **medium** = pull-to-refresh triggers; **heavy** = confirm a deletion. "The best haptic experience is one that people may not be conscious of, but miss when it's turned off."
- Calls are fire-and-forget: call `HapticsHelper.x();` without `await` unless the surrounding code is already async and awaiting is harmless.

## Where

```dart
// lib/shell.dart:28 — current: tab switch
  void _go(int i) => setState(() => _index = i);
```

```dart
// lib/shell.dart:49-56 — current: 離家模式 FAB (turns everything off and locks)
      0 => (
        M3EIcons.directions_walk,
        '離家模式',
        () {
          store.leaveHome();
          M3ESnackbar.show(context, message: '離家模式：已關閉所有裝置並上鎖');
        },
      ),
```

```dart
// lib/shell.dart:58-68 — current: 節能模式 FAB (a toggle)
      2 => (
        store.ecoMode ? M3EIcons.eco : M3EIcons.energy_savings_leaf,
        '節能模式',
        () {
          store.setEco(!store.ecoMode);
          M3ESnackbar.show(
            context,
            message: store.ecoMode ? '節能模式已開啟，預估省電 18%' : '節能模式已關閉',
          );
        },
      ),
```

```dart
// lib/shell.dart:69 — current: 全部標為已讀 FAB
      _ => (M3EIcons.done_all, '全部標為已讀', () => store.markRead(store.events)),
```

```dart
// lib/pages/scenes_page.dart:31-36 — current: scene finished running
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    nav.pop();
    store.runScene(scene);
    if (mounted) {
      M3ESnackbar.show(context, message: '「${scene.name}」完成，${scene.deviceIds.length} 台裝置已更新');
    }
```

```dart
// lib/pages/scenes_page.dart:231-233 — current: scene deletion confirmed
    if (ok != true || !context.mounted) return;
    final int index = store.scenes.indexOf(s);
    store.removeScene(s);
```

```dart
// lib/widgets/scene_editor.dart:19-24 — current: save pressed in 新增場景
      final String name = draft.name.text.trim();
      if (name.isEmpty || draft.devices.isEmpty) {
        M3ESnackbar.show(context, message: '請輸入名稱並至少選擇一台裝置');
        return;
      }
      store.addScene(
```

```dart
// lib/pages/activity_page.dart:40-45 — current: activity items deleted
  void _delete(HomeStore store, List<ActivityEvent> items) {
    final List<(int, ActivityEvent)> removed = <(int, ActivityEvent)>[
      for (final ActivityEvent e in items) (store.events.indexOf(e), e),
    ];
    _selection.clear();
    store.removeEvents(items);
```

```dart
// lib/pages/home_page.dart:31-32 — current: pull-to-refresh
    return M3ERefreshIndicator(
      onRefresh: store.refresh,
```

```dart
// lib/pages/activity_page.dart:122-123 — current: pull-to-refresh
            child: M3ERefreshIndicator(
              onRefresh: store.refresh,
```

## The fix

The article's `HapticsHelper`, verbatim. New file `lib/utils/haptics_helper.dart`:

```dart
import 'package:haptic_feedback/haptic_feedback.dart';

class HapticsHelper {
  HapticsHelper._();

  static bool? _canVibrate;

  static Future<void> _vibrate(HapticsType type) async {
    _canVibrate ??= await Haptics.canVibrate();

    if (_canVibrate ?? false) {
      await Haptics.vibrate(type);
    }
  }

  // Declarative shorthand for each type
  static Future<void> success() => _vibrate(HapticsType.success);
  static Future<void> warning() => _vibrate(HapticsType.warning);
  static Future<void> error() => _vibrate(HapticsType.error);
  static Future<void> light() => _vibrate(HapticsType.light);
  static Future<void> medium() => _vibrate(HapticsType.medium);
  static Future<void> heavy() => _vibrate(HapticsType.heavy);
  static Future<void> selection() => _vibrate(HapticsType.selection);
}
```

Then one call at each moment:

| Moment | Call |
|---|---|
| Tab switch (`_go`) | `HapticsHelper.light()` |
| 離家模式 done | `HapticsHelper.success()` |
| 節能模式 toggled | `HapticsHelper.light()` |
| 全部標為已讀 | `HapticsHelper.success()` |
| Scene finished running | `HapticsHelper.success()` |
| Scene deletion confirmed | `HapticsHelper.heavy()` |
| 新增場景 save with missing fields | `HapticsHelper.warning()` |
| 新增場景 saved | `HapticsHelper.success()` |
| Activity items deleted | `HapticsHelper.medium()` |
| Pull-to-refresh triggered (home, activity) | `HapticsHelper.medium()` |

## Steps

1. From the project root run `fvm flutter pub add haptic_feedback`. Confirm `pubspec.yaml` lists `haptic_feedback:` under `dependencies:`.
2. Create `lib/utils/haptics_helper.dart` with exactly the code in "The fix".
3. `lib/shell.dart`:
   - Add `import 'utils/haptics_helper.dart';` after `import 'state/home_store.dart';`.
   - Replace line 28 with:
     ```dart
       void _go(int i) {
         HapticsHelper.light();
         setState(() => _index = i);
       }
     ```
     If `_go` has already been turned into a block body by another plan (for example it now checks `if (i == _index) { … return; }` for scroll-to-top), keep everything it has and only insert `HapticsHelper.light();` as its first statement.
   - In the 離家模式 closure (lines 52-55), add `HapticsHelper.success();` right after `store.leaveHome();`.
   - In the 節能模式 closure (lines 61-67), add `HapticsHelper.light();` right after `store.setEco(!store.ecoMode);`.
   - Replace line 69 with:
     ```dart
           _ => (M3EIcons.done_all, '全部標為已讀', () {
             store.markRead(store.events);
             HapticsHelper.success();
           }),
     ```
4. `lib/pages/scenes_page.dart`:
   - Add `import '../utils/haptics_helper.dart';` after `import '../widgets/scene_editor.dart';`.
   - In `_run`, add `HapticsHelper.success();` right after `store.runScene(scene);` (line 33).
   - In `_confirmDelete`, add `HapticsHelper.heavy();` right after `store.removeScene(s);` (line 233).
5. `lib/widgets/scene_editor.dart`:
   - Add `import '../utils/haptics_helper.dart';` after `import '../state/home_store.dart';`.
   - Inside the `if (name.isEmpty || draft.devices.isEmpty) {` block, add `HapticsHelper.warning();` as the first line (before `M3ESnackbar.show`).
   - Add `HapticsHelper.success();` right before `Navigator.of(context, rootNavigator: true).pop();` (line 34).
6. `lib/pages/activity_page.dart`:
   - Add `import '../utils/haptics_helper.dart';` after `import '../state/home_store.dart';`.
   - In `_delete`, add `HapticsHelper.medium();` right after `store.removeEvents(items);`.
   - Replace `onRefresh: store.refresh,` (line 123) with:
     ```dart
                   onRefresh: () {
                     HapticsHelper.medium();
                     return store.refresh();
                   },
     ```
7. `lib/pages/home_page.dart`:
   - Add `import '../utils/haptics_helper.dart';` after `import '../widgets/device_sheet.dart';`.
   - Replace `onRefresh: store.refresh,` (line 32) with the same closure as step 6.
8. Run on a physical iPhone (the simulator has no haptics) and feel each moment in the table.

## Check it

- `fvm dart analyze` exits with "No issues found!".
- `grep -c "haptic_feedback:" pubspec.yaml` → 1
- `grep -c "HapticsHelper\." lib/shell.dart` → 4
- `grep -c "HapticsHelper\." lib/pages/scenes_page.dart` → 2
- `grep -c "HapticsHelper\." lib/widgets/scene_editor.dart` → 2
- `grep -c "HapticsHelper\." lib/pages/activity_page.dart` → 2
- `grep -c "HapticsHelper\." lib/pages/home_page.dart` → 1
- `fvm flutter test` passes. (If it fails with a `MissingPluginException` from haptic_feedback, that's the test environment having no platform channel: wrap the body of `_vibrate` in `try { … } on Exception { /* no haptics available */ }` and re-run.)

## Don't touch

- `_DeviceTile` in `lib/pages/home_page.dart` already vibrates via `haptic: M3EHapticFeedback.light`; leave it.
- Don't add haptics to every button: the table is the complete list. Over-vibrating is worse than none.
- Don't replace or remove `M3EHaptics` / `M3EHapticFeedback` usages from the package.
- No other new dependencies. No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt (the codebase moved on since this plan was written). Exceptions: `_go` already changed by another plan (see step 3), and `onRefresh` / padding lines nearby already changed by another plan — then insert the haptic call into whatever is there now.
- `haptic_feedback`'s API doesn't have `Haptics.canVibrate()`, `Haptics.vibrate(...)` and `HapticsType.success/warning/error/light/medium/heavy/selection` (the package changed).
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app now and one place to open to see it. Suggested: "Tab switches, finished scenes, saves, deletions and pull-to-refresh now give a subtle vibration matched to what happened. Run a scene from 場景 on a real iPhone to feel the success tap."
