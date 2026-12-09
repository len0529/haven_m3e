import 'package:material_ui/material_ui.dart';

/// Breathing room at the end of a scrollable: as tall as the bottom system
/// bar (home indicator / gesture bar), or [minimum] when there is none.
/// Use this instead of SafeArea around scrollables: SafeArea shrinks the
/// viewport and cuts items off; this only pads the end.
class BottomPadding extends StatelessWidget {
  const BottomPadding({super.key});

  /// Extra space for the floating glass nav bar drawn over every tab
  /// (4 lift + 56 bar height + 24 breathing room).
  static const double floatingToolbar = 84;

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
