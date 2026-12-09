import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:border_beam_flutter/border_beam_flutter.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../state/home_store.dart';
import '../utils/haptics_helper.dart';

/// One contextual suggestion: when it applies, what it does, and how to undo it.
class _Idea {
  const _Idea({
    required this.id,
    required this.icon,
    required this.title,
    required this.reason,
    required this.action,
    required this.done,
    required this.applies,
    required this.apply,
  });

  final String id;
  final IconData icon;
  final Bi title;

  /// Why Haven is suggesting it: the AI always says what it noticed.
  final Bi reason;
  final Bi action;
  final Bi done;
  final bool Function(HomeStore s) applies;

  /// Runs the action and returns the undo.
  final VoidCallback Function(HomeStore s) apply;
}

Device _dev(HomeStore s, String id) => s.devices.firstWhere((Device d) => d.id == id);

VoidCallback _setLevel(HomeStore s, String id, double level) {
  final Device d = _dev(s, id);
  final (bool on, double was) = (d.on, d.level);
  s.setLevel(d, level);
  return () {
    s.setLevel(d, was);
    s.toggle(d, on);
  };
}

VoidCallback _turnOff(HomeStore s, String id) {
  final Device d = _dev(s, id);
  s.toggle(d, false);
  return () => s.toggle(d, true);
}

/// Checked in order; the first one that applies and wasn't dismissed is shown.
final List<_Idea> _ideas = <_Idea>[
  _Idea(
    id: 'cool',
    icon: M3EIcons.ac_unit,
    title: (zh: '客廳正在變熱', en: 'The living room is warming up'),
    reason: (
      zh: '室內比目標溫度高了 2°C 以上，調高風速會更快降溫。',
      en: 'It’s over 2°C above your target. A higher fan speed cools it down faster.',
    ),
    action: (zh: '風速調到 3', en: 'Fan to 3'),
    done: (zh: '客廳冷氣風速已調到 3', en: 'Living room AC set to fan 3'),
    applies: (HomeStore s) => _dev(s, 'a1').on && _dev(s, 'a1').level < 0.7 && s.indoorTemp - s.targetTemp >= 2,
    apply: (HomeStore s) => _setLevel(s, 'a1', 0.75),
  ),
  _Idea(
    id: 'movie',
    icon: M3EIcons.light,
    title: (zh: '看電視時調暗主燈？', en: 'Dim the lights for TV?'),
    reason: (
      zh: '電視開著，主燈亮度還在 80%。調到 30% 可以減少螢幕反光。',
      en: 'The TV is on and the ceiling light is bright. 30% cuts the glare on screen.',
    ),
    action: (zh: '調到 30%', en: 'Dim to 30%'),
    done: (zh: '主燈已調到 30%', en: 'Ceiling light dimmed to 30%'),
    applies: (HomeStore s) => _dev(s, 'm2').on && _dev(s, 'l1').on && _dev(s, 'l1').level > 0.45,
    apply: (HomeStore s) => _setLevel(s, 'l1', 0.3),
  ),
  _Idea(
    id: 'kitchen',
    icon: M3EIcons.light,
    title: (zh: '廚房的燈還開著', en: 'Kitchen light left on'),
    reason: (zh: '廚房已經 45 分鐘沒有偵測到動靜。', en: 'No motion in the kitchen for 45 minutes.'),
    action: (zh: '關燈', en: 'Turn off'),
    done: (zh: '吧台吊燈已關閉', en: 'Bar pendant turned off'),
    applies: (HomeStore s) => _dev(s, 'l4').on,
    apply: (HomeStore s) => _turnOff(s, 'l4'),
  ),
  _Idea(
    id: 'bedside',
    icon: M3EIcons.nightlight,
    title: (zh: '臥室沒人，床頭燈還亮著', en: 'Bedside lamp on in an empty room'),
    reason: (zh: '大家都在客廳，臥室已經一小時沒人。', en: 'Everyone’s in the living room. The bedroom has been empty for an hour.'),
    action: (zh: '關燈', en: 'Turn off'),
    done: (zh: '床頭燈已關閉', en: 'Bedside lamp turned off'),
    applies: (HomeStore s) => _dev(s, 'l3').on,
    apply: (HomeStore s) => _turnOff(s, 'l3'),
  ),
];

/// Energy colours for AI moments: three cool hues only (blue, violet, cyan), hand-picked
/// so they meet cleanly in the glow instead of turning muddy.
List<Color> energyColors(Brightness b) => b == Brightness.dark
    ? const <Color>[Color(0xFF7AA2FF), Color(0xFFB49CFF), Color(0xFF5CD8F0)]
    : const <Color>[Color(0xFF3B6FF5), Color(0xFF8A5CF5), Color(0xFF13A9C9)];

const Duration _kMorph = Duration(milliseconds: 520);
const Curve _kEase = Curves.easeInOutCubicEmphasized;

/// thinking → ready → working → done → ready (next idea), or collapse when nothing is left.
enum _Phase { thinking, ready, working, done }

