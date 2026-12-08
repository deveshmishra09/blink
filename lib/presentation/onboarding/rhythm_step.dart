import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/rhythm_sample.dart';
import '../../domain/settings.dart';
import '../../vendor/portal_labs/premium_progress_stepper/models/premium_progress_stepper_style.dart';
import '../../vendor/portal_labs/premium_progress_stepper/premium_progress_indicator.dart';
import '../edit.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/blink.dart';

/// The onboarding steps after the welcome, in order.
const List<String> onboardingStepNames = ['Rhythm', 'Permissions', 'Ready'];

/// The thin stepper over every onboarding step after the welcome, with
/// the step's name: "Step 1 of 3 · Rhythm".
class OnboardingSteps extends StatelessWidget {
  const OnboardingSteps({required this.step, super.key});

  final int step;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final total = onboardingStepNames.length;
    final label = 'Step ${step + 1} of $total · ${onboardingStepNames[step]}';
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            PremiumProgressIndicator(
              totalSteps: total,
              currentStep: step,
              style: PremiumProgressStepperStyle(
                activeColor: t.solid,
                inactiveColor: t.border,
                dotColor: t.onSolid,
                indicatorHeight: 8,
                dotSize: 4,
                stepSpacing: 18,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BlinkType.sub.copyWith(color: t.text2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A sample hour run through the user's rhythm: pick one of three, see
/// where breaks land. Onboarding only. [expand] lets the chart take the
/// height left (landscape, beside the controls).
class RhythmSampleCard extends ConsumerStatefulWidget {
  const RhythmSampleCard({this.expand = false, super.key});

  final bool expand;

  @override
  ConsumerState<RhythmSampleCard> createState() => _RhythmSampleCardState();
}

class _RhythmSampleCardState extends ConsumerState<RhythmSampleCard> {
  RhythmSample _sample = RhythmSample.quickChecks;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final d = ref.watch(savedSettingsProvider).value ?? Settings.defaults;
    final rest = d.idleResetEnabled ? d.idleResetLengthSeconds : null;
    final run = runSample(
      _sample,
      frequencySeconds: d.breakFrequencySeconds,
      restSeconds: rest,
    );
    final n = run.breaks.length;
    final why = switch (_sample) {
      _ when run.rests > 0 && run.shortLocks == 0 =>
        'Every lock counted as a rest',
      RhythmSample.quickChecks =>
        run.shortLocks == 0
            ? 'No locks in this hour'
            : '${run.shortLocks} short locks paused the count',
      RhythmSample.mixedDay =>
        run.rests > 0
            ? 'The coffee away counted as a rest'
            : 'Time away only paused the count',
      RhythmSample.longScroll =>
        'No pause: one break each ${durationLabel(d.breakFrequencySeconds)} '
            'of use',
    };
    final chart = Semantics(
      label:
          '${_sample.label}: $n break${n == 1 ? '' : 's'} in this hour, '
          '${run.useMinutes.round()} minutes of use',
      excludeSemantics: true,
      child: CustomPaint(
        painter: _RhythmChart(
          run: run,
          every: d.breakFrequencySeconds / 60,
          use: t.solid,
          lock: t.muted,
          rest: t.highlight,
          onRest: t.onHighlight,
          grid: t.border,
          label: t.text3,
          card: t.card,
        ),
        child: const SizedBox.expand(),
      ),
    );
    Widget swatch(Color c, String l) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(2.5),
            border: Border.all(color: t.border, width: context.hairline),
          ),
        ),
        const SizedBox(width: 5),
        Text(l, style: BlinkType.caption.copyWith(color: t.text2)),
      ],
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        BlinkSegmented<RhythmSample>(
          expand: true,
          options: [for (final s in RhythmSample.values) (s, s.short)],
          value: _sample,
          onChanged: (s) => setState(() => _sample = s),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 12, 2, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  '$n break${n == 1 ? '' : 's'}',
                  key: ValueKey(n),
                  style: BlinkType.value.copyWith(color: t.text1),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'this hour · ${run.useMinutes.round()} min of use',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BlinkType.sub.copyWith(color: t.text2),
                ),
              ),
            ],
          ),
        ),
        if (widget.expand)
          Expanded(child: chart)
        else
          SizedBox(height: 108, child: chart),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              swatch(t.solid, 'Use'),
              swatch(t.muted, 'Short lock'),
              swatch(t.highlight, 'Rest'),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 2),
          child: Text(why, style: BlinkType.sub.copyWith(color: t.text2)),
        ),
      ],
    );
    return BlinkCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: content,
    );
  }
}

/// Break every, Break lasts and the rest length: − and + step them, a tap
/// on a value opens the wheel. Saved at once, so the sample redraws.
class RhythmControls extends ConsumerWidget {
  const RhythmControls({this.dense = false, super.key});

  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(savedSettingsProvider).value ?? Settings.defaults;
    final t = context.tokens;
    void edit(Settings Function(Settings) f) => ref.editSettings(f);
    Widget row(
      String label,
      int seconds,
      int Function(Settings) get,
      Settings Function(Settings, int) set,
    ) {
      final (v, unit) = durationParts(seconds);
      return BlinkValueRow(
        label: label,
        value: v,
        unit: unit,
        dense: dense,
        onMinus: () => edit((s) => set(s, durationStep(get(s), -1))),
        onPlus: () => edit((s) => set(s, durationStep(get(s), 1))),
        onTapValue: () async {
          final picked = await showDurationWheel(
            context,
            title: label,
            seconds: seconds,
          );
          if (picked != null) edit((s) => set(s, picked));
        },
      );
    }

