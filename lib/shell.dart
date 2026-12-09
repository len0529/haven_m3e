import 'dart:math' as math;

import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:material_ui/material_ui.dart';

import 'pages/activity_page.dart';
import 'pages/energy_page.dart';
import 'pages/home_page.dart';
import 'pages/scenes_page.dart';
import 'l10n/tr.dart';
import 'state/app_settings.dart';
import 'state/home_store.dart';
import 'state/tab_reselect.dart';
import 'utils/haptics_helper.dart';
import 'widgets/haven_nav_bar.dart';
import 'widgets/haven_ui.dart';
import 'widgets/scene_editor.dart';
import 'widgets/theme_sheet.dart';

/// App shell: bottom navigation plus each tab's own app bar and FAB.
class HavenShell extends StatefulWidget {
  const HavenShell({super.key});

  @override
  State<HavenShell> createState() => _HavenShellState();
}

class _HavenShellState extends State<HavenShell> {
  int _index = 0;

  /// Hide the nav bar when scrolling down and bring it back when scrolling up (from Tomato), to give long pages more room.
  bool _navVisible = true;

  bool _onScroll(UserScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final bool show = switch (n.direction) {
      ScrollDirection.reverse => false,
      ScrollDirection.forward => true,
      ScrollDirection.idle => _navVisible,
    };
    if (show != _navVisible) setState(() => _navVisible = show);
    return false;
  }

  /// Home's title greets by time of day, which feels more alive than a fixed "Home".
  /// English uses short forms: the wide bold title can't fit "Good afternoon".
  static String _greeting(int hour, {required bool en}) => switch (hour) {
    >= 5 && < 11 => en ? 'Morning' : '早安',
    >= 11 && < 14 => en ? 'Afternoon' : '午安',
    >= 14 && < 18 => en ? 'Afternoon' : '午後好',
    _ => en ? 'Evening' : '晚上好',
  };

