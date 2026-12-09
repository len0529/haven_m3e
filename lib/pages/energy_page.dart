import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../utils/haptics_helper.dart';
import '../state/home_store.dart';
import '../state/tab_reselect.dart';
import '../widgets/bottom_padding.dart';
import '../widgets/haven_ui.dart';

/// Energy: period tabs, budget ring, budget slider, eco mode, category breakdown, custom date range.
class EnergyPage extends StatefulWidget {
  const EnergyPage({super.key});

  @override
  State<EnergyPage> createState() => _EnergyPageState();
}

class _EnergyPageState extends State<EnergyPage> {
  int _period = 2;

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme scheme = theme.colorScheme;
    final Map<DeviceKind, double> usage = store.usageBy(_period);
    final double total = usage.values.fold(0, (double a, double b) => a + b);
    final List<String> periods = context.isEn
        ? const <String>['Today', 'This week', 'This month']
        : const <String>['今日', '本週', '本月'];
    final double budget = store.monthlyBudget * <double>[1 / 30, 7 / 30, 1][_period];
    final double ratio = (total / budget).clamp(0, 1.2);
    final int overPct = ((ratio - 1) * 100).round();
    final int leftPct = ((1 - ratio) * 100).round();
    final String budgetText = budget.toStringAsFixed(budget < 100 ? 1 : 0);
    final bool over = total > budget;
    final Color heroBg = scheme.primaryContainer;
    final Color heroFg = scheme.onPrimaryContainer;

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            controller: TabReselect.energyScrollController,
            padding: EdgeInsets.fromLTRB(16, 16, 16, BottomPadding.of(context) + BottomPadding.floatingToolbar),
            children: <Widget>[
              // BunPod-style pastel hero card.
              M3ECard(
                variant: M3ECardVariant.filled,
                color: heroBg,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            context.tr('${periods[_period]}用電', 'Used ${periods[_period].toLowerCase()}'),
                            style: havenDisplay(theme.typeScale.titleLarge).copyWith(color: heroFg),
                          ),
                        ),
                        M3ETooltip(
                          richTitle: context.tr('預算如何計算？', 'How is the budget worked out?'),
                          richMessage: context.tr(
                            '月預算依期間等比例換算：今日 = 1/30、本週 = 7/30。節能模式會降低空調功率約 18%。',
                            'The monthly budget is scaled to the period: today = 1/30, this week = 7/30. Eco mode cuts climate power by about 18%.',
                          ),
                          child: Icon(M3EIcons.info_outline, color: heroFg.withValues(alpha: 0.8)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // The period is a filter, not navigation, so it's a connected button group inside the hero card.
                    SizedBox(
                      width: double.infinity,
                      child: M3EButtonGroup(
                        type: M3EButtonGroupType.connected,
                        size: M3EButtonSize.sm,
                        // Sits on the primaryContainer hero card, so selection inverts instead.
                        decoration: M3EButtonDecoration.styleFrom(
                          backgroundColor: heroFg.withValues(alpha: 0.08),
                          foregroundColor: heroFg,
                          selectedBackgroundColor: heroFg,
                          selectedForegroundColor: heroBg,
                          selectedRadius: 14,
                        ),
                        selectionRequired: true,
                        selectedIndex: _period,
                        onSelectedIndexChanged: (int? i) {
                          if (i == null) return;
                          HapticsHelper.selection();
                          setState(() => _period = i);
                        },
                        actions: <M3EButtonGroupAction>[
                          for (final String p in periods) M3EButtonGroupAction(label: Text(p)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 200,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          M3EProgressIndicator.circularWavy(
                            value: ratio.clamp(0, 1),
                            size: 200,
                            strokeWidth: 7,
                            color: over ? scheme.error : heroFg,
                            trackColor: heroFg.withValues(alpha: 0.15),
                          ),
                          Text.rich(
                            TextSpan(
                              children: <InlineSpan>[
                                TextSpan(
                                  text: total.toStringAsFixed(total < 100 ? 1 : 0),
                                  style: havenDisplay(theme.typeScale.displayLarge),
                                ),
                                TextSpan(
                                  text: ' kWh',
                                  style: theme.typeScale.titleMedium.copyWith(color: heroFg.withValues(alpha: 0.7)),
                                ),
                              ],
                            ),
                            style: TextStyle(color: over ? scheme.error : heroFg),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // A status pill instead of floating coloured text.
                    Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: over ? scheme.errorContainer : heroFg,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        over
                            ? context.tr('已超出預算 $overPct%', '$overPct% over budget')
                            : context.tr(
                                '預算 $budgetText kWh · 剩餘 $leftPct%',
                                'Budget $budgetText kWh · $leftPct% left',
                              ),
                        style: theme.typeScale.labelLarge.copyWith(
                          color: over ? scheme.onErrorContainer : heroBg,
                          fontWeight: FontWeight.w500,
                          fontFeatures: kHavenTabular,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _TrendCard(total: total, period: _period),
              const SizedBox(height: 12),
              // Budget and eco mode are one group of settings, joined as a two-part segmented group.
              M3ECard(
                variant: M3ECardVariant.filled,
                borderRadius: havenSegmentRadius(0, 2),
                color: scheme.surfaceContainerHigh,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text.rich(
                      TextSpan(
                        children: <InlineSpan>[
                          TextSpan(
                            text: context.tr('每月預算  ', 'Monthly budget  '),
                            style: theme.typeScale.titleSmall.copyWith(color: scheme.onSurfaceVariant),
                          ),
                          TextSpan(
                            text: '${store.monthlyBudget.round()}',
                            style: havenDisplay(theme.typeScale.headlineSmall),
                          ),
                          TextSpan(
                            text: ' kWh',
                            style: theme.typeScale.titleSmall.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                      style: TextStyle(color: scheme.onSurface),
                    ),
                    const SizedBox(height: 8),
                    M3ESlider(
                      value: store.monthlyBudget,
                      min: 150,
                      max: 500,
                      size: M3ESliderSize.s,
                      label: '${store.monthlyBudget.round()}',
                      onChanged: store.setBudget,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: kSegmentGap),
              // BunPod-style colour block: eco mode is its own tile that changes colour when on.
              _EcoTile(
                on: store.ecoMode,
                onChanged: (bool v) {
                  HapticsHelper.selection();
                  store.setEco(v);
                },
              ),
              SectionHeader(title: context.tr('依類別', 'By category'), count: usage.length),
              _ShareBar(usage: usage, total: total),
              const SizedBox(height: 12),
              M3EList(
                outerRadius: 28,
                innerRadius: 8,
                itemCount: usage.length,
                itemBuilder: (BuildContext context, int i) {
                  final MapEntry<DeviceKind, double> e = usage.entries.elementAt(i);
                  final (Color c, Color onC) = e.key.colors(scheme);
                  return M3EListItem(
                    headline: context.tr(e.key.label, e.key.labelEn),
                    supportingText: context.tr(
                      '佔 ${(e.value / total * 100).round()}%',
                      '${(e.value / total * 100).round()}% of total',
                    ),
                    leading: ShapeIcon(
                      icon: e.key.icon,
                      size: 40,
                      kind: M3EShapeKind.cookie4Sided,
                      color: c,
                      iconColor: onC,
                    ),
                    trailing: Text(
                      e.value.toStringAsFixed(1),
                      style: havenDisplay(theme.typeScale.titleLarge).copyWith(color: scheme.onSurface),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Eco mode tile: neutral when off, the whole tile turns seed-tinted when on.
class _EcoTile extends StatelessWidget {
  const _EcoTile({required this.on, required this.onChanged});

  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme s = theme.colorScheme;
    final Color bg = on ? s.primaryContainer : s.surfaceContainerHigh;
    final Color fg = on ? s.onPrimaryContainer : s.onSurface;
    return SegmentedCard(
      index: 1,
      count: 2,
      builder: (BorderRadius radius, ValueChanged<M3EInteractionState> onState) => M3ECard(
        variant: M3ECardVariant.filled,
        borderRadius: radius,
        onStateChanged: onState,
        color: bg,
        onPressed: () => onChanged(!on),
        child: Row(
          children: <Widget>[
            ShapeIcon(
              icon: M3EIcons.eco,
              color: on ? s.primary : s.surfaceContainerHighest,
              iconColor: on ? s.onPrimary : s.onSurfaceVariant,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    context.tr('節能模式', 'Eco mode'),
                    style: havenDisplay(theme.typeScale.titleLarge).copyWith(color: fg),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.tr('空調 +1°C、離峰才運轉暖風機', 'AC +1°C, heater off-peak only'),
                    style: theme.typeScale.bodyMedium.copyWith(color: fg.withValues(alpha: 0.8)),
                  ),
                ],
              ),
            ),
            M3ESwitch(value: on, selectedIcon: const Icon(M3EIcons.check), onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

/// Trend bars: today by 4-hour block, this week by day, this month by week.
/// Pill bars in the pastel tone; the current one is charcoal and labelled.
class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.total, required this.period});

  final double total;
  final int period;

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme s = theme.colorScheme;
    final bool en = context.isEn;
    final (List<String> labels, List<double> weights, int current, String title) = switch (period) {
      0 => (
        <String>[for (int h = 0; h < 24; h += 4) en ? '$h:00' : '$h時'],
        <double>[0.06, 0.04, 0.14, 0.22, 0.24, 0.30],
        (DateTime.now().hour ~/ 4).clamp(0, 5),
        en ? 'Every 4 hours' : '每 4 小時用電',
      ),
      1 => (
        en ? kWeekdaysEn : kWeekdaysZh,
        <double>[0.14, 0.16, 0.12, 0.17, 0.15, 0.11, 0.15],
        DateTime.now().weekday - 1,
        en ? 'Daily' : '每日用電',
      ),
      _ => (
        <String>[for (int w = 1; w <= 4; w++) en ? 'Wk $w' : '第 $w 週'],
        <double>[0.27, 0.24, 0.29, 0.20],
        ((DateTime.now().day - 1) ~/ 7).clamp(0, 3),
        en ? 'Weekly' : '每週用電',
      ),
    };
    final double peak = weights.reduce((double a, double b) => a > b ? a : b);
    const double chartHeight = 120;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: s.surfaceContainerHigh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: havenDisplay(theme.typeScale.titleMedium).copyWith(color: s.onSurface)),
          const SizedBox(height: 16),
          SizedBox(
            height: chartHeight + 28,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (int i = 0; i < weights.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        if (i == current)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              (total * weights[i]).toStringAsFixed(1),
                              style: havenDisplay(theme.typeScale.labelLarge).copyWith(color: s.onSurface),
                            ),
                          ),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: weights[i] / peak),
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutCubic,
                          builder: (BuildContext context, double v, _) => Container(
                            height: chartHeight * v,
                            constraints: const BoxConstraints(maxWidth: 40),
                            decoration: BoxDecoration(
                              color: i == current ? s.primary : s.primaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              for (int i = 0; i < labels.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    style: theme.typeScale.labelMedium.copyWith(
                      color: i == current ? s.onSurface : s.onSurfaceVariant,
                      fontWeight: i == current ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Category share bar: each segment uses its category colour, so the biggest user stands out.
class _ShareBar extends StatelessWidget {
  const _ShareBar({required this.usage, required this.total});

  final Map<DeviceKind, double> usage;
  final double total;

  @override
  Widget build(BuildContext context) {
    final M3EColorScheme s = M3ETheme.of(context).colorScheme;
    final List<MapEntry<DeviceKind, double>> parts = usage.entries.toList();
    return SizedBox(
      height: 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < parts.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              flex: (parts[i].value / total * 1000).round().clamp(1, 1000),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: parts[i].key.colors(s).$1,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(i == 0 ? 10 : 4),
                    right: Radius.circular(i == parts.length - 1 ? 10 : 4),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
