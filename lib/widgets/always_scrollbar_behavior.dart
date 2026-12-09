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

    return Scrollbar(controller: details.controller, child: child);
  }
}
