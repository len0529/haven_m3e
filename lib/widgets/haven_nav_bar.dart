import 'dart:ui' as ui;

import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// One navigation tab.
class HavenNavItem {
  const HavenNavItem({required this.icon, required this.selectedIcon, required this.label, this.dot = false});

  /// Outlined icon when unselected, filled when selected (from Tomato), so state isn't colour-only.
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// Small dot at the tab's top-right (e.g. unread activity).
  final bool dot;
}

/// Frosted-glass bottom navigation (after Google Photos):
/// a translucent pill holds the tabs; the selected tab is a solid icon + label pill, the rest are icons only.
/// A separate round glass button on the right holds the page's main action; with [menuItems] it becomes
/// a FAB menu that pops a list of related actions upward (after vivi-music).
class HavenNavBar extends StatelessWidget {
  const HavenNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
    required this.actionIcon,
    required this.actionTooltip,
    required this.onAction,
    this.menuItems,
    this.accent = false,
  });

  final List<HavenNavItem> items;
  final int index;
  final ValueChanged<int> onSelect;
  final IconData actionIcon;
  final String actionTooltip;
  final VoidCallback onAction;

  /// With 2–6 actions, the right-hand button becomes an [M3EFabMenu].
  final List<M3EFabMenuItem>? menuItems;

  /// Special state (e.g. away mode): the selected pill and FAB switch from primary to the secondary tone,
  /// like Tomato recolouring the whole nav when switching between focus and break.
  final bool accent;

  static const double height = 56;

  /// Inset from the glass pill's edge to the selected pill.
  static const double _inset = 8;

  /// M3 emphasized curve: fast start, long settle, so the indicator neither bounces nor drags.
  static const Duration _duration = Duration(milliseconds: 420);
  static const Curve _curve = Curves.easeInOutCubicEmphasized;

  @override
  Widget build(BuildContext context) {
    final M3EColorScheme s = M3ETheme.of(context).colorScheme;
    // English labels are longer; on narrow screens the whole bar scales down instead of wrapping or clipping.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _Glass(
            child: Padding(
              padding: const EdgeInsets.all(_inset),
              child: _Tabs(items: items, index: index, onSelect: onSelect, accent: accent),
            ),
          ),
          const SizedBox(width: 10),
          if (menuItems case final List<M3EFabMenuItem> menu)
            M3EFabMenu(
              items: menu,
              size: M3EFabSize.regular,
              color: accent ? M3EFabColor.secondaryFilled : M3EFabColor.primary,
              icon: Icon(actionIcon),
            )
          else
            M3ETooltip(
              message: actionTooltip,
              child: Semantics(
                button: true,
                label: actionTooltip,
                child: GestureDetector(
                  onTap: onAction,
                  child: _Glass(
                    child: SizedBox.square(
                      dimension: height,
                      child: Icon(actionIcon, size: 24, color: s.onSurface),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tab row: one solid indicator pill slides between tabs while the selected tab expands its label.
///
/// Each tab's width is computed up front (icon + padding, plus label width when selected); tabs and indicator
/// share one curve, so they line up every frame without a fade-out/fade-in flicker.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.items, required this.index, required this.onSelect, required this.accent});

  final List<HavenNavItem> items;
  final int index;
  final ValueChanged<int> onSelect;
  final bool accent;

  /// Horizontal padding of unselected tabs: icon only, padded out to a 46pt tap target.
  static const double _pad = 13;

  /// Horizontal padding inside the selected pill: tight, so it hugs the icon and label.
  static const double _selPad = 12;
  static const double _icon = 20;
  static const double _gap = 6;

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme s = theme.colorScheme;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    // Same weight selected or not, so widths don't jump mid-animation.
    final TextStyle label = theme.typeScale.titleSmall.copyWith(fontWeight: FontWeight.w600);
    final double itemHeight = HavenNavBar.height - HavenNavBar._inset * 2;

    double textWidth(String text) {
      final TextPainter p = TextPainter(
        text: TextSpan(text: text, style: label),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final double w = p.width;
      p.dispose();
      return w.ceilToDouble();
    }

    final List<double> labelWidths = <double>[for (final HavenNavItem item in items) textWidth(item.label)];
    final List<double> widths = <double>[
      for (int i = 0; i < items.length; i++)
        i == index ? _selPad * 2 + _icon + _gap + labelWidths[i] : _pad * 2 + _icon,
    ];
    double left = 0;
    for (int i = 0; i < index; i++) {
      left += widths[i];
    }

    return SizedBox(
      height: itemHeight,
      child: Stack(
        children: <Widget>[
          AnimatedPositioned(
            duration: HavenNavBar._duration,
            curve: HavenNavBar._curve,
            left: left,
            top: 0,
            bottom: 0,
            width: widths[index],
            child: TweenAnimationBuilder<Color?>(
              duration: HavenNavBar._duration,
              curve: HavenNavBar._curve,
              tween: ColorTween(end: accent ? s.secondary : s.primaryContainer),
              builder: (BuildContext context, Color? c, Widget? _) => DecoratedBox(
                decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(999)),
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 0; i < items.length; i++)
                _Tab(
                  item: items[i],
                  selected: i == index,
                  width: widths[i],
                  labelWidth: labelWidths[i],
                  style: label,
                  accent: accent,
                  onTap: () => onSelect(i),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.item,
    required this.selected,
    required this.width,
    required this.labelWidth,
    required this.style,
    required this.accent,
    required this.onTap,
  });

  final HavenNavItem item;
  final bool selected;
  final double width;
  final double labelWidth;
  final TextStyle style;
  final bool accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final M3EColorScheme s = M3ETheme.of(context).colorScheme;
    final Color onSel = accent ? s.onSecondary : s.onPrimaryContainer;
    final Color fg = selected ? onSel : s.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: HavenNavBar._duration,
          curve: HavenNavBar._curve,
          width: width,
          alignment: Alignment.center,
          // Width and content can differ by a fraction of a point mid-animation; clip so nothing overflows.
          clipBehavior: Clip.hardEdge,
          decoration: const BoxDecoration(),
          child: OverflowBox(
            maxWidth: double.infinity,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // The unread dot follows the icon (unselected tabs show only the icon).
                M3EBadge(
                  showDot: item.dot,
                  child: TweenAnimationBuilder<Color?>(
                    duration: HavenNavBar._duration,
                    curve: HavenNavBar._curve,
                    tween: ColorTween(end: fg),
                    // Outlined ↔ filled cross-fade with a little scale.
                    builder: (BuildContext context, Color? c, Widget? _) => AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (Widget child, Animation<double> a) => FadeTransition(
                        opacity: a,
                        child: ScaleTransition(scale: Tween<double>(begin: 0.8, end: 1).animate(a), child: child),
                      ),
                      child: Icon(
                        selected ? item.selectedIcon : item.icon,
                        key: ValueKey<bool>(selected),
                        size: _Tabs._icon,
                        color: c,
                      ),
                    ),
                  ),
                ),
                // The label grows from zero width on the same curve as the indicator.
                AnimatedContainer(
                  duration: HavenNavBar._duration,
                  curve: HavenNavBar._curve,
                  width: selected ? _Tabs._gap + labelWidth : 0,
                  clipBehavior: Clip.hardEdge,
                  decoration: const BoxDecoration(),
                  alignment: Alignment.centerLeft,
                  child: OverflowBox(
                    maxWidth: double.infinity,
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: _Tabs._gap),
                      child: AnimatedOpacity(
                        duration: HavenNavBar._duration,
                        curve: HavenNavBar._curve,
                        opacity: selected ? 1 : 0,
                        child: Text(item.label, maxLines: 1, style: style.copyWith(color: onSel)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Frosted-glass pill: blurs what's behind, translucent fill, no outline.
class _Glass extends StatelessWidget {
  const _Glass({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme s = theme.colorScheme;
    final bool dark = theme.brightness == Brightness.dark;
    final BorderRadius radius = BorderRadius.circular(999);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.32 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: (dark ? s.surfaceContainerHighest : s.surfaceContainerLowest).withValues(alpha: dark ? 0.62 : 0.7),
              borderRadius: radius,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
