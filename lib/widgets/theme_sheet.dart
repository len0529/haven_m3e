import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../utils/haptics_helper.dart';
import '../state/app_settings.dart';
import 'haven_ui.dart';

/// Appearance bottom sheet: language, seed colour, light/dark and dynamic colour, all applied live.
Future<void> showThemeSheet(BuildContext context) {
  return M3EBottomSheet.show<void>(
    context,
    initialValue: M3EBottomSheetValue.expanded,
    builder: (BuildContext context) => const _ThemeSheet(),
  );
}

class _ThemeSheet extends StatelessWidget {
  const _ThemeSheet();

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme scheme = theme.colorScheme;
    final AppSettings settings = SettingsScope.of(context);

    // Section titles only: the options speak for themselves, and a caption that changes
    // with the dynamic-color switch used to make the sheet jump in height.
    Widget section(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 12),
      child: Text(title, style: havenDisplay(theme.typeScale.titleMedium).copyWith(color: scheme.primary)),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            context.tr('外觀', 'Appearance'),
            style: havenBrand(theme.typeScale.headlineMedium).copyWith(color: scheme.onSurface),
          ),
          section(context.tr('語言', 'Language')),
          // M3E connected button group: the selected button fills and tightens into a rounded square,
          // replacing the old outlined segmented button.
          SizedBox(
            width: double.infinity,
            child: M3EButtonGroup(
              type: M3EButtonGroupType.connected,
              size: M3EButtonSize.md,
              decoration: havenToggleDecoration(scheme),
              selectionRequired: true,
              selectedIndex: AppLanguage.values.indexOf(settings.language),
              onSelectedIndexChanged: (int? i) {
                if (i == null) return;
                HapticsHelper.selection();
                settings.language = AppLanguage.values[i];
              },
              // Each language is labelled in itself, so you can always find your way back.
              actions: const <M3EButtonGroupAction>[
                M3EButtonGroupAction(label: Text('中文')),
                M3EButtonGroupAction(label: Text('English')),
              ],
            ),
          ),
          section(context.tr('主題色', 'Color')),
          // A plain settings row, not a "main switch": it only governs the swatches below,
          // not the whole sheet (language and light/dark don't depend on it).
          M3EList(
            outerRadius: 28,
            innerRadius: 8,
            itemCount: 1,
            itemBuilder: (BuildContext context, int _) => M3EListItem(
              headline: context.tr('動態取色', 'Dynamic color'),
              onTap: () {
                HapticsHelper.selection();
                settings.dynamicColoring = !settings.dynamicColoring;
              },
              trailing: M3ESwitch(
                value: settings.dynamicColoring,
                selectedIcon: const Icon(M3EIcons.check),
                onChanged: (bool v) {
                  HapticsHelper.selection();
                  settings.dynamicColoring = v;
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Six swatches in one row, no orphans.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              for (final SeedOption seed in AppSettings.seeds)
                M3ETooltip(
                  message: context.tr(seed.label, seed.labelEn),
                  child: M3EIconButton(
                    variant: M3EIconButtonVariant.tonal,
                    size: M3EIconButtonSize.sm,
                    shape: M3EIconButtonShapeVariant.square,
                    isSelected: !settings.dynamicColoring && settings.seed == seed.color,
                    icon: Icon(M3EIcons.circle, color: seed.color),
                    selectedIcon: Icon(M3EIcons.check_circle, color: seed.color),
                    onPressed: settings.dynamicColoring ? null : () => settings.seed = seed.color,
                  ),
                ),
            ],
          ),
          section(context.tr('明暗模式', 'Light & dark')),
          SizedBox(
            width: double.infinity,
            child: M3EButtonGroup(
              type: M3EButtonGroupType.connected,
              size: M3EButtonSize.md,
              decoration: havenToggleDecoration(scheme),
              selectionRequired: true,
              selectedIndex: AppearanceMode.values.indexOf(settings.mode),
              onSelectedIndexChanged: (int? i) {
                if (i == null) return;
                HapticsHelper.selection();
                settings.mode = AppearanceMode.values[i];
              },
              // Text only, like the language group: with icons the selected button's extra
              // padding clipped "System".
              actions: <M3EButtonGroupAction>[
                M3EButtonGroupAction(label: Text(context.tr('系統', 'System'))),
                M3EButtonGroupAction(label: Text(context.tr('淺色', 'Light'))),
                M3EButtonGroupAction(label: Text(context.tr('深色', 'Dark'))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
