import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../state/home_store.dart';
import '../state/tab_reselect.dart';
import '../utils/haptics_helper.dart';
import '../widgets/ai_suggestion_card.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/device_sheet.dart';
import '../widgets/edgy.dart';
import '../widgets/haven_ui.dart';

/// Home: room picker → category filter → thermostat → device cards. Pull to sync sensors.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _room = 0;
  DeviceKind? _filter;

  /// One key per filter button, used to scroll the selected one to the centre.
  final Map<DeviceKind?, GlobalKey> _filterKeys = <DeviceKind?, GlobalKey>{
    for (final DeviceKind? k in <DeviceKind?>[null, ...DeviceKind.values]) k: GlobalKey(),
  };

  void _selectFilter(DeviceKind? k) {
    HapticsHelper.selection();
    setState(() => _filter = k);
    // Wait for the button to finish resizing before centring, or the position is off.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? c = _filterKeys[k]?.currentContext;
      if (c == null || !c.mounted) return;
      Scrollable.ensureVisible(
        c,
        alignment: 0.5,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOutCubicEmphasized,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme scheme = theme.colorScheme;
    final Room room = store.rooms[_room];
    final List<Device> devices = store
        .devicesIn(room.id)
        .where((Device d) => _filter == null || d.kind == _filter)
        .toList();
    final bool hasClimate = store.devicesIn(room.id).any((Device d) => d.kind == DeviceKind.climate);

    return M3ERefreshIndicator(
      onRefresh: () {
        HapticsHelper.medium();
        return store.refresh();
      },
      child: CustomScrollView(
        controller: TabReselect.homeScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          // Room picker: button group; the selected one morphs wider and shows the room name.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: M3EButtonGroup(
                type: M3EButtonGroupType.standard,
                size: M3EButtonSize.md,
                decoration: havenToggleDecoration(scheme),
                selectionRequired: true,
                selectedIndex: _room,
                onSelectedIndexChanged: (int? i) {
                  if (i == null) return;
                  HapticsHelper.selection();
                  setState(() => _room = i);
                },
                actions: <M3EButtonGroupAction>[
                  for (final Room r in store.rooms)
                    M3EButtonGroupAction(
                      icon: Icon(r.icon),
                      selectedLabel: Text(context.name(r.name)),
                      tooltip: context.name(r.name),
                      semanticLabel: context.name(r.name),
                    ),
                ],
              ),
            ),
          ),
          // Bento: the tall card on the left is the current room; the two small ones are indoor temperature and whole-home power.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                height: 232,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      flex: 11,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        child: _RoomCard(key: ValueKey<String>(room.id), room: room),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      flex: 9,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Expanded(child: _IndoorTile()),
                          SizedBox(height: 12),
                          Expanded(child: _HomePowerTile()),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Contextual AI suggestion; takes no space when there's nothing worth suggesting.
          const SliverToBoxAdapter(child: AiSuggestionCard()),
          // Category filter: M3E toggle buttons; the selected one fills and turns into a rounded square, then scrolls to the centre.
          SliverToBoxAdapter(
            child: Edgy(
              axis: Axis.horizontal,
              fadeStart: false,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: <Widget>[
                    for (final DeviceKind? k in <DeviceKind?>[null, ...DeviceKind.values]) ...<Widget>[
                      if (k != null) const SizedBox(width: 8),
                      _FilterToggle(
                        key: _filterKeys[k],
                        icon: k?.icon,
                        label: k == null ? context.tr('全部', 'All') : context.tr(k.label, k.labelEn),
                        selected: _filter == k,
                        onPressed: () => _selectFilter(k == _filter ? null : k),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (hasClimate && (_filter == null || _filter == DeviceKind.climate))
            const SliverToBoxAdapter(
              child: Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 0), child: _ThermostatCard()),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SectionHeader(title: context.tr('裝置', 'Devices'), count: devices.length),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, BottomPadding.of(context) + BottomPadding.floatingToolbar),
            sliver: devices.isEmpty
                ? SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        context.tr(
                          '${room.name}沒有${_filter?.label ?? ''}裝置',
                          'No ${_filter?.labelEn.toLowerCase() ?? ''} devices in ${enName(room.name).toLowerCase()}',
                        ),
                        textAlign: TextAlign.center,
                        style: theme.typeScale.bodyLarge.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  )
                : SliverGrid(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: 156,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (BuildContext context, int i) => _DeviceTile(device: devices[i]),
                      childCount: devices.length,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// One toggle button in the filter row (M3E toggle button).
class _FilterToggle extends StatelessWidget {
  const _FilterToggle({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final IconData? icon;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return M3EButton(
      style: M3EButtonStyle.tonal,
      size: M3EButtonSize.sm,
      isSelected: selected,
      decoration: havenToggleDecoration(M3ETheme.of(context).colorScheme),
      icon: icon == null ? null : Icon(icon),
      label: Text(label),
      semanticLabel: label,
      onPressed: onPressed,
    );
  }
}

/// Bento tall card: the current room. Pastel background, the room's own M3E shape behind its icon,
/// and the room's power use plus a whole-room switch at the bottom.
class _RoomCard extends StatelessWidget {
  const _RoomCard({super.key, required this.room});

  final Room room;

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme s = theme.colorScheme;
    final Color bg = s.primaryContainer;
    final Color fg = s.onPrimaryContainer;
    final List<Device> all = store.devicesIn(room.id);
    final int on = all.where((Device d) => d.on && d.kind != DeviceKind.security).length;
    final int switchable = all.where((Device d) => d.kind != DeviceKind.security).length;
    final double watts = all
        .where((Device d) => d.on)
        .fold(0, (double t, Device d) => t + d.watts * (0.4 + d.level * 0.6));
    final bool anyOn = on > 0;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: bg,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ShapeIcon(icon: room.icon, kind: room.badge, size: 44, color: fg.withValues(alpha: 0.08), iconColor: fg),
          const SizedBox(height: 14),
          Text(context.name(room.name), style: havenDisplay(theme.typeScale.headlineSmall).copyWith(color: fg)),
          const SizedBox(height: 2),
          Text(
            context.tr('$on / $switchable 開啟', '$on of $switchable on'),
            style: theme.typeScale.bodyMedium.copyWith(color: fg.withValues(alpha: 0.7), fontFeatures: kHavenTabular),
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Text.rich(
                    TextSpan(
                      children: <InlineSpan>[
                        TextSpan(text: '${watts.round()}', style: havenDisplay(theme.typeScale.displaySmall)),
                        TextSpan(
                          text: ' W',
                          style: theme.typeScale.titleSmall.copyWith(color: fg.withValues(alpha: 0.7)),
                        ),
                      ],
                    ),
                    style: TextStyle(color: fg),
                  ),
                ),
              ),
              ShapeIconButton(
                icon: M3EIcons.power_settings_new,
                tooltip: anyOn ? context.tr('整間關閉', 'Turn room off') : context.tr('整間開啟', 'Turn room on'),
                size: 48,
                color: anyOn ? s.primary : fg.withValues(alpha: 0.08),
                iconColor: anyOn ? s.onPrimary : fg,
                onPressed: () {
                  HapticsHelper.medium();
                  store.setRoom(room.id, !anyOn);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shared layout of the small bento tiles: label on top, big number in the middle, caption below.
class _BentoTile extends StatelessWidget {
  const _BentoTile({
    required this.color,
    required this.foreground,
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.caption,
  });

  final Color color;
  final Color foreground;
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final Color muted = foreground.withValues(alpha: 0.65);
    return M3ECard(
      variant: M3ECardVariant.filled,
      color: color,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 16, color: muted),
              const SizedBox(width: 6),
              Text(label, style: theme.typeScale.labelLarge.copyWith(color: muted)),
            ],
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(text: value, style: havenDisplay(theme.typeScale.headlineMedium)),
                  TextSpan(
                    text: unit,
                    style: theme.typeScale.titleSmall.copyWith(color: muted),
                  ),
                ],
              ),
              style: TextStyle(color: foreground),
            ),
          ),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typeScale.bodySmall.copyWith(color: muted, fontFeatures: kHavenTabular),
          ),
        ],
      ),
    );
  }
}

