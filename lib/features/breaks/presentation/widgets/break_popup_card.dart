import 'dart:async';
import 'package:material_ui/material_ui.dart';

Future<void> showBreakPopup(
  BuildContext context, {
  int durationSeconds = 12,
  required String title,
  required String message,
  required Color primaryColor,
  required Color textColor,
  required double backdropOpacity,
  required bool allowEndingBreakEarly,
  bool Function()? shouldStayOpen,
  VoidCallback? onBreakEnded,
}) async {
  await showGeneralDialog(
    context: context,
    barrierDismissible: false, // Prevents closing by clicking outside
    barrierColor: Colors.black.withValues(
      alpha: backdropOpacity.clamp(20, 100) / 100,
    ),
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (context, animation, secondaryAnimation) {
      return Center(
        child: BreakPopupCard(
          initialSeconds: durationSeconds,
          title: title,
          message: message,
          primaryColor: primaryColor,
          textColor: textColor,
          allowEndingBreakEarly: allowEndingBreakEarly,
          shouldStayOpen: shouldStayOpen,
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );
    },
  );
  onBreakEnded?.call();
}

class BreakPopupCard extends StatefulWidget {
  final int initialSeconds;
  final String title;
  final String message;
  final Color primaryColor;
  final Color textColor;
  final bool allowEndingBreakEarly;
  final bool Function()? shouldStayOpen;

  const BreakPopupCard({
    super.key,
    required this.initialSeconds,
    required this.title,
    required this.message,
    required this.primaryColor,
    required this.textColor,
    required this.allowEndingBreakEarly,
    this.shouldStayOpen,
  });

  @override
  State<BreakPopupCard> createState() => _BreakPopupCardState();
}

class _BreakPopupCardState extends State<BreakPopupCard> {
  late int _remainingSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.initialSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (widget.shouldStayOpen != null && !widget.shouldStayOpen!()) {
        timer.cancel();
        if (mounted) Navigator.of(context).pop();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        if (mounted) Navigator.of(context).pop();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _formattedTime {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 440,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: widget.primaryColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Colors.black45,
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Title & Cancel Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.title,
                  style: TextStyle(
                    color: widget.textColor,
                    fontSize: 24,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (widget.allowEndingBreakEarly)
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: widget.textColor,
                      side: BorderSide(
                        color: widget.textColor.withValues(alpha: 0.54),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: const Text('Cancel Break'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            // Body Message
            Text(
              widget.message,
              style: TextStyle(
                color: widget.textColor,
                fontSize: 16,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            // Bottom-Right Countdown Timer
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                _formattedTime,
                style: TextStyle(
                  color: widget.textColor.withValues(alpha: 0.70),
                  fontSize: 16,
                  fontFeatures: [
                    FontFeature.tabularFigures(),
                  ], // Prevents jitter as digits change
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
