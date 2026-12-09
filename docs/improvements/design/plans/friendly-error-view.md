# Fix: A broken widget shows a blank grey box (release) or a red error wall (debug)

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/friendly-error-view
- **Needs new dependency**: none

## Why

When any widget throws while building, Flutter replaces it with an empty grey box in release builds and a red screen of error text in debug. Users of the release build on the iPhone would just see a hole with no explanation. Replace it with a friendly "something went wrong" view in the app's own theme colors, with no technical text for users, the exception visible in debug, and a hidden long-press that copies the error for the developer.

## Context you need

- The project uses fvm: run Flutter/Dart through `fvm flutter …` / `fvm dart …`.
- Widgets come from `package:material_ui/material_ui.dart` — a drop-in for `package:flutter/material.dart` (same `Theme`, `ColorScheme`, `Material`, `Icons`, `StarBorder` …). **Never import `package:flutter/material.dart` in this app.** `package:flutter/services.dart` (Clipboard, HapticFeedback) and `package:flutter/foundation.dart` are fine to import.
- The app root `M3EMaterialApp` passes `theme: data.toThemeData()` (and a derived dark theme) to the underlying `MaterialApp`, so `Theme.of(context).colorScheme` inside the error view follows the user's chosen seed color and light/dark mode.
- The UI language is Traditional Chinese, so the user-facing strings are localized.
- `ErrorWidget.builder` must be set once, in `main`, before `runApp`.

## Where

```dart
// lib/main.dart:1-8 — current
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'shell.dart';
import 'state/app_settings.dart';
import 'state/home_store.dart';

void main() => runApp(const HavenApp());
```

Nothing in `lib/` sets `ErrorWidget.builder` today.

## The fix

New file `lib/widgets/friendly_error_view.dart` — the article's widget, with the import swapped to `material_ui` and the two user-facing strings localized:

```dart
import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Friendly replacement for Flutter's red error screen, installed via
/// [ErrorWidget.builder]. Release builds show no technical details; debug
/// builds add the exception and stack trace. A long press anywhere copies
/// the details to the clipboard.
///
/// Adapts to the space the broken widget occupied: a full layout when there
/// is room, an icon-only badge inside small slots.
class FriendlyErrorView extends StatefulWidget {
  const FriendlyErrorView({
    super.key,
    required this.details,
  });

  final FlutterErrorDetails details;

  @override
  State<FriendlyErrorView> createState() => _FriendlyErrorViewState();
}

class _FriendlyErrorViewState extends State<FriendlyErrorView> {
  Timer? _timer;
  bool _copied = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    HapticFeedback.mediumImpact();

    await Clipboard.setData(
      ClipboardData(
        text:
            '${widget.details.exceptionAsString()}\n\n${widget.details.stack}',
      ),
    );

    if (!mounted) return;

    setState(() => _copied = true);

    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;

    // The view can land anywhere in the tree, including where no Material or
    // Directionality ancestor exists, so it provides its own. The transparent
    // Material also prevents the yellow "missing Material" text underlines.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          container: true,
          label: '發生了一點問題，重新開啟 App 應該就能恢復。',
          child: ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPress: _copy,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints c) {
                  final bool full =
                      c.maxHeight.isFinite &&
                      c.maxHeight >= 320 &&
                      c.maxWidth.isFinite &&
                      c.maxWidth >= 300;

                  // Only fill bounded axes; under unbounded constraints
                  // (lists, FittedBox) the view sizes to its content.
                  return Container(
                    width: c.hasBoundedWidth ? c.maxWidth : null,
                    height: c.hasBoundedHeight ? c.maxHeight : null,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(full ? 0 : 28),
                    ),
                    child: full
                        ? _FullView(
                            details: widget.details,
                            copied: _copied,
                          )
                        : _CompactView(
                            details: widget.details,
                            copied: _copied,
                          ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FullView extends StatelessWidget {
  const _FullView({
    required this.details,
    required this.copied,
  });

  final FlutterErrorDetails details;
  final bool copied;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    final Widget header = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _Badge(
          size: 104,
          copied: copied,
        ),
        const SizedBox(height: 24),
        Text(
          '發生了一點問題',
          textAlign: TextAlign.center,
          style: tt.titleLarge?.copyWith(
            color: cs.onPrimaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '重新開啟 App 應該就能恢復。',
          textAlign: TextAlign.center,
          style: tt.bodyMedium?.copyWith(
            color: cs.onPrimaryContainer.withValues(alpha: 0.75),
          ),
        ),
      ],
    );

    // Centered while the content fits, scrollable once it doesn't: the
    // sliver forces the child to at least viewport height, and the centered
    // column simply grows past it when the debug stack trace is long.
    return CustomScrollView(
      slivers: <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            // Clear the status bar and home indicator; the view has no
            // Scaffold or SafeArea above it (and possibly no MediaQuery).
            padding: EdgeInsets.fromLTRB(
              32,
              (MediaQuery.maybePaddingOf(context)?.top ?? 0) + 32,
              32,
              (MediaQuery.maybePaddingOf(context)?.bottom ?? 0) + 32,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                header,
                if (kDebugMode) ...<Widget>[
                  const SizedBox(height: 32),
                  _DebugText(
                    '${details.exceptionAsString()}\n\n${details.stack}',
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CompactView extends StatelessWidget {
  const _CompactView({
    required this.details,
    required this.copied,
  });

  final FlutterErrorDetails details;
  final bool copied;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _Badge(
                size: 48,
                copied: copied,
              ),
              if (kDebugMode) ...<Widget>[
                const SizedBox(height: 8),
                SizedBox(
                  width: 240,
                  child: _DebugText(
                    details.exceptionAsString(),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The badge briefly swaps its "!" for a check after the hidden long-press
/// copy gesture, so regular users never see a hint.
class _Badge extends StatelessWidget {
  const _Badge({
    required this.size,
    required this.copied,
  });

  final double size;
  final bool copied;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;

    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: cs.primary,
        // A soft flower built with the SDK's StarBorder, so this file needs
        // no shape package.
        shape: const StarBorder(
          points: 12,
          innerRadiusRatio: 0.8,
          pointRounding: 0.7,
          valleyRounding: 0.3,
        ),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: Icon(
          copied ? Icons.check_rounded : Icons.priority_high_rounded,
          key: ValueKey<bool>(copied),
          color: cs.onPrimary,
          size: size * 0.4,
        ),
      ),
    );
  }
}

/// Exception text shown only in debug builds.
class _DebugText extends StatelessWidget {
  const _DebugText(this.text, {this.maxLines, this.textAlign});

  final String text;
  final int? maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;

    return Text(
      text,
      maxLines: maxLines,
      textAlign: textAlign,
      overflow: maxLines == null ? TextOverflow.fade : TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: 'monospace',
        fontFamilyFallback: const <String>['Menlo', 'Courier'],
        fontSize: 12,
        color: cs.onPrimaryContainer.withValues(alpha: 0.6),
      ),
    );
  }
}
```

