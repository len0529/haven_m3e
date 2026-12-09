# Fix: The keyboard pops back up after closing a picker or sheet

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/unfocus-before-modal
- **Needs new dependency**: none

## Why

When a text field is focused and the user taps something that opens a modal, the field keeps its focus underneath. When the modal closes, focus returns and the keyboard springs back up, even though the user had moved on. Two places in this app do this: typing a scene name in 新增場景 then tapping the time button (time picker), and typing in 動態's search then tapping the palette icon (theme sheet).

## Context you need

- The project uses fvm: run Flutter/Dart through `fvm flutter …` / `fvm dart …`.
- Widgets come from `package:material_ui/material_ui.dart` (never import flutter/material.dart in this app); `FocusManager` comes from it.
- The fix is one line before opening the modal: `FocusManager.instance.primaryFocus?.unfocus();`.
- Use `FocusManager`, **not** `FocusScope.of(context)`: `FocusScope.of` looks for the nearest focus scope in the widget tree, while `FocusManager` holds whatever is actually focused (here, a field in a different part of the tree from the button).
- `shellActions(context)` in `lib/shell.dart` builds the palette / dark-mode buttons used in every tab's app bar, including 動態's (passed in as `widget.actions`), which sits right above the 搜尋動態 field.

## Where

```dart
// lib/widgets/scene_editor.dart:89-96 — current: time button in 新增場景, below the 場景名稱 field
            M3EButton.tonal(
              icon: const Icon(M3EIcons.schedule),
              onPressed: () async {
                final M3ETime? t = await M3ETimePicker.show(context, initialTime: draft.time);
                if (t != null) setState(() => draft.time = t);
              },
              label: Text(formatTime(draft.time)),
            ),
```

```dart
// lib/shell.dart:168-173 — current: palette button (opens the theme bottom sheet)
    M3EIconButton(
      variant: M3EIconButtonVariant.standard,
      icon: const Icon(M3EIcons.palette_outlined),
      tooltip: '主題色',
      onPressed: () => showThemeSheet(context),
    ),
```

## The fix

```dart
// target — lib/widgets/scene_editor.dart
              onPressed: () async {
                // Close the keyboard first, or it reopens when the picker closes.
                FocusManager.instance.primaryFocus?.unfocus();
                final M3ETime? t = await M3ETimePicker.show(context, initialTime: draft.time);
                if (t != null) setState(() => draft.time = t);
              },
```

```dart
// target — lib/shell.dart
    M3EIconButton(
      variant: M3EIconButtonVariant.standard,
      icon: const Icon(M3EIcons.palette_outlined),
      tooltip: '主題色',
      onPressed: () {
        // Close the keyboard first, or it reopens when the sheet closes.
        FocusManager.instance.primaryFocus?.unfocus();
        showThemeSheet(context);
      },
    ),
```

## Steps

1. `lib/widgets/scene_editor.dart` line 91: inside the `onPressed: () async {` of the time `M3EButton.tonal`, insert the comment and `FocusManager.instance.primaryFocus?.unfocus();` as the first statement, before `final M3ETime? t = …`.
2. `lib/shell.dart` line 172: replace `onPressed: () => showThemeSheet(context),` with the block-body `onPressed` from the target.
3. On the simulator: 場景 → FAB (+) → type in 場景名稱 → tap the time button → pick a time and confirm: the keyboard stays closed. 動態 → type in 搜尋動態 → tap the palette icon → close the sheet: the keyboard stays closed.

## Check it

- `fvm dart analyze` exits with "No issues found!".
- `grep -c "FocusManager.instance.primaryFocus?.unfocus()" lib/widgets/scene_editor.dart` → 1
- `grep -c "FocusManager.instance.primaryFocus?.unfocus()" lib/shell.dart` → 1
- `grep -c "FocusScope.of" lib/widgets/scene_editor.dart lib/shell.dart` → both report 0
- `fvm flutter test` passes.

## Don't touch

- The dark-mode toggle button next to the palette (`lib/shell.dart:174-179`): it doesn't open a modal.
- Modals opened from screens with no text field (device sheet, scene time picker on 場景 cards, date range picker on 能源, 智慧建議 side sheet): no field can be focused there.
- No new dependencies. No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt (the codebase moved on since this plan was written).
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app now and one place to open to see it. Suggested: "Opening the time picker in 新增場景 or the theme sheet from 動態 now closes the keyboard for good, so it no longer jumps back when the modal closes. Type a scene name, then tap the time button to see it."