/// Indoor temperature (mid sage).
class _IndoorTile extends StatelessWidget {
  const _IndoorTile();

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final M3EColorScheme s = M3ETheme.of(context).colorScheme;
    return _BentoTile(
      color: s.secondary,
      foreground: s.onSecondary,
      icon: M3EIcons.thermostat,
      label: context.tr('室內', 'Indoor'),
      value: store.indoorTemp.toStringAsFixed(1),
      unit: '°C',
      caption: context.tr(
        '目標 ${store.targetTemp.toStringAsFixed(1)}° · ${store.climateMode.label}',
        'Target ${store.targetTemp.toStringAsFixed(1)}° · ${store.climateMode.labelEn}',
      ),
    );
  }
}

/// Whole-home live power (inverted charcoal, the only dark block on Home).
class _HomePowerTile extends StatelessWidget {
  const _HomePowerTile();

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final M3EColorScheme s = M3ETheme.of(context).colorScheme;
    return _BentoTile(
      color: s.inverseSurface,
      foreground: s.onInverseSurface,
      icon: M3EIcons.bolt,
      label: context.tr('全屋', 'Whole home'),
      value: '${store.liveWatts.round()}',
      unit: ' W',
      caption: context.tr('${store.activeCount} 台運作中', '${store.activeCount} running'),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme scheme = theme.colorScheme;
    final bool on = device.on;
    final (Color catBg, Color catFg) = device.kind.colors(scheme);
    final Color fg = on ? scheme.onPrimaryContainer : scheme.onSurface;
    // Devices with a level (brightness / fan speed / volume) fill up from the bottom in a deeper tone
    // when on, so you can see how high they're set; locks have no level, so the whole card takes the on colour.
    final bool hasLevel = device.kind != DeviceKind.security;
    final double fill = on ? (hasLevel ? device.level.clamp(0.08, 1.0) : 0) : 0;

    return M3ECard(
      // On/off is shown with the container colour, not by switching the card variant.
      variant: M3ECardVariant.filled,
      color: on ? scheme.primaryContainer : scheme.surfaceContainerHigh,
      padding: EdgeInsets.zero,
      haptic: M3EHapticFeedback.light,
      semanticLabel: '${context.name(device.name)}, ${context.bi(device.status)}',
      onPressed: () => showDeviceSheet(context, device),
      onLongPress: () {
        HapticsHelper.medium();
        store.toggle(device);
      },
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                widthFactor: 1,
                heightFactor: fill,
                child: ColoredBox(color: Color.lerp(scheme.primaryContainer, scheme.secondary, 0.6)!),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: _tileContent(context, theme, scheme, store, on, catBg, catFg, fg),
          ),
        ],
      ),
    );
  }

  Widget _tileContent(
    BuildContext context,
    M3EThemeData theme,
    M3EColorScheme scheme,
    HomeStore store,
    bool on,
    Color catBg,
    Color catFg,
    Color fg,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            // On: cookie shape + primary; off: circle + category colour. The shape itself is the state.
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (Widget c, Animation<double> a) => ScaleTransition(scale: a, child: c),
              child: ShapeIcon(
                key: ValueKey<bool>(on),
                icon: device.icon,
                size: 44,
                kind: on ? M3EShapeKind.cookie9Sided : M3EShapeKind.circle,
                color: on ? scheme.primary : catBg,
                iconColor: on ? scheme.onPrimary : catFg,
              ),
            ),
            const Spacer(),
            M3ESwitch(
              value: on,
              selectedIcon: const Icon(M3EIcons.check),
              onChanged: (bool v) {
                HapticsHelper.selection();
                store.toggle(device, v);
              },
            ),
          ],
        ),
        const Spacer(),
        Text(
          context.name(device.name),
          style: theme.typeScale.titleMedium.copyWith(color: fg, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 2),
        Text(context.bi(device.status), style: theme.typeScale.bodySmall.copyWith(color: fg.withValues(alpha: 0.75))),
      ],
    );
  }
}

