import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../state/home_store.dart';

/// Haven's custom visual pieces (after BunPod's M3E approach): tinted icons inside shapes, section headers
/// with a count badge, shape buttons, and category colours.
///
/// The shape vocabulary is fixed to three to keep things calm:
/// - cookie9Sided: tappable primary actions
/// - clover4Leaf: content thumbnails (list leading)
/// - cookie4Sided: small icons

/// App-wide stylistic set: ss02 is Google Sans Flex's double-story g.
/// Anywhere that sets its own fontFeatures must include it, or it gets overridden.
const FontFeature kHavenStylistic = FontFeature.enable('ss02');

/// Tabular figures + stylistic set, for small numbers in lists and charts.
const List<FontFeature> kHavenTabular = <FontFeature>[FontFeature.tabularFigures(), kHavenStylistic];

/// Large text (numbers / titles): Google Sans Flex with standard strokes for digits and Latin (not the rounded
/// version, which feels too cute for data). Weight 500: large text builds hierarchy with size, not boldness.
/// CJK isn't covered and falls back to the system font at w500.
///
/// Large text (22pt and up) uses proportional figures with -2% tracking: tabular figures make "1" as wide
/// as "0", so big numbers like 717 or 26.4 look spaced out. Small text stays tabular so lists and charts align.
TextStyle havenDisplay(TextStyle base) {
  final double size = base.fontSize ?? 16;
  final bool large = size >= 22;
  return base.copyWith(
    fontFamily: 'HavenSans',
    fontWeight: FontWeight.w500,
    letterSpacing: large ? -size * 0.02 : 0,
    fontVariations: <FontVariation>[const FontVariation('wght', 500), FontVariation('opsz', size.clamp(8, 144))],
    fontFeatures: large ? const <FontFeature>[kHavenStylistic] : kHavenTabular,
  );
}

/// Brand title: BunPod-style wide bold Google Sans Flex (width 125, weight 850), with slightly rounded
/// corners (ROND 35, after Tomato's top titles) so the heavy type doesn't feel hard.
///
/// Only for a few "face" titles (app bar titles, in-page section headers, the Appearance sheet title);
/// values and ordinary titles use [havenDisplay], since too much wide bold type loses its punch.
/// CJK isn't covered by Flex and falls back to system bold, so the width only shows on Latin and digits.
TextStyle havenBrand(TextStyle base) {
  final double size = base.fontSize ?? 16;
  return base.copyWith(
    fontFamily: 'HavenSans',
    fontWeight: FontWeight.w800,
    letterSpacing: -size * 0.01,
    fontVariations: <FontVariation>[
      const FontVariation('wght', 850),
      const FontVariation('wdth', 125),
      const FontVariation('ROND', 35),
      FontVariation('opsz', size.clamp(8, 144)),
    ],
    fontFeatures: const <FontFeature>[kHavenStylistic],
  );
}

/// Each device category has one fixed container colour, consistent across chips, lists, device cards and energy rows.
extension DeviceKindColors on DeviceKind {
  (Color, Color) colors(M3EColorScheme s) => switch (this) {
    DeviceKind.climate => (s.primaryContainer, s.onPrimaryContainer),
    DeviceKind.light => (s.secondary, s.onSecondary),
    DeviceKind.security => (s.secondaryContainer, s.onSecondaryContainer),
    DeviceKind.media => (s.surfaceContainerHighest, s.onSurfaceVariant),
  };
}

/// A tinted icon inside a shape.
class ShapeIcon extends StatelessWidget {
  const ShapeIcon({
    super.key,
    required this.icon,
    required this.color,
    required this.iconColor,
    this.kind = M3EShapeKind.clover4Leaf,
    this.size = 48,
  });

  final IconData icon;
  final Color color;
  final Color iconColor;
  final M3EShapeKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    return M3EShapeContainer(
      kind: kind,
      width: size,
      height: size,
      color: color,
      child: Center(
        child: Icon(icon, size: size * 0.48, color: iconColor),
      ),
    );
  }
}

