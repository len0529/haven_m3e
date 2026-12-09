import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// App snackbar style:
/// - floats above the bottom toolbar (64dp + gap) so it never covers the nav;
/// - larger corners, height and padding, closer to M3 Expressive's rounded feel.
class HavenSnackbarTheme extends M3ESnackbarTheme {
  const HavenSnackbarTheme()
    : super(
        singleLineMinHeight: 56,
        twoLineMinHeight: 72,
        maxWidth: 560,
        startPadding: 20,
        verticalPadding: 10,
        overlayBottomInset: 64,
      );

  /// How long messages with an action (like Undo) stay. The package default keeps them forever, so set it explicitly.
  static const Duration actionDuration = Duration(seconds: 5);

  @override
  BorderRadius get borderRadius => BorderRadius.circular(20);
}