  void _go(int i) {
    HapticsHelper.selection();
    if (i == _index) {
      TabReselect.scrollToTopOrFocusSearch(i);
      return;
    }
    setState(() {
      _index = i;
      _navVisible = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final HomeStore store = HomeScope.of(context);
    final List<Widget> actions = shellActions(context);
    final bool en = context.isEn;
    final List<String> titles = en
        ? const <String>['Home', 'Scenes', 'Energy', 'Activity']
        : const <String>['我的家', '場景', '能源', '動態'];

    final Widget body = switch (_index) {
      0 => const HomePage(),
      1 => const ScenesPage(),
      2 => const EnergyPage(),
      _ => ActivityPage(actions: actions),
    };

    // Home's main action is a set of at-home states, opened from a FAB menu.
    final List<M3EFabMenuItem>? homeMenu = _index != 0
        ? null
        : <M3EFabMenuItem>[
            M3EFabMenuItem(
              icon: const Icon(M3EIcons.directions_walk),
              label: context.tr('離家模式', 'Away mode'),
              onPressed: () {
                store.leaveHome();
                HapticsHelper.success();
                M3ESnackbar.show(
                  context,
                  message: context.tr('離家模式：已關閉所有裝置並上鎖', 'Away mode: everything off and locked'),
                );
              },
            ),
            M3EFabMenuItem(
              icon: const Icon(M3EIcons.power_settings_new),
              label: context.tr('全部關閉', 'All off'),
              onPressed: () {
                store.allOff();
                HapticsHelper.medium();
              },
            ),
            M3EFabMenuItem(
              icon: const Icon(M3EIcons.home),
              label: context.tr('我回來了', 'I’m home'),
              onPressed: () {
                store.arriveHome();
                HapticsHelper.success();
              },
            ),
          ];

    // Each tab's hero action lives in the round button to the right of the nav bar.
    final (IconData fabIcon, String fabLabel, VoidCallback fabAction) = switch (_index) {
      0 => (
        store.away ? M3EIcons.directions_walk : M3EIcons.home,
        context.tr('在家狀態', 'Home status'),
        () {
          store.leaveHome();
          HapticsHelper.success();
          M3ESnackbar.show(context, message: context.tr('離家模式：已關閉所有裝置並上鎖', 'Away mode: everything off and locked'));
        },
      ),
      1 => (M3EIcons.add, context.tr('新增場景', 'New scene'), () => showSceneEditor(context)),
      2 => (
        M3EIcons.ios_share,
        context.tr('匯出報表', 'Export report'),
        () async {
          final DateTime now = DateUtils.dateOnly(DateTime.now());
          final M3EDateRange? r = await M3EDatePicker.showRange(
            context,
            initialStartDate: now.subtract(const Duration(days: 6)),
            initialEndDate: now,
            firstDate: DateTime(now.year - 1),
            lastDate: now,
          );
          if (!context.mounted) return;
          if (r case M3EDateRange(start: final DateTime s, end: final DateTime e)) {
            HapticsHelper.success();
            M3ESnackbar.show(
              context,
              message: context.tr(
                '${s.month}/${s.day} – ${e.month}/${e.day} 用電報表已匯出',
                'Energy report for ${s.month}/${s.day} – ${e.month}/${e.day} exported',
              ),
            );
          }
        },
      ),
      _ => (
        M3EIcons.done_all,
        context.tr('全部標為已讀', 'Mark all as read'),
        () {
          store.markRead(store.events);
          HapticsHelper.success();
        },
      ),
    };

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      // Activity uses M3ESelection's own contextual app bar.
      appBar: _index == 3
          ? null
          : M3EAppBar.top(
              // titleText (not a custom title widget): the bar sizes its own text slot correctly,
              // while a wrapped widget got squeezed or scaled below the section headers.
              titleText: _index == 0 ? _greeting(DateTime.now().hour, en: en) : titles[_index],
              actions: <Widget>[
                if (_index == 1)
                  appBarSlot(
                    ShapeIconButton(
                      icon: M3EIcons.auto_awesome,
                      tooltip: context.tr('智慧建議', 'Suggestions'),
                      size: kAppBarShapeSize,
                      color: theme.colorScheme.primaryContainer,
                      iconColor: theme.colorScheme.onPrimaryContainer,
                      onPressed: () => showSuggestions(context),
                    ),
                  ),
                ...actions,
              ],
            ),
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            // Tabs switch instantly, no transition.
            child: NotificationListener<UserScrollNotification>(
              onNotification: _onScroll,
              child: KeyedSubtree(key: ValueKey<int>(_index), child: body),
            ),
          ),
          // Frosted-glass nav (Google Photos style): content scrolls underneath and the blur keeps it readable.
          // Sits above the home indicator (safe area + 4pt); devices without one get at least 16pt.
          Positioned(
            left: 12,
            right: 12,
            bottom: math.max(16, MediaQuery.viewPaddingOf(context).bottom + 4),
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeInOutCubicEmphasized,
              offset: _navVisible ? Offset.zero : const Offset(0, 2),
              child: Center(
                child: HavenNavBar(
                  index: _index,
                  accent: store.away,
                  menuItems: homeMenu,
                  onSelect: _go,
                  actionIcon: fabIcon,
                  actionTooltip: fabLabel,
                  onAction: fabAction,
                  items: <HavenNavItem>[
                    HavenNavItem(icon: M3EIcons.home_outlined, selectedIcon: M3EIcons.home, label: titles[0]),
                    HavenNavItem(
                      icon: M3EIcons.auto_awesome_outlined,
                      selectedIcon: M3EIcons.auto_awesome,
                      label: titles[1],
                    ),
                    HavenNavItem(icon: M3EIcons.bolt_outlined, selectedIcon: M3EIcons.bolt, label: titles[2]),
                    HavenNavItem(
                      icon: M3EIcons.notifications_outlined,
                      selectedIcon: M3EIcons.notifications,
                      label: titles[3],
                      dot: store.unreadCount > 0,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The app bar reserves 48pt of title space per action, so every action must be exactly one
/// 48pt slot: no separate spacer widgets, or the title gets squeezed and truncated.
Widget appBarSlot(Widget child) => SizedBox(
  width: 48,
  child: Align(alignment: Alignment.centerLeft, child: child),
);

/// Cookie buttons in the app bar: 40pt left-aligned in a 48pt slot leaves an 8pt gap after each,
/// which also keeps the last one off the screen edge.
const double kAppBarShapeSize = 40;

/// App bar actions shared by every tab: appearance settings + light/dark toggle.
List<Widget> shellActions(BuildContext context) {
  final M3EThemeData theme = M3ETheme.of(context);
  final AppSettings settings = SettingsScope.of(context);
  final bool dark = theme.brightness == Brightness.dark;
  return <Widget>[
    // BunPod-style top actions: tinted cookie-shaped buttons.
    appBarSlot(
      ShapeIconButton(
        icon: M3EIcons.palette_outlined,
        tooltip: context.tr('外觀與語言', 'Appearance & language'),
        size: kAppBarShapeSize,
        onPressed: () {
          // Close the keyboard first, or it reopens when the sheet closes.
          FocusManager.instance.primaryFocus?.unfocus();
          showThemeSheet(context);
        },
      ),
    ),
    appBarSlot(
      ShapeIconButton(
        icon: dark ? M3EIcons.light_mode : M3EIcons.dark_mode,
        kind: M3EShapeKind.cookie4Sided,
        size: kAppBarShapeSize,
        tooltip: dark ? context.tr('切換為淺色', 'Switch to light') : context.tr('切換為深色', 'Switch to dark'),
        onPressed: () => settings.toggle(theme.brightness),
      ),
    ),
  ];
}
