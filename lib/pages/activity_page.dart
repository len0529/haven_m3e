import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/tr.dart';
import '../state/home_store.dart';
import '../state/tab_reselect.dart';
import '../utils/haptics_helper.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/haven_ui.dart';
import '../widgets/haven_snackbar_theme.dart';

/// Activity: search filter, long-press multi-select (contextual app bar), swipe to mark read / delete, undo.
class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key, required this.actions});

  /// App bar actions shared with the other tabs (appearance, light/dark).
  final List<Widget> actions;

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  final M3ESelectionController _selection = M3ESelectionController();
  final TextEditingController _query = TextEditingController();
  final M3EDismissibleListController _swipe = M3EDismissibleListController();

  static const String _swipeHintKey = 'activity_swipe_hint_shown';

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(_selection.clear));
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowSwipeHint());
  }

  /// Plays the swipe preview on the first row, once ever.
  Future<void> _maybeShowSwipeHint() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_swipeHintKey) ?? false) return;
    if (!mounted || HomeScope.of(context).events.isEmpty) return;
    await prefs.setBool(_swipeHintKey, true);

    // let the page finish settling first
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    // peek the mark-read action (leading = swipe right)
    _swipe.reveal(0, leading: true);

    // hold it open long enough for the user to notice
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    _swipe.close();

    // brief pause before showing the other side
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    // peek the delete action (trailing = swipe left)
    _swipe.reveal(0, leading: false);

    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    _swipe.close();
  }

  @override
  void dispose() {
    _selection.dispose();
    _query.dispose();
    super.dispose();
  }

  List<ActivityEvent> _visible(HomeStore store) {
    final String q = _query.text.trim().toLowerCase();
    if (q.isEmpty) return store.events;
    bool hit(Bi t) => t.zh.contains(q) || t.en.toLowerCase().contains(q);
    return store.events.where((ActivityEvent e) => hit(e.title) || hit(e.detail)).toList();
  }

  void _delete(HomeStore store, List<ActivityEvent> items) {
    final List<(int, ActivityEvent)> removed = <(int, ActivityEvent)>[
      for (final ActivityEvent e in items) (store.events.indexOf(e), e),
    ];
    _selection.clear();
    store.removeEvents(items);
    HapticsHelper.medium();
    M3ESnackbar.show(
      context,
      message: context.tr('已刪除 ${items.length} 則動態', 'Deleted ${items.length} ${items.length == 1 ? 'item' : 'items'}'),
      actionLabel: context.tr('復原', 'Undo'),
      duration: HavenSnackbarTheme.actionDuration,
      onAction: () {
        for (final (int i, ActivityEvent e) in removed) {
          store.insertEvent(i, e);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme scheme = theme.colorScheme;
    final List<ActivityEvent> items = _visible(store);

    List<ActivityEvent> selected() => <ActivityEvent>[
      for (final int i in _selection.selectedIndices)
        if (i < items.length) items[i],
    ];

    return M3ESelection(
      controller: _selection,
      itemCount: items.length,
      backgroundColor: scheme.surface,
      appBar: M3ESelectionAppBar(
        controller: _selection,
        itemCount: items.length,
        selectAllLabel: context.tr('全選', 'Select all'),
        idle: M3EAppBar.top(
          titleText: context.tr('動態', 'Activity'),
          actions: <Widget>[
            M3EIconButton(
              variant: M3EIconButtonVariant.standard,
              icon: const Icon(M3EIcons.done_all),
              tooltip: context.tr('全部標為已讀', 'Mark all as read'),
              onPressed: store.unreadCount == 0 ? null : () => store.markRead(store.events),
            ),
            ...widget.actions,
          ],
        ),
        actions: <Widget>[
          M3EIconButton(
            variant: M3EIconButtonVariant.standard,
            icon: const Icon(M3EIcons.mark_email_read),
            tooltip: context.tr('標為已讀', 'Mark as read'),
            onPressed: () {
              store.markRead(selected());
              _selection.clear();
            },
          ),
          M3EIconButton(
            variant: M3EIconButtonVariant.standard,
            icon: const Icon(M3EIcons.delete),
            tooltip: context.tr('刪除', 'Delete'),
            onPressed: () => _delete(store, selected()),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          // M3 search bar (pill), filters the list below in place.
          M3ESearchBar(
            controller: _query,
            focusNode: TabReselect.activitySearchFocusNode,
            hintText: context.tr('搜尋動態', 'Search activity'),
            leading: const Icon(M3EIcons.search),
            showClearButton: true,
            margin: 16,
            focusedMargin: 8,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SectionHeader(
              title: context.tr('最近動態', 'Recent'),
              count: items.length,
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 12),
            ),
          ),
          Expanded(
            child: M3ERefreshIndicator(
              onRefresh: () {
                HapticsHelper.medium();
                return store.refresh();
              },
              child: ScrollConfiguration(
                // M3EList has no keyboardDismissBehavior parameter; its inner
                // ListView inherits this instead.
                behavior: ScrollConfiguration.of(context)
                    .copyWith(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag),
                child: M3EList.scrollable(
                  // Same segmented group as every other list: big outer corners, small inner corners, thin gaps.
                  outerRadius: 28,
                  innerRadius: 8,
                  gap: kSegmentGap,
                  // Rows with swipe actions use the dismissible style, so radius and gap are repeated here.
                  dismissStyle: const M3EDismissibleListStyle(outerRadius: 28, innerRadius: 8, gap: kSegmentGap),
                  dismissController: _swipe,
                  controller: TabReselect.activityScrollController,
                  listPadding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    BottomPadding.of(context) + BottomPadding.floatingToolbar,
                  ),
                  itemCount: items.length,
                  selection: true,
                  selectionController: _selection,
                  emptyBuilder: Padding(
                    padding: const EdgeInsets.all(48),
                    child: Column(
                      children: <Widget>[
                        Icon(M3EIcons.inbox, size: 48, color: scheme.onSurfaceVariant),
                        const SizedBox(height: 12),
                        Text(
                          context.tr('沒有符合的動態', 'Nothing matches'),
                          style: theme.typeScale.bodyLarge.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  itemBuilder: (BuildContext context, int i) {
                    final ActivityEvent e = items[i];
                    return M3EListItem(
                      headline: context.bi(e.title),
                      supportingText: context.bi(e.detail),
                      // With our own trailing, the package won't add a ⋮ to rows that have swipe actions.
                      trailing: Text(
                        _shortAgo(e.minutesAgo, en: context.isEn),
                        style: havenDisplay(theme.typeScale.titleMedium).copyWith(color: scheme.onSurface),
                      ),
                      leading: M3EBadge(
                        showDot: e.unread,
                        child: ShapeIcon(
                          icon: e.icon,
                          color: e.unread ? scheme.primaryContainer : scheme.surfaceContainerHighest,
                          iconColor: e.unread ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () => store.markRead(<ActivityEvent>[e]),
                      // Two-stage only: a full swipe stops at the action button; deleting always needs a tap.
                      swipe: M3EListItemSwipe(
                        mode: M3EListSwipeMode.reveal,
                        leading: <M3EListSwipeAction>[
                          M3EListSwipeAction(
                            icon: const Icon(M3EIcons.mark_email_read),
                            backgroundColor: scheme.primaryContainer,
                            foregroundColor: scheme.onPrimaryContainer,
                            onPressed: () {
                              HapticsHelper.light();
                              store.markRead(<ActivityEvent>[e]);
                            },
                          ),
                        ],
                        trailing: <M3EListSwipeAction>[
                          M3EListSwipeAction(
                            icon: const Icon(M3EIcons.delete),
                            isPrimary: true,
                            backgroundColor: scheme.errorContainer,
                            foregroundColor: scheme.onErrorContainer,
                            onPressed: () => _delete(store, <ActivityEvent>[e]),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// BunPod-style short times: 3分, 2時, 1天 (English 3m, 2h, 1d).
String _shortAgo(int m, {required bool en}) {
  final (int n, String zh, String unit) = m < 60
      ? (m, '分', 'm')
      : (m < 1440 ? (m ~/ 60, '時', 'h') : (m ~/ 1440, '天', 'd'));
  return en ? '$n$unit' : '$n$zh';
}
