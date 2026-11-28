import 'package:material_ui/material_ui.dart';

class BreakNotificationBanner extends StatefulWidget {
  final String title;
  final VoidCallback onStart;
  final VoidCallback onSnooze;
  final bool showSnooze;
  final bool showSkip;
  final VoidCallback onSkip;
  final Color backgroundColor;
  final Color textColor;

  const BreakNotificationBanner({
    super.key,
    required this.title,
    required this.onStart,
    required this.onSnooze,
    required this.onSkip,
    this.showSnooze = true,
    this.showSkip = false,
    this.backgroundColor = const Color(0xFF1565C0),
    this.textColor = Colors.white,
  });

  @override
  State<BreakNotificationBanner> createState() =>
      _BreakNotificationBannerState();
}

class _BreakNotificationBannerState extends State<BreakNotificationBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _offsetAnimation;

  ButtonStyle get _buttonStyle => OutlinedButton.styleFrom(
    foregroundColor: widget.textColor,
    side: BorderSide(color: widget.textColor.withValues(alpha: 0.54)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0.0, -1.0), // Starts above the screen
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 30,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _offsetAnimation,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: widget.backgroundColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: widget.showSkip
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.title,
                        style: TextStyle(
                          color: widget.textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.left,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: widget.onStart,
                            style: _buttonStyle,
                            child: const Text('Start'),
                          ),
                          if (widget.showSnooze) ...[
                            const SizedBox(width: 12),
                            OutlinedButton(
                              onPressed: widget.onSnooze,
                              style: _buttonStyle,
                              child: const Text('Snooze'),
                            ),
                          ],
                          const SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: widget.onSkip,
                            style: _buttonStyle,
                            child: const Text('Skip'),
                          ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title,
                          style: TextStyle(
                            color: widget.textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        onPressed: widget.onStart,
                        style: _buttonStyle,
                        child: const Text('Start'),
                      ),
                      if (widget.showSnooze) ...[
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: widget.onSnooze,
                          style: _buttonStyle,
                          child: const Text('Snooze'),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