/// Home's contextual AI suggestion. Content first: it only appears when there is something worth
/// doing. A travelling beam means Haven is busy; a soft breathing glow means an answer is waiting.
class AiSuggestionCard extends StatefulWidget {
  const AiSuggestionCard({super.key});

  @override
  State<AiSuggestionCard> createState() => _AiSuggestionCardState();
}

class _AiSuggestionCardState extends State<AiSuggestionCard> with SingleTickerProviderStateMixin {
  /// Kept for the session so switching tabs doesn't bring back dismissed ideas or replay the intro.
  static final Set<String> _dismissed = <String>{};
  static bool _primed = false;

  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(seconds: 3));
  _Phase _phase = _primed ? _Phase.ready : _Phase.thinking;

  /// The idea being worked on; once applied it no longer "applies", so it is pinned here.
  _Idea? _current;
  VoidCallback? _undo;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (_phase == _Phase.thinking) {
      _after(1300, () {
        _primed = true;
        _phase = _Phase.ready;
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _spin.dispose();
    super.dispose();
  }

  void _after(int ms, VoidCallback change) {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: ms), () => setState(change));
  }

  _Idea? _pick(HomeStore store) =>
      _ideas.where((_Idea i) => !_dismissed.contains(i.id) && i.applies(store)).firstOrNull;

  void _accept(_Idea idea) {
    HapticsHelper.light();
    setState(() {
      _current = idea;
      _phase = _Phase.working;
    });
    // Pretend the device takes a moment to respond, then confirm and move on.
    _after(900, () {
      _undo = idea.apply(HomeScope.of(context));
      _dismissed.add(idea.id);
      HapticsHelper.success();
      _phase = _Phase.done;
      // Long enough to read the confirmation and reach Undo, then move on.
      _timer = Timer(const Duration(milliseconds: 3000), () => setState(() => _phase = _Phase.ready));
    });
  }

  /// Reverts the last action and brings its suggestion back.
  void _revert(_Idea idea) {
    HapticsHelper.light();
    _timer?.cancel();
    _undo?.call();
    setState(() {
      _undo = null;
      _dismissed.remove(idea.id);
      _phase = _Phase.ready;
    });
  }

  void _dismiss(_Idea idea) {
    HapticsHelper.light();
    setState(() => _dismissed.add(idea.id));
  }

  /// The sparkle turns while busy and coasts to a stop at a full turn instead of freezing mid-spin.
  void _syncSpin(bool busy) {
    if (busy) {
      if (!_spin.isAnimating || _spin.status != AnimationStatus.forward) _spin.repeat();
    } else if (_spin.isAnimating && _spin.value < 1) {
      _spin.animateTo(1, duration: _spin.duration! * (1 - _spin.value + 0.6), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final HomeStore store = HomeScope.of(context);
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme s = theme.colorScheme;
    final bool dark = theme.brightness == Brightness.dark;
    final List<Color> colors = energyColors(theme.brightness);
    final _Idea? idea = switch (_phase) {
      _Phase.ready => _current = _pick(store),
      _Phase.working || _Phase.done => _current,
      _Phase.thinking => null,
    };
    final bool busy = _phase == _Phase.thinking || _phase == _Phase.working;
    _syncSpin(busy && !MediaQuery.disableAnimationsOf(context));

    final String header = switch (_phase) {
      _Phase.thinking => context.tr('正在看看你的家…', 'Looking at your home…'),
      _Phase.ready => context.tr('Haven 建議', 'Suggested by Haven'),
      _Phase.working => context.tr('處理中…', 'Working on it…'),
      _Phase.done => context.tr('完成', 'Done'),
    };
    // Nothing left to suggest: collapse. (Checked before building the body, which needs an idea.)
    if (_phase == _Phase.ready && idea == null) {
      return AnimatedSize(
        duration: _kMorph,
        curve: _kEase,
        alignment: Alignment.topCenter,
        child: const SizedBox(width: double.infinity),
      );
    }
    final Widget body = switch (_phase) {
      _Phase.thinking => _Skeleton(key: const ValueKey<String>('thinking'), spin: _spin),
      _Phase.done => _Done(key: ValueKey<String>('done-${idea!.id}'), idea: idea, onUndo: () => _revert(idea)),
      _ => _Answer(
        // Same key for ready and working, so only the button changes while it runs.
        key: ValueKey<String>(idea!.id),
        idea: idea,
        working: _phase == _Phase.working,
        onAccept: () => _accept(idea),
        onDismiss: () => _dismiss(idea),
      ),
    };

    final Widget card = Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      // Two beams, each fading itself in and out: a soft breathing glow when an answer is
      // waiting, a travelling beam while Haven is busy.
      child: BorderBeam(
        size: BorderBeamSize.pulseInner,
        active: !busy,
        customColors: colors,
        theme: dark ? BorderBeamTheme.dark : BorderBeamTheme.light,
        borderRadius: 28,
        strength: 0.6,
        child: BorderBeam(
          size: BorderBeamSize.md,
          active: busy,
          customColors: colors,
          theme: dark ? BorderBeamTheme.dark : BorderBeamTheme.light,
          borderRadius: 28,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: s.surfaceContainerLow,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: s.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // The header stays put across phases; only its words cross-fade.
                  Row(
                    children: <Widget>[
                      _Spark(spin: _spin, colors: colors),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          layoutBuilder: _topLeft,
                          child: Text(
                            header,
                            key: ValueKey<String>(header),
                            style: theme.typeScale.labelLarge.copyWith(color: s.onSurfaceVariant),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AnimatedSize(
                    duration: _kMorph,
                    curve: _kEase,
                    alignment: Alignment.topLeft,
                    child: AnimatedSwitcher(
                      duration: _kMorph,
                      reverseDuration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      layoutBuilder: _topLeft,
                      transitionBuilder: _materialize,
                      child: body,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return AnimatedSize(duration: _kMorph, curve: _kEase, alignment: Alignment.topCenter, child: card);
  }
}

Widget _topLeft(Widget? current, List<Widget> previous) =>
    Stack(alignment: Alignment.topLeft, children: <Widget>[...previous, ?current]);

/// Content comes into focus: fades in, rises a few points and un-blurs.
Widget _materialize(Widget child, Animation<double> a) => AnimatedBuilder(
  animation: a,
  child: child,
  builder: (BuildContext context, Widget? child) {
    final double t = a.value;
    return Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, 8 * (1 - t)),
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 6 * (1 - t), sigmaY: 6 * (1 - t)),
          child: child,
        ),
      ),
    );
  },
);

/// The sparkle, painted with the energy colours; the gradient turns while Haven is busy.
class _Spark extends StatelessWidget {
  const _Spark({required this.spin, required this.colors});

  final Animation<double> spin;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: spin,
      builder: (BuildContext context, Widget? child) => ShaderMask(
        shaderCallback: (Rect r) => SweepGradient(
          colors: <Color>[...colors, colors.first],
          transform: GradientRotation(spin.value * 2 * math.pi),
        ).createShader(r),
        child: child,
      ),
      child: const Icon(M3EIcons.auto_awesome, size: 20, color: Colors.white),
    );
  }
}

/// Placeholder shaped like an answer (title, two lines, button row), so the card barely changes height.
class _Skeleton extends StatelessWidget {
  const _Skeleton({super.key, required this.spin});

  final Animation<double> spin;

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final Color base = theme.colorScheme.surfaceContainerHighest;
    final Color sheen = energyColors(theme.brightness).first.withValues(alpha: 0.28);
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      widthFactor: widthFactor,
      child: AnimatedBuilder(
        animation: spin,
        builder: (BuildContext context, _) => Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height / 2),
            gradient: LinearGradient(
              colors: <Color>[base, sheen, base],
              begin: Alignment(-3 + spin.value * 6, 0),
              end: Alignment(-1 + spin.value * 6, 0),
            ),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: bar(0.7, 20)),
        const SizedBox(height: 12),
        bar(1, 12),
        const SizedBox(height: 10),
        bar(0.55, 12),
        const SizedBox(height: 70),
      ],
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer({
    super.key,
    required this.idea,
    required this.working,
    required this.onAccept,
    required this.onDismiss,
  });

  final _Idea idea;
  final bool working;
  final VoidCallback onAccept;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme s = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(context.bi(idea.title), style: theme.typeScale.titleLarge.copyWith(color: s.onSurface)),
        const SizedBox(height: 4),
        Text(context.bi(idea.reason), style: theme.typeScale.bodyMedium.copyWith(color: s.onSurfaceVariant)),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            AnimatedOpacity(
              opacity: working ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              child: M3EButton(
                style: M3EButtonStyle.text,
                onPressed: working ? null : onDismiss,
                label: Text(context.tr('先不要', 'Not now')),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedSize(
              duration: const Duration(milliseconds: 320),
              curve: _kEase,
              child: M3EButton(
                style: M3EButtonStyle.filled,
                onPressed: working ? () {} : onAccept,
                icon: working
                    ? SizedBox.square(dimension: 20, child: M3ELoadingIndicator(size: 20, color: s.onPrimary))
                    : Icon(idea.icon),
                label: Text(working ? context.tr('執行中', 'Working') : context.bi(idea.action)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Confirmation that bridges to the next idea; about the same height as an answer.
class _Done extends StatelessWidget {
  const _Done({super.key, required this.idea, required this.onUndo});

  final _Idea idea;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EColorScheme s = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: s.primaryContainer, shape: BoxShape.circle),
              child: Icon(M3EIcons.check, size: 20, color: s.onPrimaryContainer),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(context.bi(idea.done), style: theme.typeScale.titleLarge.copyWith(color: s.onSurface)),
            ),
            // Up here, not in the button row: the next suggestion's main button appears down there,
            // so a late tap on Undo can't run the next action by mistake.
            M3EButton(
              style: M3EButtonStyle.text,
              onPressed: onUndo,
              icon: const Icon(M3EIcons.undo),
              label: Text(context.tr('復原', 'Undo')),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          context.tr('正在找下一件可以幫忙的事…', 'Looking for what else I can help with…'),
          style: theme.typeScale.bodyMedium.copyWith(color: s.onSurfaceVariant),
        ),
        const SizedBox(height: 52),
      ],
    );
  }
}
