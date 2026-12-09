import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../state/home_store.dart';
import '../state/tab_reselect.dart';
import '../utils/haptics_helper.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/haven_ui.dart';
import '../widgets/scene_editor.dart';
import '../widgets/haven_snackbar_theme.dart';

/// Scenes: quick run (split button), filter, and per-scene time / weekdays / enable / delete.
class ScenesPage extends StatefulWidget {
  const ScenesPage({super.key});

  @override
  State<ScenesPage> createState() => _ScenesPageState();
}

class _ScenesPageState extends State<ScenesPage> {
  bool _onlyEnabled = false;
  String _quick = '回家';

  Future<void> _run(Scene scene) async {
    final HomeStore store = HomeScope.of(context);
    final NavigatorState nav = Navigator.of(context, rootNavigator: true);
    M3EDialog.show<void>(
      context,
      barrierDismissible: false,
      dialog: M3EDialog(
        icon: Icon(scene.icon),
        title: context.tr('正在執行「${scene.name}」', 'Running “${enName(scene.name)}”'),
        content: const SizedBox(height: 96, child: Center(child: M3ELoadingIndicator(size: 64))),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    nav.pop();
    store.runScene(scene);
    HapticsHelper.success();
    if (mounted) {
      final int n = scene.deviceIds.length;
      M3ESnackbar.show(
        context,
        message: context.tr('「${scene.name}」完成，$n 台裝置已更新', '“${enName(scene.name)}” done, $n devices updated'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final List<Scene> scenes = store.scenes.where((Scene s) => !_onlyEnabled || s.enabled).toList();
    final int enabled = store.scenes.where((Scene s) => s.enabled).length;

    return ListView(
      controller: TabReselect.scenesScrollController,
      padding: EdgeInsets.fromLTRB(16, 8, 16, BottomPadding.of(context) + BottomPadding.floatingToolbar),
      children: <Widget>[
        _NextSceneHero(
          next: _nextScene(store.scenes, DateTime.now()),
          action: M3ESplitButton<String>(
            label: context.tr('執行「$_quick」', 'Run “${enName(_quick)}”'),
            leadingIcon: M3EIcons.play_arrow,
            size: M3EButtonSize.md,
            selectedValue: _quick,
            onPressed: () =>
                _run(store.scenes.firstWhere((Scene s) => s.name == _quick, orElse: () => store.scenes.first)),
            onSelected: (String v) => setState(() => _quick = v),
            items: <M3ESplitButtonItem<String>>[
              for (final Scene s in store.scenes)
                M3ESplitButtonItem<String>(value: s.name, child: Text(context.name(s.name))),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: M3EButtonGroup(
            type: M3EButtonGroupType.connected,
            size: M3EButtonSize.sm,
            decoration: havenToggleDecoration(M3ETheme.of(context).colorScheme),
            selectionRequired: true,
            selectedIndex: _onlyEnabled ? 1 : 0,
            onSelectedIndexChanged: (int? i) {
              if (i == null) return;
              HapticsHelper.selection();
              setState(() => _onlyEnabled = i == 1);
            },
            actions: <M3EButtonGroupAction>[
              M3EButtonGroupAction(label: Text(context.tr('全部 ${store.scenes.length}', 'All ${store.scenes.length}'))),
              M3EButtonGroupAction(label: Text(context.tr('啟用中 $enabled', 'On $enabled'))),
            ],
          ),
        ),
        SectionHeader(
          title: _onlyEnabled ? context.tr('啟用中', 'Enabled') : context.tr('所有場景', 'All scenes'),
          count: scenes.length,
        ),
        // Scene cards form one segmented group.
        for (int i = 0; i < scenes.length; i++) ...<Widget>[
          _SceneCard(scene: scenes[i], index: i, count: scenes.length, onRun: () => _run(scenes[i])),
          if (i < scenes.length - 1) const SizedBox(height: kSegmentGap),
        ],
      ],
    );
  }
}

class _SceneCard extends StatelessWidget {
  const _SceneCard({required this.scene, required this.index, required this.count, required this.onRun});

  final Scene scene;
  final int index;
  final int count;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme scheme = theme.colorScheme;
    final Scene s = scene;

    return SegmentedCard(
      index: index,
      count: count,
      builder: (BorderRadius radius, ValueChanged<M3EInteractionState> onState) => M3ECard(
        variant: M3ECardVariant.filled,
        borderRadius: radius,
        onStateChanged: onState,
        color: s.enabled ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
        // Swipe right to reveal Run, swipe left to reveal Delete.
        swipeMode: M3ECardSwipeMode.reveal,
        leadingSwipeAction: M3EIconButton(
          icon: const Icon(M3EIcons.play_arrow),
          tooltip: context.tr('執行', 'Run'),
          onPressed: onRun,
        ),
        trailingSwipeAction: M3EIconButton(
          icon: const Icon(M3EIcons.delete),
          tooltip: context.tr('刪除', 'Delete'),
          onPressed: () => _confirmDelete(context, store, s),
        ),
        leadingSwipeColor: scheme.primaryContainer,
        trailingSwipeColor: scheme.errorContainer,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Pixel-clock style: the time is the hero, name and details drop to the second line.
                Expanded(
                  child: Opacity(
                    opacity: s.enabled ? 1 : 0.38,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          formatTime(s.time),
                          style: havenDisplay(theme.typeScale.displaySmall)
                              .copyWith(color: s.enabled ? scheme.onSurface : scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: <Widget>[
                            ShapeIcon(
                              icon: s.icon,
                              size: 28,
                              kind: M3EShapeKind.cookie4Sided,
                              color: s.enabled ? scheme.primaryContainer : scheme.surfaceContainerHighest,
                              iconColor: s.enabled ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                context.tr(
                                  '${s.name} · ${s.deviceIds.length} 台${s.turnOn ? '開啟' : '關閉'}',
                                  '${enName(s.name)} · ${s.deviceIds.length} ${s.turnOn ? 'on' : 'off'}',
                                ),
                                overflow: TextOverflow.ellipsis,
                                style: theme.typeScale.titleSmall.copyWith(
                                  color: scheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: kHavenTabular,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                M3EMenu(
                  anchorBuilder: (BuildContext context, VoidCallback open) => M3EIconButton(
                    variant: M3EIconButtonVariant.standard,
                    icon: const Icon(M3EIcons.more_vert),
                    tooltip: context.tr('更多', 'More'),
                    onPressed: open,
                  ),
                  children: <M3EMenuNode>[
                    M3EMenuGroup.entries(
                      entries: <M3EMenuEntry>[
                        M3EMenuEntry(
                          label: context.tr('立即執行', 'Run now'),
                          leading: const Icon(M3EIcons.play_arrow),
                          onPressed: onRun,
                        ),
                        M3EMenuEntry(
                          label: context.tr('更改時間', 'Change time'),
                          leading: const Icon(M3EIcons.schedule),
                          onPressed: () async {
                            final M3ETime? t = await M3ETimePicker.show(context, initialTime: s.time);
                            if (t != null) {
                              s.time = t;
                              store.touch();
                            }
                          },
                        ),
                        M3EMenuEntry(
                          label: context.tr('複製', 'Duplicate'),
                          leading: const Icon(M3EIcons.content_copy),
                          onPressed: () => store.addScene(
                            Scene(
                              name: context.tr('${s.name} 副本', '${enName(s.name)} copy'),
                              icon: s.icon,
                              time: s.time,
                              days: <int>{...s.days},
                              deviceIds: <String>{...s.deviceIds},
                              turnOn: s.turnOn,
                            ),
                          ),
                        ),
                        M3EMenuEntry(
                          label: context.tr('刪除', 'Delete'),
                          isDestructive: true,
                          leading: const Icon(M3EIcons.delete),
                          onPressed: () => _confirmDelete(context, store, s),
                        ),
                      ],
                    ),
                  ],
                ),
                M3ESwitch(
                  value: s.enabled,
                  selectedIcon: const Icon(M3EIcons.check),
                  onChanged: (bool v) {
                    HapticsHelper.selection();
                    s.enabled = v;
                    store.touch();
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Weekdays: one row of connected toggle buttons (multi-select), never wraps.
            Opacity(
              opacity: s.enabled ? 1 : 0.38,
              child: IgnorePointer(
                ignoring: !s.enabled,
                child: SizedBox(
                  width: double.infinity,
                  child: M3EButtonGroup(
                    type: M3EButtonGroupType.connected,
                    size: M3EButtonSize.xs,
                    decoration: havenToggleDecoration(scheme, background: scheme.surfaceContainerHighest),
                    multiSelect: true,
                    selectedIndices: <int>{...s.days},
                    onSelectedIndicesChanged: (Set<int> v) {
                      s.days
                        ..clear()
                        ..addAll(v);
                      store.touch();
                    },
                    actions: <M3EButtonGroupAction>[
                      for (int i = 0; i < 7; i++)
                        M3EButtonGroupAction(
                          label: Text(
                            (context.isEn ? kWeekdaysEn : kWeekdaysZh)[i].substring(0, context.isEn ? 1 : null),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _confirmDelete(BuildContext context, HomeStore store, Scene s) async {
    final bool? ok = await M3EDialog.show<bool>(
      context,
      dialog: Builder(
        builder: (BuildContext dialogContext) => M3EDialog(
          icon: const Icon(M3EIcons.delete),
          title: context.tr('刪除「${s.name}」？', 'Delete “${enName(s.name)}”?'),
          content: Text(context.tr('排程與裝置設定會一併移除。', 'Its schedule and device settings go with it.')),
          actions: <Widget>[
            M3EButton.text(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.tr('取消', 'Cancel')),
            ),
            M3EButton.text(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(context.tr('刪除', 'Delete')),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final int index = store.scenes.indexOf(s);
    store.removeScene(s);
    HapticsHelper.heavy();
    M3ESnackbar.show(
      context,
      message: context.tr('已刪除「${s.name}」', 'Deleted “${enName(s.name)}”'),
      actionLabel: context.tr('復原', 'Undo'),
      duration: HavenSnackbarTheme.actionDuration,
      onAction: () {
        store.scenes.insert(index.clamp(0, store.scenes.length), s);
        store.touch();
      },
    );
  }
}

/// The next scene that will run automatically, and how many minutes away it is. Null when none is enabled.
(Scene, int)? _nextScene(List<Scene> scenes, DateTime now) {
  (Scene, int)? best;
  final int nowMin = now.hour * 60 + now.minute;
  for (final Scene s in scenes.where((Scene s) => s.enabled && s.days.isNotEmpty)) {
    final int at = s.time.hour * 60 + s.time.minute;
    for (int d = 0; d <= 7; d++) {
      final int day = (now.weekday - 1 + d) % 7;
      final int wait = d * 1440 + at - nowMin;
      if (!s.days.contains(day) || wait <= 0) continue;
      if (best == null || wait < best.$2) best = (s, wait);
      break;
    }
  }
  return best;
}

/// Scenes hero card: big Pixel-clock time plus countdown, with one-tap run below.
class _NextSceneHero extends StatelessWidget {
  const _NextSceneHero({required this.next, required this.action});

  final (Scene, int)? next;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme s = theme.colorScheme;
    final Color bg = s.primaryContainer;
    final Color fg = s.onPrimaryContainer;
    final (Scene, int)? n = next;
    final String countdown = switch (n?.$2) {
      null => context.tr('目前沒有排程', 'Nothing scheduled'),
      final int m when m < 60 => context.tr('$m 分鐘後', 'in $m min'),
      final int m => context.tr('${m ~/ 60} 小時 ${m % 60} 分後', 'in ${m ~/ 60} h ${m % 60} min'),
    };

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: bg,
      padding: EdgeInsets.zero,
      child: Stack(
        children: <Widget>[
          // The next scene's icon sits top-right in a static sunny shape: a light touch.
          if (n != null)
            Positioned(
              right: 20,
              top: 20,
              child: ShapeIcon(
                icon: n.$1.icon,
                kind: M3EShapeKind.sunny,
                size: 52,
                color: fg.withValues(alpha: 0.08),
                iconColor: fg,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  n == null
                      ? context.tr('下一個場景', 'Next scene')
                      : context.tr('下一個 · ${n.$1.name}', 'Next · ${enName(n.$1.name)}'),
                  style: theme.typeScale.labelLarge.copyWith(color: fg.withValues(alpha: 0.7)),
                ),
                const SizedBox(height: 4),
                Text(
                  n == null ? '--:--' : formatTime(n.$1.time),
                  style: havenDisplay(theme.typeScale.displayLarge).copyWith(color: fg),
                ),
                Text(
                  countdown,
                  style: theme.typeScale.titleMedium.copyWith(
                    color: fg.withValues(alpha: 0.7),
                    fontFeatures: kHavenTabular,
                  ),
                ),
                const SizedBox(height: 16),
                action,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
