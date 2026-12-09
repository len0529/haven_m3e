import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../state/home_store.dart';
import '../utils/haptics_helper.dart';
import 'bottom_padding.dart';
import 'haven_ui.dart';

String formatTime(M3ETime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Full-screen dialog: name the scene, pick devices and a time.
Future<void> showSceneEditor(BuildContext context) {
  final HomeStore store = HomeScope.of(context);
  final _SceneDraft draft = _SceneDraft();
  return M3EDialog.showFullScreen<void>(
    context,
    title: context.tr('新增場景', 'New scene'),
    confirmLabel: context.tr('儲存', 'Save'),
    onConfirm: () {
      final String name = draft.name.text.trim();
      if (name.isEmpty || draft.devices.isEmpty) {
        HapticsHelper.warning();
        M3ESnackbar.show(context, message: context.tr('請輸入名稱並至少選擇一台裝置', 'Add a name and pick at least one device'));
        return;
      }
      store.addScene(
        Scene(
          name: name,
          icon: draft.turnOn ? M3EIcons.auto_awesome : M3EIcons.bedtime,
          time: draft.time,
          days: <int>{0, 1, 2, 3, 4, 5, 6},
          deviceIds: draft.devices,
          turnOn: draft.turnOn,
        ),
      );
      HapticsHelper.success();
      Navigator.of(context, rootNavigator: true).pop();
      M3ESnackbar.show(context, message: context.tr('已建立「$name」場景', 'Created “$name”'));
    },
    body: _SceneEditorBody(draft: draft, store: store),
  );
}

class _SceneDraft {
  final TextEditingController name = TextEditingController();
  final Set<String> devices = <String>{};
  M3ETime time = const M3ETime(hour: 20, minute: 0);
  bool turnOn = true;
}

class _SceneEditorBody extends StatefulWidget {
  const _SceneEditorBody({required this.draft, required this.store});

  final _SceneDraft draft;
  final HomeStore store;

  @override
  State<_SceneEditorBody> createState() => _SceneEditorBodyState();
}

class _SceneEditorBodyState extends State<_SceneEditorBody> {
  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final _SceneDraft draft = widget.draft;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0).copyWith(bottom: BottomPadding.of(context, minimum: 16)),
      children: <Widget>[
        M3ETextField(
          controller: draft.name,
          label: context.tr('場景名稱', 'Scene name'),
          supportingText: context.tr('例如：讀書時間、早晨咖啡', 'e.g. Reading time, Morning coffee'),
          leading: const Icon(M3EIcons.edit),
          showClearButton: true,
        ),
        const SizedBox(height: 20),
        Text(
          context.tr('動作', 'Action'),
          style: havenDisplay(theme.typeScale.titleMedium).copyWith(color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: M3EButtonGroup(
            type: M3EButtonGroupType.connected,
            size: M3EButtonSize.md,
            decoration: havenToggleDecoration(theme.colorScheme),
            selectionRequired: true,
            selectedIndex: draft.turnOn ? 0 : 1,
            onSelectedIndexChanged: (int? i) {
              if (i == null) return;
              HapticsHelper.selection();
              setState(() => draft.turnOn = i == 0);
            },
            actions: <M3EButtonGroupAction>[
              M3EButtonGroupAction(icon: const Icon(M3EIcons.power), label: Text(context.tr('開啟裝置', 'Turn on'))),
              M3EButtonGroupAction(icon: const Icon(M3EIcons.power_off), label: Text(context.tr('關閉裝置', 'Turn off'))),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                context.tr('觸發時間', 'Start time'),
                style: havenDisplay(theme.typeScale.titleMedium).copyWith(color: theme.colorScheme.primary),
              ),
            ),
            M3EButton.tonal(
              icon: const Icon(M3EIcons.schedule),
              onPressed: () async {
                // Close the keyboard first, or it reopens when the picker closes.
                FocusManager.instance.primaryFocus?.unfocus();
                final M3ETime? t = await M3ETimePicker.show(context, initialTime: draft.time);
                if (t != null) setState(() => draft.time = t);
              },
              label: Text(formatTime(draft.time)),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          context.tr('裝置（已選 ${draft.devices.length}）', 'Devices (${draft.devices.length} selected)'),
          style: havenDisplay(theme.typeScale.titleMedium).copyWith(color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 8),
        M3EList(
          outerRadius: 24,
          innerRadius: 8,
          itemCount: widget.store.devices.length,
          itemBuilder: (BuildContext context, int i) {
            final Device d = widget.store.devices[i];
            final bool checked = draft.devices.contains(d.id);
            return M3EListItem(
              headline: context.name(d.name),
              supportingText: context.name(widget.store.rooms.firstWhere((Room r) => r.id == d.roomId).name),
              leading: ShapeIcon(
                icon: d.icon,
                size: 40,
                kind: M3EShapeKind.cookie4Sided,
                color: d.kind.colors(theme.colorScheme).$1,
                iconColor: d.kind.colors(theme.colorScheme).$2,
              ),
              selected: checked,
              trailing: M3ECheckbox(
                value: checked,
                onChanged: (bool? v) =>
                    setState(() => v == true ? draft.devices.add(d.id) : draft.devices.remove(d.id)),
              ),
              onTap: () => setState(() => checked ? draft.devices.remove(d.id) : draft.devices.add(d.id)),
            );
          },
        ),
      ],
    );
  }
}

/// Side sheet: smart suggestions (tap to add a scene).
Future<void> showSuggestions(BuildContext context) {
  final HomeStore store = HomeScope.of(context);
  final List<(String, Bi, IconData, Set<String>, bool)> ideas = <(String, Bi, IconData, Set<String>, bool)>[
    (
      '離家節能',
      (zh: '偵測到全家外出時關閉空調與燈光', en: 'Lights and AC off when everyone leaves'),
      M3EIcons.eco,
      <String>{'a1', 'a2', 'l1', 'l2', 'l4'},
      false,
    ),
    (
      '午睡',
      (zh: '13:00 調暗臥室、關窗簾', en: 'Dim the bedroom and close blinds at 13:00'),
      M3EIcons.bedtime,
      <String>{'l3', 'b1'},
      false,
    ),
    ('料理模式', (zh: '開啟吧台燈與抽油煙機', en: 'Bar pendant and range hood on'), M3EIcons.restaurant, <String>{'l4', 'k1'}, true),
  ];
  return M3ESideSheet.show<void>(
    context,
    title: context.tr('智慧建議', 'Suggestions'),
    detached: true,
    width: 360,
    body: Builder(
      builder: (BuildContext context) => M3EList(
        outerRadius: 24,
        innerRadius: 8,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        itemCount: ideas.length,
        itemBuilder: (BuildContext context, int i) {
          final (String name, Bi desc, IconData icon, Set<String> ids, bool on) = ideas[i];
          // Depends on HomeScope, so the button turns into a check as soon as the scene is added.
          final bool added = HomeScope.of(context).scenes.any((Scene s) => s.name == name);
          return M3EListItem(
            headline: context.name(name),
            supportingText: context.bi(desc),
            leading: ShapeIcon(
              icon: icon,
              size: 40,
              kind: M3EShapeKind.cookie4Sided,
              color: M3ETheme.of(context).colorScheme.primaryContainer,
              iconColor: M3ETheme.of(context).colorScheme.onPrimaryContainer,
            ),
            trailing: M3EIconButton(
              variant: M3EIconButtonVariant.tonal,
              isSelected: added,
              icon: const Icon(M3EIcons.add),
              selectedIcon: const Icon(M3EIcons.check),
              onPressed: added
                  ? null
                  : () {
                      store.addScene(
                        Scene(
                          name: name,
                          icon: icon,
                          time: const M3ETime(hour: 13, minute: 0),
                          days: <int>{0, 1, 2, 3, 4, 5, 6},
                          deviceIds: ids,
                          turnOn: on,
                        ),
                      );
                      M3ESnackbar.show(context, message: context.tr('已加入「$name」', 'Added “${enName(name)}”'));
                    },
            ),
          );
        },
      ),
    ),
  );
}