/// Shape button: M3EIconButton only offers circle / square, this adds the cookie shape.
class ShapeIconButton extends StatelessWidget {
  const ShapeIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.kind = M3EShapeKind.cookie9Sided,
    this.size = 44,
    this.color,
    this.iconColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final M3EShapeKind kind;
  final double size;
  final Color? color;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final M3EColorScheme s = M3ETheme.of(context).colorScheme;
    return M3ETooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            M3EHaptics.trigger(M3EHapticFeedback.light);
            onPressed();
          },
          child: ExcludeSemantics(
            child: ShapeIcon(
              icon: icon,
              kind: kind,
              size: size,
              color: color ?? s.surfaceContainerHigh,
              iconColor: iconColor ?? s.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// BunPod-style section header: a rounded-square count badge plus a bold title (smaller than the app bar title).
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.count,
    this.padding = const EdgeInsets.fromLTRB(4, 24, 4, 12),
  });

  final String title;
  final int? count;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme s = theme.colorScheme;
    return Padding(
      padding: padding,
      child: Row(
        children: <Widget>[
          if (count != null) ...<Widget>[
            Container(
              constraints: const BoxConstraints(minWidth: 28),
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: s.primaryContainer, borderRadius: BorderRadius.circular(10)),
              child: Text(
                '$count',
                style: havenDisplay(theme.typeScale.titleSmall).copyWith(color: s.onPrimaryContainer),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(title, style: havenBrand(theme.typeScale.titleLarge).copyWith(color: s.onSurface)),
          ),
        ],
      ),
    );
  }
}

/// Segmented group radius (after Tomato's segmented lists): a set of cards joins into one block,
/// big top corners on the first, big bottom corners on the last, small corners in between, and a 2pt gap
/// (matching M3EList; every list and card group in the app uses 28 / 8 / 2).
const double kSegmentGap = 2;

BorderRadius havenSegmentRadius(int index, int count, {double outer = 28, double inner = 8}) {
  final Radius o = Radius.circular(outer);
  final Radius i = Radius.circular(inner);
  final bool first = index == 0;
  final bool last = index == count - 1;
  return BorderRadius.only(
    topLeft: first ? o : i,
    topRight: first ? o : i,
    bottomLeft: last ? o : i,
    bottomRight: last ? o : i,
  );
}

/// Segmented card: normally the group's segmented radius; when pressed all four corners go large,
/// so the pressed card lifts out of the group (the M3E list press morph).
class SegmentedCard extends StatefulWidget {
  const SegmentedCard({super.key, required this.index, required this.count, required this.builder, this.outer = 28});

  final int index;
  final int count;
  final double outer;

  /// Hands the computed radius and state callback to [M3ECard]'s borderRadius / onStateChanged.
  final Widget Function(BorderRadius radius, ValueChanged<M3EInteractionState> onStateChanged) builder;

  @override
  State<SegmentedCard> createState() => _SegmentedCardState();
}

class _SegmentedCardState extends State<SegmentedCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = _pressed
        ? BorderRadius.circular(widget.outer)
        : havenSegmentRadius(widget.index, widget.count, outer: widget.outer);
    return widget.builder(radius, (M3EInteractionState s) {
      if (s.pressed != _pressed) setState(() => _pressed = s.pressed);
    });
  }
}

/// Colours for the high-chroma toggle buttons (M3E toggle button):
/// unselected is a borderless neutral block; selected fills with the seed container (sage) and the pill
/// tightens into a rounded square. Matches the nav bar and room picker. Not primary, because Haven's
/// primary is charcoal / cream and selection would turn into a black-and-white block. Shared by every
/// selectable button group in the app.
///
/// On a card that is already surfaceContainerHigh, pass [background] (usually
/// surfaceContainerHighest) so the unselected buttons don't melt into the card.
M3EButtonDecoration havenToggleDecoration(M3EColorScheme s, {Color? background}) => M3EButtonDecoration.styleFrom(
  backgroundColor: background ?? s.surfaceContainerHigh,
  foregroundColor: s.onSurfaceVariant,
  selectedBackgroundColor: s.primaryContainer,
  selectedForegroundColor: s.onPrimaryContainer,
  selectedRadius: 14,
);