/// Thermostat: a wavy ring shows the target temperature, ± buttons adjust it, a button group picks the mode.
class _ThermostatCard extends StatelessWidget {
  const _ThermostatCard();

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme scheme = theme.colorScheme;
    final double progress = (store.targetTemp - 16) / 14;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.surfaceContainerHigh,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              M3EIconButton(
                variant: M3EIconButtonVariant.tonal,
                size: M3EIconButtonSize.md,
                icon: const Icon(M3EIcons.remove),
                tooltip: context.tr('降低 0.5°C', 'Down 0.5°C'),
                onPressed: () {
                  HapticsHelper.selection();
                  store.setTarget(store.targetTemp - 0.5);
                },
              ),
              Expanded(
                child: SizedBox(
                  height: 164,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      M3EProgressIndicator.circularWavy(
                        value: progress,
                        size: 160,
                        strokeWidth: 6,
                        color: scheme.primary,
                        trackColor: scheme.surfaceContainerHighest,
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            '${store.targetTemp.toStringAsFixed(1)}°',
                            style: havenDisplay(theme.typeScale.displayMedium).copyWith(color: scheme.onSurface),
                          ),
                          Text(
                            context.tr('室內 ${store.indoorTemp}°C', 'Indoor ${store.indoorTemp}°C'),
                            style: theme.typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              M3EIconButton(
                variant: M3EIconButtonVariant.tonal,
                size: M3EIconButtonSize.md,
                icon: const Icon(M3EIcons.add),
                tooltip: context.tr('提高 0.5°C', 'Up 0.5°C'),
                onPressed: () {
                  HapticsHelper.selection();
                  store.setTarget(store.targetTemp + 0.5);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          M3EButtonGroup(
            type: M3EButtonGroupType.connected,
            decoration: havenToggleDecoration(scheme, background: scheme.surfaceContainerHighest),
            selectionRequired: true,
            selectedIndex: ClimateMode.values.indexOf(store.climateMode),
            onSelectedIndexChanged: (int? i) {
              if (i == null) return;
              HapticsHelper.selection();
              store.setClimateMode(ClimateMode.values[i]);
            },
            actions: <M3EButtonGroupAction>[
              for (final ClimateMode m in ClimateMode.values)
                // English labels are wider than Chinese; four in a row leave no room for icons, so text only.
                M3EButtonGroupAction(
                  icon: context.isEn ? null : Icon(m.icon),
                  label: Text(context.tr(m.label, m.labelEn)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
