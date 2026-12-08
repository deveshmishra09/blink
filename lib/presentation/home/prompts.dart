import 'package:material_ui/material_ui.dart';

import '../../domain/prompts.dart';
import '../theme.dart';
import '../widgets/blink.dart';
import '../widgets/mascot.dart';

/// Blink's Play listing. Placeholder until the friend's Play Console
/// publishes it; the package id is final.
const String playUrl =
    'https://play.google.com/store/apps/details?id=com.devzshx.blink';

/// The words of each reminder.
({String title, String message, String action}) promptCopy(PromptKind k) =>
    switch (k) {
      PromptKind.battery => (
        title: 'Keep breaks coming',
        message:
            'Your phone may pause Blink to save battery. Set it to '
            'Unrestricted so no break is missed.',
        action: 'Allow',
      ),
      PromptKind.widgets => (
        title: 'Blink on your home screen',
        message: 'See your next break at a glance, and pause in one tap.',
        action: 'Choose a widget',
      ),
      PromptKind.rate => (
        title: 'Enjoying Blink?',
        message: 'A rating on Play helps others find it.',
        action: 'Rate on Play',
      ),
    };

/// Proposal A: the bottom sheet. A swipe down answers Later.
Future<PromptAnswer> showPromptSheet(
  BuildContext context,
  PromptKind kind,
) async {
  final copy = promptCopy(kind);
  final answer = await showBlinkSheet<PromptAnswer>(
    context,
    title: copy.title,
    message: copy.message,
    centerTitle: true,
    builder: (context) => PromptButtons(
      action: copy.action,
      onAnswer: (a) => Navigator.of(context).pop(a),
    ),
  );
  return answer ?? PromptAnswer.later;
}

/// The action, Remind me later and Don't show again, stacked.
class PromptButtons extends StatelessWidget {
  const PromptButtons({
    super.key,
    required this.action,
    required this.onAnswer,
    this.compact = false,
  });

  final String action;
  final ValueChanged<PromptAnswer> onAnswer;

  /// The Home card: action and Later side by side, shorter.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final height = compact ? 40.0 : 52.0;
    Widget button(String label, PromptAnswer a, Color bg, Color fg) =>
        BlinkPressable(
          onTap: () => onAnswer(a),
          semanticLabel: label,
          child: Container(
            height: height,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(height / 2),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BlinkType.action.copyWith(
                fontSize: compact ? 14 : 16,
                color: fg,
              ),
            ),
          ),
        );
    final go = button(action, PromptAnswer.action, t.solid, t.onSolid);
    // Short screens (landscape phones) put the sheet's buttons on one row.
    final row = !compact && MediaQuery.sizeOf(context).height < 500;
    final later = button(
      compact || row ? 'Later' : 'Remind me later',
      PromptAnswer.later,
      t.muted,
      t.text1,
    );
    final never = BlinkPressable(
      onTap: () => onAnswer(PromptAnswer.never),
      semanticLabel: 'Don’t show again',
      child: Padding(
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 6, vertical: 10)
            : const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Don’t show again',
          textAlign: TextAlign.center,
          style: BlinkType.sub.copyWith(color: t.text2),
        ),
      ),
    );
    if (!compact) {
      // One row, so the sheet stays one button tall on a short screen.
      return row
          ? Row(
              children: [
                never,
                const SizedBox(width: 12),
                Expanded(child: later),
                const SizedBox(width: 8),
                Expanded(child: go),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [go, const SizedBox(height: 8), later, never],
            );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: compact
          // One line: the card must leave Home's arc its room.
          ? [
              Row(
                children: [
                  Expanded(child: go),
                  const SizedBox(width: 8),
                  Expanded(child: later),
                  const SizedBox(width: 4),
                  never,
                ],
              ),
            ]
          : [go, const SizedBox(height: 8), later, never],
    );
  }
}

/// Proposal B: the quiet card at the top of Home (rate only).
class PromptCard extends StatelessWidget {
  const PromptCard({super.key, required this.kind, required this.onAnswer});

  final PromptKind kind;
  final ValueChanged<PromptAnswer> onAnswer;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final copy = promptCopy(kind);
    return BlinkCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (kind == PromptKind.widgets)
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: t.muted,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.widgets_outlined, size: 18, color: t.text1),
                )
              else
                const BlinkMascot(pose: MascotPose.awake, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.title,
                      style: BlinkType.label.copyWith(color: t.text1),
                    ),
                    Text(
                      copy.message,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BlinkType.sub.copyWith(color: t.text2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          PromptButtons(
            action: switch (kind) {
              PromptKind.rate => 'Rate',
              PromptKind.widgets => 'Choose',
              _ => copy.action,
            },
            onAnswer: onAnswer,
            compact: true,
          ),
        ],
      ),
    );
  }
}
