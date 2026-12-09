import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../utils/haptics_helper.dart';
import '../state/home_store.dart';
import 'haven_snackbar_theme.dart';
import 'haven_ui.dart';

/// Device detail sheet: controls depend on the device type.
Future<void> showDeviceSheet(BuildContext context, Device device) {
  return M3EBottomSheet.show<void>(
    context,
    initialValue: M3EBottomSheetValue.expanded,
    builder: (BuildContext context) => _DeviceSheet(device: device),
  );
}

class _DeviceSheet extends StatelessWidget {
  const _DeviceSheet({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme scheme = theme.colorScheme;
    final Device d = device;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              M3EIconButton(
                variant: M3EIconButtonVariant.tonal,
                size: M3EIconButtonSize.md,
                shape: M3EIconButtonShapeVariant.square,
                isSelected: d.on,
                icon: Icon(d.icon),
                onPressed: () {
                  HapticsHelper.medium();
                  store.toggle(d);
                },
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.name(d.name),
                      style: theme.typography.emphasized.headlineSmall.copyWith(color: scheme.onSurface),
                    ),
                    Text(
                      '${context.name(store.rooms.firstWhere((Room r) => r.id == d.roomId).name)} · ${context.bi(d.status)}',
                      style: theme.typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              M3ESwitch(
                value: d.on,
                selectedIcon: const Icon(M3EIcons.check),
                onChanged: (bool v) {
                  HapticsHelper.selection();
                  store.toggle(d, v);
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          ...switch (d.kind) {
            DeviceKind.light => _lightControls(context, store, d),
            DeviceKind.climate => _climateControls(context, store, d),
            DeviceKind.media => _mediaControls(context, store, d),
            DeviceKind.security => _securityControls(context, store, d),
          },
          const SizedBox(height: 24),
          const M3EDivider(),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  context.tr('${d.watts.round()} W 額定功率', 'Rated ${d.watts.round()} W'),
                  style: theme.typeScale.labelLarge.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
              M3EButton.tonal(
                icon: const Icon(M3EIcons.schedule),
                onPressed: () => _schedule(context, d),
                label: Text(context.tr('排程', 'Schedule')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _lightControls(BuildContext context, HomeStore store, Device d) {
    return <Widget>[
      _Label(context.tr('亮度', 'Brightness')),
      M3ESlider(
        value: d.on ? d.level : 0,
        size: M3ESliderSize.l,
        icon: const Icon(M3EIcons.light_mode),
        iconPosition: M3ESliderIconPosition.start,
        onChanged: (double v) => store.setLevel(d, v),
      ),
      const SizedBox(height: 20),
      _Label(context.tr('色溫', 'Color temperature')),
      SizedBox(
        width: double.infinity,
        child: M3EButtonGroup(
          type: M3EButtonGroupType.connected,
          size: M3EButtonSize.md,
          decoration: havenToggleDecoration(M3ETheme.of(context).colorScheme),
          selectionRequired: true,
          selectedIndex: d.colorTemp,
          onSelectedIndexChanged: (int? i) {
            if (i == null) return;
            HapticsHelper.selection();
            store.setColorTemp(d, i);
          },
          actions: <M3EButtonGroupAction>[
            M3EButtonGroupAction(label: Text(context.tr('暖光', 'Warm'))),
            M3EButtonGroupAction(label: Text(context.tr('自然', 'Natural'))),
            M3EButtonGroupAction(label: Text(context.tr('冷光', 'Cool'))),
          ],
        ),
      ),
      const SizedBox(height: 20),
      _Label(context.tr('快速情境', 'Presets')),
      SizedBox(
        width: double.infinity,
        child: M3EButtonGroup(
          type: M3EButtonGroupType.connected,
          style: M3EButtonStyle.tonal,
          size: M3EButtonSize.sm,
          onSelectedIndexChanged: (int? i) {
            if (i == null) return;
            HapticsHelper.selection();
            const List<(double, int)> presets = <(double, int)>[(0.9, 2), (0.45, 0), (1, 1), (0.1, 0)];
            store.setLevel(d, presets[i].$1);
            store.setColorTemp(d, presets[i].$2);
          },
          // Text only: four in a row fill the width without clipping.
          actions: <M3EButtonGroupAction>[
            M3EButtonGroupAction(label: Text(context.tr('閱讀', 'Read'))),
            M3EButtonGroupAction(label: Text(context.tr('放鬆', 'Relax'))),
            M3EButtonGroupAction(label: Text(context.tr('派對', 'Party'))),
            M3EButtonGroupAction(label: Text(context.tr('夜燈', 'Night'))),
          ],
        ),
      ),
    ];
  }

  List<Widget> _climateControls(BuildContext context, HomeStore store, Device d) {
    return <Widget>[
      _Label(context.tr('風速', 'Fan speed')),
      M3ESlider(
        value: d.level,
        divisions: 4,
        size: M3ESliderSize.m,
        icon: const Icon(M3EIcons.air),
        iconPosition: M3ESliderIconPosition.start,
        onChanged: (double v) => store.setLevel(d, v),
      ),
      const SizedBox(height: 16),
      _Label(context.tr('擺風', 'Swing')),
      SizedBox(
        width: double.infinity,
        child: M3EButtonGroup(
          type: M3EButtonGroupType.connected,
          size: M3EButtonSize.sm,
          decoration: havenToggleDecoration(M3ETheme.of(context).colorScheme),
          selectionRequired: true,
          selectedIndex: d.swing,
          onSelectedIndexChanged: (int? i) {
            if (i == null) return;
            HapticsHelper.selection();
            store.setSwing(d, i);
          },
          actions: <M3EButtonGroupAction>[
            for (final String s
                in context.isEn ? <String>['Fixed', 'Up-down', 'Sideways', '3D'] : <String>['固定', '上下', '左右', '3D'])
              M3EButtonGroupAction(label: Text(s)),
          ],
        ),
      ),
    ];
  }

  List<Widget> _mediaControls(BuildContext context, HomeStore store, Device d) {
    final M3EColorScheme scheme = M3ETheme.of(context).colorScheme;
    return <Widget>[
      _Label(context.tr('音量', 'Volume')),
      M3ESlider(
        value: d.level,
        size: M3ESliderSize.m,
        icon: Icon(d.level == 0 ? M3EIcons.volume_off : M3EIcons.volume_up),
        iconPosition: M3ESliderIconPosition.start,
        onChanged: (double v) => store.setLevel(d, v),
      ),
      const SizedBox(height: 20),
      // Transport controls as one M3E standard button group, so pressing a button squishes its
      // neighbours. Play/pause is always a solid primary button (round while paused, squarer
      // while playing), so the paused state stays easy to spot.
      Center(
        child: M3EButtonGroup(
          type: M3EButtonGroupType.standard,
          size: M3EButtonSize.lg,
          // Controlled multi-select: only play/pause (index 1) is ever "selected", which drives its
          // pause icon and squarer shape. Whatever index the tap added or removed is the button pressed.
          multiSelect: true,
          selectedIndices: d.on ? const <int>{1} : const <int>{},
          onSelectedIndicesChanged: (Set<int> next) {
            final Set<int> was = d.on ? const <int>{1} : const <int>{};
            final int? tapped = next.difference(was).followedBy(was.difference(next)).firstOrNull;
            switch (tapped) {
              case 1:
                HapticsHelper.medium();
                store.toggle(d);
              case 0 || 2:
                HapticsHelper.light();
            }
          },
          actions: <M3EButtonGroupAction>[
            M3EButtonGroupAction(
              icon: const Icon(M3EIcons.skip_previous),
              tooltip: context.tr('上一首', 'Previous'),
              decoration: _sideDecoration(scheme),
            ),
            M3EButtonGroupAction(
              icon: const Icon(M3EIcons.play_arrow),
              selectedIcon: const Icon(M3EIcons.pause),
              width: 112,
              tooltip: d.on ? context.tr('暫停', 'Pause') : context.tr('播放', 'Play'),
              decoration: M3EButtonDecoration.styleFrom(
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                selectedBackgroundColor: scheme.primary,
                selectedForegroundColor: scheme.onPrimary,
                selectedRadius: 20,
              ),
            ),
            M3EButtonGroupAction(
              icon: const Icon(M3EIcons.skip_next),
              tooltip: context.tr('下一首', 'Next'),
              decoration: _sideDecoration(scheme),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      // Always laid out, so play/pause never changes the sheet height; paused just fades it.
      AnimatedOpacity(
        opacity: d.on ? 1 : 0.38,
        duration: const Duration(milliseconds: 200),
        // Fixed height: the flat (paused) bar is shorter than the wavy one.
        child: SizedBox(
          height: 16,
          child: Center(child: M3EProgressIndicator.linearWavy(value: 0.38, amplitude: d.on ? null : 0)),
        ),
      ),
    ];
  }

  M3EButtonDecoration _sideDecoration(M3EColorScheme s) =>
      M3EButtonDecoration.styleFrom(backgroundColor: s.surfaceContainerHighest, foregroundColor: s.onSurface);

  List<Widget> _securityControls(BuildContext context, HomeStore store, Device d) {
    return <Widget>[
      SizedBox(
        width: double.infinity,
        child: M3EButton(
          style: M3EButtonStyle.filled,
          size: M3EButtonSize.lg,
          isSelected: d.on,
          icon: const Icon(M3EIcons.lock_open),
          selectedIcon: const Icon(M3EIcons.lock),
          label: Text(context.tr('點擊上鎖', 'Tap to lock')),
          selectedLabel: Text(context.tr('已上鎖 · 點擊解鎖', 'Locked · Tap to unlock')),
          onPressed: () {
            HapticsHelper.medium();
            store.toggle(d);
          },
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: M3EButton.tonal(
          icon: const Icon(M3EIcons.videocam),
          onPressed: () => _liveView(context, d),
          label: Text(context.tr('查看即時畫面', 'View live feed')),
        ),
      ),
    ];
  }

  Future<void> _liveView(BuildContext context, Device d) async {
    final NavigatorState nav = Navigator.of(context, rootNavigator: true);
    bool open = true;
    M3EDialog.show<void>(
      context,
      dialog: M3EDialog(
        icon: const Icon(M3EIcons.videocam),
        title: context.tr('${d.name} · 連線中', '${enName(d.name)} · Connecting'),
        content: const SizedBox(
          height: 120,
          child: Center(child: M3ELoadingIndicator(variant: M3ELoadingIndicatorVariant.contained, size: 72)),
        ),
        actions: <Widget>[M3EButton.text(onPressed: () => nav.pop(), child: Text(context.tr('取消', 'Cancel')))],
      ),
    ).whenComplete(() => open = false);
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    if (!open) return;
    nav.pop();
    if (context.mounted) {
      M3ESnackbar.show(
        context,
        message: context.tr(
          '${d.name}畫面正常，過去 1 小時無異常活動',
          '${enName(d.name)} looks fine, nothing unusual in the last hour',
        ),
      );
    }
  }

  Future<void> _schedule(BuildContext context, Device d) async {
    final M3ETime? t = await M3ETimePicker.show(
      context,
      initialTime: const M3ETime(hour: 22, minute: 30),
      helpText: context.tr(
        '${d.on ? '關閉' : '開啟'}「${d.name}」的時間',
        'When to turn ${enName(d.name)} ${d.on ? 'off' : 'on'}',
      ),
    );
    if (t == null || !context.mounted) return;
    final String hhmm = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    M3ESnackbar.show(
      context,
      message: context.tr(
        '已排程：$hhmm ${d.on ? '關閉' : '開啟'}${d.name}',
        'Scheduled: ${enName(d.name)} ${d.on ? 'off' : 'on'} at $hhmm',
      ),
      actionLabel: context.tr('復原', 'Undo'),
      duration: HavenSnackbarTheme.actionDuration,
      onAction: () {},
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: theme.typeScale.titleSmall.copyWith(color: theme.colorScheme.onSurfaceVariant)),
    );
  }
}
