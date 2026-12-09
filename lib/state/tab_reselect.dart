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
      scroller.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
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