    return BlinkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row(
            'Break every',
            d.breakFrequencySeconds,
            (s) => s.breakFrequencySeconds,
            (s, v) => s.copyWith(breakFrequencySeconds: v),
          ),
          Divider(height: 1, thickness: 1, color: t.divider),
          row(
            'Break lasts',
            d.breakLengthSeconds,
            (s) => s.breakLengthSeconds,
            (s, v) => s.copyWith(breakLengthSeconds: v),
          ),
          Divider(height: 1, thickness: 1, color: t.divider),
          row(
            'Away this long is a rest',
            d.idleResetLengthSeconds,
            (s) => s.idleResetLengthSeconds,
            (s, v) =>
                s.copyWith(idleResetLengthSeconds: v, idleResetEnabled: true),
          ),
        ],
      ),
    );
  }
}

/// The sample hour: a strip of use, short locks and rests on top; below
/// it the countdown climbing to the break line, rests shaded, breaks
/// numbered, ticks every 15 minutes.
class _RhythmChart extends CustomPainter {
  _RhythmChart({
    required this.run,
    required this.every,
    required this.use,
    required this.lock,
    required this.rest,
    required this.onRest,
    required this.grid,
    required this.label,
    required this.card,
  });

  final RhythmRun run;
  final double every;
  final Color use, lock, rest, onRest, grid, label, card;

  void _text(
    Canvas canvas,
    String s,
    Offset at, {
    double size = 10,
    Color? color,
    TextAlign align = TextAlign.left,
    FontWeight weight = FontWeight.w400,
  }) {
    final p = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Urbanist',
          fontSize: size,
          fontWeight: weight,
          color: color ?? label,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = switch (align) {
      TextAlign.center => -p.width / 2,
      TextAlign.right => -p.width,
      _ => 0.0,
    };
    p.paint(canvas, at + Offset(dx, -p.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    const top = 26.0, bottom = 18.0, lane = 10.0;
    final w = size.width;
    final total = math.max(run.totalMinutes, 60.0);
    double x(double m) => w * m / total;
    double y(double v) =>
        top + (size.height - top - bottom) * (1 - (v / every).clamp(0, 1));
    final base = y(0);

    // Lanes and rest shading.
    for (final s in run.spans) {
      final x0 = x(s.start), x1 = x(s.start + s.span.minutes);
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x0, 0, math.max(1, x1 - x0 - 1.5), lane),
        const Radius.circular(3),
      );
      canvas.drawRRect(
        r,
        Paint()..color = s.span.use ? use : (s.rest ? rest : lock),
      );
      if (s.rest) {
        canvas.drawRect(
          Rect.fromLTRB(x0, lane + 2, x1 - 1.5, base),
          Paint()..color = rest.withValues(alpha: .12),
        );
        if (x1 - x0 > 30) {
          _text(
            canvas,
            'rest',
            Offset((x0 + x1) / 2, (lane + base) / 2),
            align: TextAlign.center,
          );
        }
      }
    }

    // Break line and base.
    final dash = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var d = 0.0; d < w; d += 6) {
      canvas.drawLine(Offset(d, y(every)), Offset(d + 3, y(every)), dash);
    }
    _text(canvas, durationLabel((every * 60).round()), Offset(2, y(every) - 8));
    canvas.drawLine(Offset(0, base), Offset(w, base), dash);

    // The countdown, with a soft area under it.
    final line = Path();
    for (var i = 0; i < run.points.length; i++) {
      final p = run.points[i];
      final o = Offset(x(p.minute), y(p.count));
      i == 0 ? line.moveTo(o.dx, o.dy) : line.lineTo(o.dx, o.dy);
    }
    final area = Path.from(line)
      ..lineTo(x(run.points.last.minute), base)
      ..lineTo(0, base)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [rest.withValues(alpha: .28), rest.withValues(alpha: 0)],
        ).createShader(Rect.fromLTRB(0, top, w, base)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = rest
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );

    // Breaks, numbered.
    for (var i = 0; i < run.breaks.length; i++) {
      final bx = x(run.breaks[i]);
      canvas.drawLine(
        Offset(bx, lane + 2),
        Offset(bx, y(every)),
        Paint()
          ..color = rest
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(Offset(bx, y(every)), 10, Paint()..color = card);
      canvas.drawCircle(Offset(bx, y(every)), 8, Paint()..color = rest);
      _text(
        canvas,
        '${i + 1}',
        Offset(bx, y(every)),
        size: 9.5,
        color: onRest,
        align: TextAlign.center,
        weight: FontWeight.w700,
      );
    }

    // Ticks every 15 minutes.
    for (final m in [0, 15, 30, 45, 60]) {
      final tx = x(m.toDouble());
      canvas.drawLine(Offset(tx, base), Offset(tx, base + 3), dash);
      _text(
        canvas,
        m == 60 && w > 240 ? '60 min' : '$m',
        Offset(tx, size.height - 6),
        align: m == 0
            ? TextAlign.left
            : m == 60
            ? TextAlign.right
            : TextAlign.center,
      );
    }
  }

  @override
  bool shouldRepaint(_RhythmChart old) =>
      old.run != run || old.every != every || old.use != use;
}