And install it in `main`:

```dart
// target — lib/main.dart
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'shell.dart';
import 'state/app_settings.dart';
import 'state/home_store.dart';
import 'widgets/friendly_error_view.dart';

void main() {
  ErrorWidget.builder = (FlutterErrorDetails details) => FriendlyErrorView(details: details);
  runApp(const HavenApp());
}
```

## Steps

1. Create `lib/widgets/friendly_error_view.dart` with exactly the code in "The fix".
2. `lib/main.dart`: add `import 'widgets/friendly_error_view.dart';` after `import 'state/home_store.dart';`.
3. `lib/main.dart` line 8: replace `void main() => runApp(const HavenApp());` with the block-body `main` from the target.
4. Verify by hand, then undo: temporarily add `throw StateError('test');` as the first line of `_DeviceTile.build` in `lib/pages/home_page.dart`, hot-restart on the simulator, and confirm each device tile becomes a small rounded box with the flower badge (plus the exception text in debug) instead of red text. Long-press one: the "!" turns into a check. **Then remove that `throw` line** and hot-restart again.

## Check it

- `fvm dart analyze` exits with "No issues found!".
- `grep -c "ErrorWidget.builder" lib/main.dart` → 1
- `grep -c "package:flutter/material.dart" lib/widgets/friendly_error_view.dart` → 0
- `grep -c "throw StateError('test')" lib/pages/home_page.dart` → 0 (the step-4 test line was removed)
- `fvm flutter test` passes.

## Don't touch

- `HavenApp` and everything below it in `lib/main.dart`: only `main()` and the imports change.
- Don't catch or swallow errors anywhere else (no `FlutterError.onError` changes); this only replaces what a broken widget looks like.
- No new dependencies. No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt (the codebase moved on since this plan was written).
- `material_ui` doesn't provide `StarBorder`, `Icons.check_rounded` or `Icons.priority_high_rounded` (analyzer errors on those names). Report; don't switch to `package:flutter/material.dart`.
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app now and one place to open to see it. Suggested: "If a widget ever fails to build, users now see a calm '發生了一點問題' card in the app's own colors instead of a blank grey hole, and a long press copies the real error. The quickest way to see it is the temporary throw described in step 4."
