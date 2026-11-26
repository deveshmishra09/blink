import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.title});

  final String title;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const MethodChannel _foregroundChannel = MethodChannel(
    'blink/foreground',
  );
  final _title = 'Time for a break.';
  final _message = 'Rest your eyes.\nStretch your legs.\nBreathe. Relax.';
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  int _selectedIndex = 0;
  late final PageController _tabPageController;
  bool _breaksEnable = true;
  bool _smartBreaksEnable = true;
  bool _snoozeEnable = true;
  String _limitEnable = 'No limit';
  bool _skipBreaksEnable = false;
  bool _immediatelyStartBreaksEnable = false;
  bool _allowEndingBreaksEarlyEnable = true;
  final Map<String, bool> _switchStates = {};
  Duration _breakFrequency = const Duration(hours: 1);
  Duration _breakLength = const Duration(minutes: 2);
  Duration _minimumIdleTime = const Duration(minutes: 5);
  Duration _snoozeLength = const Duration(minutes: 5);
  Timer? _frequencyTimer;
  Timer? _snoozeTimer;
  Timer? _notificationResponseTimer;
  Timer? _workingHoursTimer;
  Duration _remainingFrequency = const Duration(hours: 1);
  DateTime _lastInteraction = DateTime.now();
  bool _bannerActive = false;
  bool _popupActive = false;
  bool _wasWithinWorkingHours = true;
  int _snoozeCount = 0;
  bool _smartBreakNotificationEnable = false;
  bool _smartIdleTriggered = false;
  bool _startAtLoginEnabled = true;
  bool _deviceUnlocked = true;

  Future<void> _playBreakSound() async {
    await _foregroundChannel.invokeMethod('playSound', {
      'sound': _selectedBreakSound,
      'volume': _breaksEnableoundVolume,
    });
  }

  final List<String> _tabs = [
    'General',
    'Working Hours',
    'Customization',
    'System',
  ];

  final Map<String, Map<String, String>> _daySchedules = {
    'Monday': {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
    'Tuesday': {'startH': '09', 'startM': '00', 'endH': '17', 'endM': '00'},
    'Wednesday': {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
    'Thursday': {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
    'Friday': {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
    'Saturday': {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
    'Sunday': {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
  };

  bool _workingHoursEnable = false;

  Color _themePrimaryColor = const Color(0xFF14649C);
  Color _themeTextColor = Colors.white;

  String _selectedBreakSound = 'Soft Ping';
  double _breaksEnableoundVolume = 30.0;

  double _backdropOpacity = 75.0;

  @override
  void initState() {
    super.initState();
    _foregroundChannel.setMethodCallHandler((call) async {
      if (call.method == 'deviceUnlockState' &&
          mounted &&
          call.arguments is bool) {
        final wasUnlocked = _deviceUnlocked;
        setState(() {
          _deviceUnlocked = call.arguments as bool;
        });
        if (!wasUnlocked && _deviceUnlocked && _startAtLoginEnabled) {
          _remainingFrequency = _breakFrequency;
          _lastInteraction = DateTime.now();
          _frequencyTimer?.cancel();
          _startFrequencyTimer();
        } else if (wasUnlocked && !_deviceUnlocked && _startAtLoginEnabled) {
          _notificationResponseTimer?.cancel();
          _removeNotification();
          _bannerActive = false;
          _remainingFrequency = _breakFrequency;
          _frequencyTimer?.cancel();
        }
        return;
      }
      if (call.method == 'showBreakPrompt' && mounted && _breaksEnable) {
        _showBreakPrompt();
      }
      if (call.method == 'overlayAction' && mounted) {
        final action = call.arguments is String
            ? call.arguments as String
            : null;
        if (action == 'start') {
          _playBreakSound();
          _openBreakPopup();
        } else if (action == 'snooze' && _canSnooze) {
          _notificationResponseTimer?.cancel();
          _bannerActive = false;
          _snoozeCount++;
          _frequencyTimer?.cancel();
          _snoozeTimer?.cancel();
          _snoozeTimer = Timer(
            _snoozeLength > Duration.zero
                ? _snoozeLength
                : const Duration(seconds: 1),
            () {
              if (mounted) {
                _showBreakPrompt();
              }
            },
          );
        } else if (action == 'skip' && _skipBreaksEnable) {
          _notificationResponseTimer?.cancel();
          _bannerActive = false;
          _snoozeCount = 0;
          _resetFrequencyTimer();
        } else if (action == 'cancel' || action == 'completed') {
          _playBreakSound();
          _bannerActive = false;
          _popupActive = false;
          _snoozeCount = 0;
          _resetFrequencyTimer();
        }
      }
    });
    _titleController.text = _title;
    _messageController.text = _message;
    _remainingFrequency = _breakFrequency;
    _lastInteraction = DateTime.now();
    _tabPageController = PageController(
      initialPage: _selectedIndex,
      keepPage: true,
      viewportFraction: 1,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _wasWithinWorkingHours = _isWithinWorkingHours();
      _startFrequencyTimer();
      _startWorkingHoursTimer();
      _ensureOverlayPermission();
      _foregroundChannel.invokeMethod('getStartAtLogin').then((value) {
        if (!mounted || value is! bool) {
          return;
        }
        setState(() => _startAtLoginEnabled = value);
        _foregroundChannel.invokeMethod('isDeviceUnlocked').then((unlocked) {
          if (mounted && unlocked is bool) {
            setState(() => _deviceUnlocked = unlocked);
            if (_deviceUnlocked && _startAtLoginEnabled) {
              _remainingFrequency = _breakFrequency;
              _lastInteraction = DateTime.now();
              _frequencyTimer?.cancel();
              _startFrequencyTimer();
            }
          }
        });
      });
    });
  }

  @override
  void dispose() {
    _frequencyTimer?.cancel();
    _snoozeTimer?.cancel();
    _notificationResponseTimer?.cancel();
    _workingHoursTimer?.cancel();
    _tabPageController.dispose();
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _recordInteraction() {
    _lastInteraction = DateTime.now();
    _smartIdleTriggered = false;
  }

  bool _isWithinWorkingHours() {
    if (!_workingHoursEnable) {
      return true;
    }

    const dayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final now = DateTime.now();
    final dayName = dayNames[now.weekday - 1];
    if (!(_switchStates[dayName] ?? false)) {
      return false;
    }

    final schedule = _daySchedules[dayName]!;
    final startHour = int.parse(schedule['startH']!);
    final startMinute = int.parse(schedule['startM']!);
    final endHour = int.parse(schedule['endH']!);
    final endMinute = int.parse(schedule['endM']!);
    final start = startHour * 60 + startMinute;
    final end = endHour * 60 + endMinute;
    final currentSeconds = now.hour * 3600 + now.minute * 60 + now.second;
    final startSeconds = start * 60;
    final endSeconds = end * 60;

    if (startSeconds <= endSeconds) {
      return currentSeconds >= startSeconds && currentSeconds < endSeconds;
    }
    return currentSeconds >= startSeconds || currentSeconds < endSeconds;
  }

  void _startWorkingHoursTimer() {
    _workingHoursTimer?.cancel();
    _wasWithinWorkingHours = _isWithinWorkingHours();
    _workingHoursTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }

      final isWithinWorkingHours = _isWithinWorkingHours();
      if (isWithinWorkingHours != _wasWithinWorkingHours) {
        _wasWithinWorkingHours = isWithinWorkingHours;
        if (isWithinWorkingHours) {
          _remainingFrequency = _breakFrequency;
          _startFrequencyTimer();
        } else {
          _notificationResponseTimer?.cancel();
          _removeNotification();
          _bannerActive = false;
          _popupActive = false;
          _foregroundChannel.invokeMethod('hidePopup');
          _frequencyTimer?.cancel();
        }
        return;
      }

      if ((_bannerActive || _popupActive) && !isWithinWorkingHours) {
        _notificationResponseTimer?.cancel();
        _removeNotification();
        _bannerActive = false;
        _popupActive = false;
        _foregroundChannel.invokeMethod('hidePopup');
        _resetFrequencyTimer();
      }
    });
  }

  void _resetFrequencyTimer() {
    _frequencyTimer?.cancel();
    _remainingFrequency = _breakFrequency;
    _startFrequencyTimer();
  }

  void _startFrequencyTimer() {
    _frequencyTimer?.cancel();
    if (!_breaksEnable || _breakFrequency <= Duration.zero) {
      return;
    }

    _remainingFrequency = _breakFrequency;
    _frequencyTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _bannerActive) {
        return;
      }
      if (_startAtLoginEnabled && !_deviceUnlocked) {
        return;
      }
      if (!_isWithinWorkingHours()) {
        return;
      }

      final idleDuration = DateTime.now().difference(_lastInteraction);
      if (_smartBreaksEnable && idleDuration >= _minimumIdleTime) {
        _remainingFrequency = _breakFrequency;
        if (_smartBreakNotificationEnable && !_smartIdleTriggered) {
          _smartIdleTriggered = true;
          if (_isWithinWorkingHours()) {
            _showBreakPrompt();
          }
        }
        return;
      }

      if (_remainingFrequency <= const Duration(seconds: 1)) {
        _frequencyTimer?.cancel();
        _remainingFrequency = Duration.zero;
        if (_isWithinWorkingHours()) {
          _showBreakPrompt();
        } else {
          _startFrequencyTimer();
        }
      } else {
        _remainingFrequency -= const Duration(seconds: 1);
      }
    });
  }

  int? get _snoozeLimit {
    if (_limitEnable == 'No limit') {
      return null;
    }
    return int.tryParse(_limitEnable.split(' ').first);
  }

  bool get _canSnooze {
    if (!_snoozeEnable) {
      return false;
    }
    final limit = _snoozeLimit;
    return limit == null || _snoozeCount < limit;
  }

  Future<void> _ensureOverlayPermission() async {
    try {
      final allowed = await _foregroundChannel.invokeMethod<bool>(
        'canDrawOverlays',
      );
      if (allowed == false && mounted) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: const Color(0xFF181818),
            title: const Text(
              'Permission required',
              style: TextStyle(color: Colors.white),
            ),
            content: const Text(
              'Enable “Display over other apps” so Blink can show breaks while another app is open.',
              style: TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text(
                  'Later',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  _foregroundChannel.invokeMethod('openOverlaySettings');
                },
                child: const Text(
                  'Open settings',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        );
      }
    } on PlatformException {
      // The channel is Android-only.
    }
  }

  void _removeNotification() {
    _notificationResponseTimer?.cancel();
    _foregroundChannel.invokeMethod('hideBanner');
  }

  void _openBreakPopup() {
    _removeNotification();
    _bannerActive = false;
    _popupActive = true;
    _snoozeCount = 0;
    _snoozeTimer?.cancel();
    _frequencyTimer?.cancel();
    _foregroundChannel.invokeMethod('showPopup', {
      'seconds': _breakLength.inSeconds > 0 ? _breakLength.inSeconds : 1,
      'title': _titleController.text,
      'message': _messageController.text,
      'primary': _themePrimaryColor.toARGB32(),
      'text': _themeTextColor.toARGB32(),
      'backdrop': _backdropOpacity,
      'allowCancel': _allowEndingBreaksEarlyEnable,
    });
  }

  void _showBreakPrompt() {
    if (!mounted || !_isWithinWorkingHours()) {
      return;
    }
    if (_immediatelyStartBreaksEnable) {
      _openBreakPopup();
    } else {
      _showBreakNotification();
    }
  }

  void _showBreakNotification() {
    if (!mounted || !_isWithinWorkingHours()) {
      return;
    }

    _bannerActive = true;
    _notificationResponseTimer?.cancel();
    _notificationResponseTimer = Timer(const Duration(minutes: 1), () {
      if (mounted && _bannerActive && _isWithinWorkingHours()) {
        _openBreakPopup();
      }
    });
    _foregroundChannel.invokeMethod('showBanner', {
      'title': 'Start your break when ready...',
      'primary': _themePrimaryColor.toARGB32(),
      'text': _themeTextColor.toARGB32(),
      'showSnooze': _canSnooze,
      'showSkip': _skipBreaksEnable,
    });
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  Widget _buildWheelPicker({
    required int itemCount,
    required FixedExtentScrollController scrollController,
    required ValueChanged<int> onSelectedItemChanged,
  }) {
    return Expanded(
      child: CupertinoPicker(
        itemExtent: 38,
        magnification: 1.12,
        useMagnifier: true,
        squeeze: 1.15,
        looping: true,
        scrollController: scrollController,
        selectionOverlay: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        onSelectedItemChanged: onSelectedItemChanged,
        children: List.generate(
          itemCount,
          (index) => Center(
            child: Text(
              _twoDigits(index),
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
          ),
        ),
      ),
    );
  }

  Future<TimeOfDay?> _showTimeWheelPicker({required TimeOfDay initialTime}) {
    var hour = initialTime.hour;
    var minute = initialTime.minute;
    final hourController = FixedExtentScrollController(
      initialItem: initialTime.hour,
    );
    final minuteController = FixedExtentScrollController(
      initialItem: initialTime.minute,
    );

    return showDialog<TimeOfDay>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final dialogWidth = (MediaQuery.sizeOf(context).width - 48).clamp(
              0.0,
              360.0,
            );

            return Dialog(
              backgroundColor: const Color(0xFF181818),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: SizedBox(
                width: dialogWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
                      child: Text(
                        'Choose Time',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 190,
                      child: Row(
                        children: [
                          _buildWheelPicker(
                            itemCount: 24,
                            scrollController: hourController,
                            onSelectedItemChanged: (value) {
                              setDialogState(() => hour = value);
                            },
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              ':',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 20,
                              ),
                            ),
                          ),
                          _buildWheelPicker(
                            itemCount: 60,
                            scrollController: minuteController,
                            onSelectedItemChanged: (value) {
                              setDialogState(() => minute = value);
                            },
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFF333333)),
                    SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          ),
                          const VerticalDivider(
                            width: 1,
                            color: Color(0xFF333333),
                          ),
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(
                                dialogContext,
                                TimeOfDay(hour: hour, minute: minute),
                              ),
                              child: const Text(
                                'OK',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      hourController.dispose();
      minuteController.dispose();
    });
  }

  Widget _buildDurationText(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    return RichText(
      text: TextSpan(
        style: const TextStyle(color: Colors.white, fontSize: 13),
        children: [
          TextSpan(text: _twoDigits(hours)),
          const TextSpan(
            text: ' h  :  ',
            style: TextStyle(color: Colors.grey),
          ),
          TextSpan(text: _twoDigits(minutes)),
          const TextSpan(
            text: ' m  :  ',
            style: TextStyle(color: Colors.grey),
          ),
          TextSpan(text: _twoDigits(seconds)),
          const TextSpan(
            text: ' s',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Future<Duration?> _showDurationPicker({
    required String title,
    required Duration initialValue,
  }) {
    int hours = initialValue.inHours;
    int minutes = initialValue.inMinutes.remainder(60);
    int seconds = initialValue.inSeconds.remainder(60);
    final hourController = FixedExtentScrollController(initialItem: hours);
    final minuteController = FixedExtentScrollController(initialItem: minutes);
    final secondController = FixedExtentScrollController(initialItem: seconds);

    return showDialog<Duration>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final dialogWidth = (MediaQuery.sizeOf(context).width - 48).clamp(
              0.0,
              360.0,
            );

            return Dialog(
              backgroundColor: const Color(0xFF181818),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: SizedBox(
                width: dialogWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Hours',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Minutes',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Seconds',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 190,
                      child: Row(
                        children: [
                          _buildWheelPicker(
                            itemCount: 25,
                            scrollController: hourController,
                            onSelectedItemChanged: (value) {
                              setDialogState(() => hours = value);
                            },
                          ),
                          _buildWheelPicker(
                            itemCount: 60,
                            scrollController: minuteController,
                            onSelectedItemChanged: (value) {
                              setDialogState(() => minutes = value);
                            },
                          ),
                          _buildWheelPicker(
                            itemCount: 60,
                            scrollController: secondController,
                            onSelectedItemChanged: (value) {
                              setDialogState(() => seconds = value);
                            },
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFF333333)),
                    SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          ),
                          const VerticalDivider(
                            width: 1,
                            color: Color(0xFF333333),
                          ),
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(
                                dialogContext,
                                Duration(
                                  hours: hours,
                                  minutes: minutes,
                                  seconds: seconds,
                                ),
                              ),
                              child: const Text(
                                'OK',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      hourController.dispose();
      minuteController.dispose();
      secondController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _recordInteraction(),
      onPointerMove: (_) => _recordInteraction(),
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(
            widget.title,
            style: TextStyle(
              color: Colors.orange,
              fontWeight: FontWeight.bold,
              fontSize: 30,
            ),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(15.0),
            child: Column(
              children: [
                Container(
                  height: 54,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF262626),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 430;
                      final spacing = isNarrow ? 4.0 : 10.0;
                      final selectedFontSize = isNarrow ? 11.5 : 14.0;
                      final neighborFontSize = isNarrow ? 9.0 : 10.5;

                      return Row(
                        children: List.generate(_tabs.length, (index) {
                          final bool isSelected = _selectedIndex == index;

                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: index < _tabs.length - 1 ? spacing : 0,
                              ),
                              child: InkWell(
                                onTap: () {
                                  _tabPageController.animateToPage(
                                    index,
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                  );
                                },
                                child: Container(
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFF2F2F2F)
                                        : const Color(0xFF262626),
                                    border: isSelected
                                        ? Border.all(
                                            color: Colors.grey,
                                            width: 1,
                                          )
                                        : null,
                                    borderRadius: isSelected
                                        ? BorderRadius.circular(15)
                                        : null,
                                  ),
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      child: AnimatedDefaultTextStyle(
                                        duration: const Duration(
                                          milliseconds: 180,
                                        ),
                                        curve: Curves.easeInOut,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.grey,
                                          fontSize: isSelected
                                              ? selectedFontSize
                                              : neighborFontSize,
                                          height: 1.1,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                        child: Text(
                                          _tabs[index],
                                          maxLines: 2,
                                          overflow: TextOverflow.visible,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: PageView(
                    controller: _tabPageController,
                    pageSnapping: true,
                    physics: const PageScrollPhysics(
                      parent: ClampingScrollPhysics(),
                    ),
                    onPageChanged: (index) {
                      setState(() {
                        _selectedIndex = index;
                      });
                    },
                    children: [
                      SingleChildScrollView(child: _buildGeneralTab()),
                      SingleChildScrollView(child: _buildWorkingHoursTab()),
                      SingleChildScrollView(child: _buildCustomizationTab()),
                      SingleChildScrollView(child: _buildSystemTab()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGeneralTab() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF2E2E2E), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () {
                      if (_breaksEnable) {
                        _showBreakPrompt();
                      }
                    },
                    child: const Text(
                      'Breaks',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 24,
                    child: Switch(
                      value: _breaksEnable,
                      onChanged: (val) {
                        setState(() {
                          _breaksEnable = val;
                          if (val) {
                            _resetFrequencyTimer();
                          } else {
                            _frequencyTimer?.cancel();
                            _removeNotification();
                            _bannerActive = false;
                          }
                        });
                      },
                      activeThumbColor: const Color(0xFF141414),
                      activeTrackColor: Colors.white,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: const Color(0xFF262626),
                      trackOutlineColor: WidgetStateProperty.all(
                        Colors.transparent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Type',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Popup break',
                          style: TextStyle(
                            color: _breaksEnable == true
                                ? Colors.white
                                : Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Frequency',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: _breaksEnable
                              ? () async {
                                  final picked = await _showDurationPicker(
                                    title: 'Break frequency',
                                    initialValue: _breakFrequency,
                                  );
                                  if (picked != null) {
                                    setState(() => _breakFrequency = picked);
                                    _resetFrequencyTimer();
                                  }
                                }
                              : null,
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1F1F1F),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: _breaksEnable == true
                                    ? const Color(0xFF555555)
                                    : const Color(0xFF333333),
                              ),
                            ),
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Opacity(
                                opacity: _breaksEnable ? 1 : 0.7,
                                child: _buildDurationText(_breakFrequency),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Length',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: _breaksEnable
                              ? () async {
                                  final picked = await _showDurationPicker(
                                    title: 'Break length',
                                    initialValue: _breakLength,
                                  );
                                  if (picked != null) {
                                    setState(() => _breakLength = picked);
                                  }
                                }
                              : null,
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1F1F1F),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: _breaksEnable
                                    ? const Color(0xFF555555)
                                    : const Color(0xFF333333),
                              ),
                            ),
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Opacity(
                                opacity: _breaksEnable ? 1 : 0.7,
                                child: _buildDurationText(_breakLength),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              const Text(
                'Title',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                maxLines: 1,
                style: TextStyle(
                  color: _breaksEnable == true ? Colors.white : Colors.white70,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFF1F1F1F),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(
                      color: _breaksEnable == true
                          ? const Color(0xFF555555)
                          : const Color(0xFF333333),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Colors.white54),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              const Text(
                'Message',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _messageController,
                maxLines: 3,
                style: TextStyle(
                  color: _breaksEnable == true ? Colors.white : Colors.white70,
                  fontSize: 13,
                  height: 1.4,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFF1F1F1F),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(
                      color: _breaksEnable == true
                          ? const Color(0xFF555555)
                          : const Color(0xFF333333),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Colors.white54),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF2E2E2E), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Smart Breaks',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(
                    height: 24,
                    child: Switch(
                      value: _smartBreaksEnable,
                      onChanged: (val) {
                        setState(() {
                          _smartBreaksEnable = val;
                          if (!val) {
                            _smartBreakNotificationEnable = false;
                            _smartIdleTriggered = false;
                          }
                          _recordInteraction();
                        });
                      },
                      activeThumbColor: const Color(0xFF141414),
                      activeTrackColor: Colors.white,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: const Color(0xFF262626),
                      trackOutlineColor: WidgetStateProperty.all(
                        Colors.transparent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              const Text(
                'Automatically detect natural breaks and reset the Blink.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 16),

              const Text(
                'Minimum idle time',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),

              InkWell(
                onTap: _smartBreaksEnable
                    ? () async {
                        final picked = await _showDurationPicker(
                          title: 'Minimum idle time',
                          initialValue: _minimumIdleTime,
                        );
                        if (picked != null) {
                          setState(() => _minimumIdleTime = picked);
                        }
                      }
                    : null,
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F1F1F),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _smartBreaksEnable
                          ? const Color(0xFF555555)
                          : const Color(0xFF333333),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: _smartBreaksEnable ? 1 : 0.7,
                        child: _buildDurationText(_minimumIdleTime),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  SizedBox(
                    height: 24,
                    child: Switch(
                      value: _smartBreakNotificationEnable,
                      onChanged: (val) {
                        setState(() {
                          _smartBreakNotificationEnable = _smartBreaksEnable
                              ? val
                              : false;
                        });
                      },
                      activeThumbColor: _smartBreaksEnable == true
                          ? const Color(0xFF141414)
                          : Colors.grey[700]!,
                      activeTrackColor: _smartBreaksEnable == true
                          ? Colors.white
                          : Colors.grey[500]!,
                      inactiveThumbColor: _smartBreaksEnable == true
                          ? const Color(0xFF141414)
                          : Colors.grey[700]!,
                      inactiveTrackColor: _smartBreaksEnable == true
                          ? Colors.white
                          : Colors.grey[500]!,
                      trackOutlineColor: WidgetStateProperty.all(
                        Colors.transparent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Show notification when break automatically detected',
                      style: TextStyle(
                        color: _smartBreaksEnable == true
                            ? Colors.white
                            : Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF2E2E2E), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Snooze',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(
                    height: 24,
                    child: Switch(
                      value: _snoozeEnable,
                      onChanged: _immediatelyStartBreaksEnable == false
                          ? (val) {
                              setState(() {
                                _snoozeEnable = val;
                              });
                              if (_bannerActive) {
                                _showBreakNotification();
                              }
                            }
                          : null,
                      activeThumbColor: const Color(0xFF141414),
                      activeTrackColor: Colors.white,
                      inactiveThumbColor: _immediatelyStartBreaksEnable == false
                          ? Colors.white
                          : const Color(0xFF555555),
                      inactiveTrackColor: const Color(0xFF262626),
                      trackOutlineColor: WidgetStateProperty.all(
                        Colors.transparent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              const Text(
                'Snoozing allows you to postpone breaks when busy.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 16),

              LayoutBuilder(
                builder: (context, constraints) {
                  final lengthField = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Length',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: _snoozeEnable
                            ? () async {
                                final picked = await _showDurationPicker(
                                  title: 'Snooze length',
                                  initialValue: _snoozeLength,
                                );
                                if (picked != null) {
                                  setState(() => _snoozeLength = picked);
                                }
                              }
                            : null,
                        child: Container(
                          height: 40,
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1F1F1F),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: _snoozeEnable
                                  ? const Color(0xFF555555)
                                  : const Color(0xFF333333),
                            ),
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Opacity(
                                opacity: _snoozeEnable ? 1 : 0.7,
                                child: _buildDurationText(_snoozeLength),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );

                  final limitField = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Limit',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 40,
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F1F1F),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: _snoozeEnable
                                ? const Color(0xFF555555)
                                : const Color(0xFF333333),
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _limitEnable,
                            isExpanded: true,
                            dropdownColor: const Color(0xFF262626),
                            icon: const Icon(
                              Icons.keyboard_arrow_down,
                              color: Colors.white70,
                              size: 18,
                            ),
                            style: TextStyle(
                              color: _snoozeEnable ? Colors.white : Colors.grey,
                              fontSize: 13,
                            ),
                            items:
                                const [
                                      'No limit',
                                      '1 time',
                                      '2 times',
                                      '3 times',
                                      '5 times',
                                    ]
                                    .map(
                                      (limit) => DropdownMenuItem(
                                        value: limit,
                                        child: Text(
                                          limit,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged: _snoozeEnable
                                ? (val) {
                                    setState(() {
                                      _limitEnable = val!;
                                      _snoozeCount = 0;
                                    });
                                    if (_bannerActive) {
                                      _showBreakNotification();
                                    }
                                  }
                                : null,
                          ),
                        ),
                      ),
                    ],
                  );

                  if (constraints.maxWidth < 360) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        lengthField,
                        const SizedBox(height: 16),
                        limitField,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: lengthField),
                      const SizedBox(width: 16),
                      Expanded(child: limitField),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF2E2E2E), width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Skip',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Allow skipping breaks entirely without rescheduling them.',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                height: 24,
                child: Switch(
                  value: _skipBreaksEnable,
                  onChanged: _immediatelyStartBreaksEnable == false
                      ? (bool newValue) {
                          setState(() {
                            _skipBreaksEnable = newValue;
                          });
                        }
                      : null,
                  activeThumbColor: const Color(0xFF141414),
                  activeTrackColor: Colors.white,
                  inactiveThumbColor: _immediatelyStartBreaksEnable == false
                      ? Colors.white
                      : const Color(0xFF555555),
                  inactiveTrackColor: const Color(0xFF262626),
                  trackOutlineColor: WidgetStateProperty.all(
                    Colors.transparent,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF2E2E2E), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Advanced',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  SizedBox(
                    height: 24,
                    child: Switch(
                      value: _immediatelyStartBreaksEnable,
                      onChanged: (bool newValue) {
                        setState(() {
                          _immediatelyStartBreaksEnable = newValue;
                          if (newValue) {
                            _snoozeEnable = false;
                            _skipBreaksEnable = false;
                          }
                        });
                      },
                      activeThumbColor: const Color(0xFF141414),
                      activeTrackColor: Colors.white,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: const Color(0xFF262626),
                      trackOutlineColor: WidgetStateProperty.all(
                        Colors.transparent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Immediately start breaks',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  SizedBox(
                    height: 24,
                    child: Switch(
                      value: _allowEndingBreaksEarlyEnable,
                      onChanged: (bool newValue) {
                        setState(() {
                          _allowEndingBreaksEarlyEnable = newValue;
                        });
                      },
                      activeThumbColor: const Color(0xFF141414),
                      activeTrackColor: Colors.white,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: const Color(0xFF262626),
                      trackOutlineColor: WidgetStateProperty.all(
                        Colors.transparent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Allow ending break early',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWorkingHoursTab() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF2E2E2E), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Working Hours',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(
                    height: 24,
                    child: Switch(
                      value: _workingHoursEnable,
                      onChanged: (bool newValue) {
                        setState(() {
                          _workingHoursEnable = newValue;
                        });
                        _resetFrequencyTimer();
                      },
                      activeThumbColor: const Color(0xFF141414),
                      activeTrackColor: Colors.white,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: const Color(0xFF262626),
                      trackOutlineColor: WidgetStateProperty.all(
                        Colors.transparent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              const Text(
                'Only show breaks during your configured work schedule.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 18),

              ...[
                'Monday',
                'Tuesday',
                'Wednesday',
                'Thursday',
                'Friday',
                'Saturday',
                'Sunday',
              ].map((day) {
                final bool isDayEnabled = _switchStates[day] ?? false;
                final schedule = _daySchedules[day]!;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 145,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              height: 24,
                              child: Switch(
                                value: isDayEnabled,
                                onChanged: (bool newValue) {
                                  setState(() {
                                    _switchStates[day] = newValue;
                                  });
                                  _resetFrequencyTimer();
                                },
                                activeThumbColor: _workingHoursEnable == true
                                    ? const Color(0xFF141414)
                                    : Colors.grey[800]!,
                                activeTrackColor: _workingHoursEnable == true
                                    ? Colors.white
                                    : Colors.grey[500]!,
                                inactiveThumbColor: _workingHoursEnable == true
                                    ? Colors.white
                                    : Colors.grey[600]!,
                                inactiveTrackColor: const Color(0xFF262626),
                                trackOutlineColor: WidgetStateProperty.all(
                                  Colors.transparent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              day,
                              style: TextStyle(
                                color: _workingHoursEnable == true
                                    ? Colors.white
                                    : Colors.grey,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (isDayEnabled)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: () async {
                                final picked = await _showTimeWheelPicker(
                                  initialTime: TimeOfDay(
                                    hour: int.parse(schedule['startH']!),
                                    minute: int.parse(schedule['startM']!),
                                  ),
                                );
                                if (picked != null) {
                                  setState(() {
                                    _daySchedules[day]!['startH'] = picked.hour
                                        .toString()
                                        .padLeft(2, '0');
                                    _daySchedules[day]!['startM'] = picked
                                        .minute
                                        .toString()
                                        .padLeft(2, '0');
                                  });
                                  _wasWithinWorkingHours =
                                      _isWithinWorkingHours();
                                  _resetFrequencyTimer();
                                }
                              },
                              child: Container(
                                height: 36,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1F1F1F),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: _workingHoursEnable == true
                                        ? Colors.grey.shade800
                                        : const Color(0xFF333333),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: RichText(
                                  text: TextSpan(
                                    style: TextStyle(
                                      color: _workingHoursEnable == true
                                          ? Colors.white
                                          : Colors.grey,
                                      fontSize: 13,
                                    ),
                                    children: [
                                      TextSpan(text: schedule['startH']),
                                      const TextSpan(
                                        text: ' h : ',
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                      TextSpan(text: schedule['startM']),
                                      const TextSpan(
                                        text: ' m',
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                'to',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 13,
                                ),
                              ),
                            ),

                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: () async {
                                final picked = await _showTimeWheelPicker(
                                  initialTime: TimeOfDay(
                                    hour: int.parse(schedule['endH']!),
                                    minute: int.parse(schedule['endM']!),
                                  ),
                                );
                                if (picked != null) {
                                  setState(() {
                                    _daySchedules[day]!['endH'] = picked.hour
                                        .toString()
                                        .padLeft(2, '0');
                                    _daySchedules[day]!['endM'] = picked.minute
                                        .toString()
                                        .padLeft(2, '0');
                                  });
                                  _wasWithinWorkingHours =
                                      _isWithinWorkingHours();
                                  _resetFrequencyTimer();
                                }
                              },
                              child: Container(
                                height: 36,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1F1F1F),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: _workingHoursEnable == true
                                        ? Colors.grey.shade800
                                        : const Color(0xFF333333),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: RichText(
                                  text: TextSpan(
                                    style: TextStyle(
                                      color: _workingHoursEnable == true
                                          ? Colors.white
                                          : Colors.grey,
                                      fontSize: 13,
                                    ),
                                    children: [
                                      TextSpan(text: schedule['endH']),
                                      const TextSpan(
                                        text: ' h : ',
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                      TextSpan(text: schedule['endM']),
                                      const TextSpan(
                                        text: ' m',
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 8),

                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: () {},
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(
                                  Icons.add,
                                  color: Colors.white70,
                                  size: 18,
                                ),
                              ),
                            ),

                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: () {
                                final List<String> allDays = [
                                  'Monday',
                                  'Tuesday',
                                  'Wednesday',
                                  'Thursday',
                                  'Friday',
                                  'Saturday',
                                  'Sunday',
                                ];
                                final Set<String> selectedDays = {};

                                showDialog(
                                  context: context,
                                  builder: (dialogContext) {
                                    return StatefulBuilder(
                                      builder: (context, setDialogState) {
                                        return Dialog(
                                          backgroundColor: const Color(
                                            0xFF181818,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            side: const BorderSide(
                                              color: Color(0xFF2E2E2E),
                                              width: 1,
                                            ),
                                          ),
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 240,
                                            ),
                                            child: Padding(
                                              padding: const EdgeInsets.all(16),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  const Text(
                                                    'Copy ranges to:',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 12),

                                                  ...allDays.map((targetDay) {
                                                    final bool isSourceDay =
                                                        targetDay == day;
                                                    final bool isChecked =
                                                        isSourceDay ||
                                                        selectedDays.contains(
                                                          targetDay,
                                                        );
                                                    return InkWell(
                                                      onTap: isSourceDay
                                                          ? null
                                                          : () {
                                                              setDialogState(() {
                                                                if (selectedDays
                                                                    .contains(
                                                                      targetDay,
                                                                    )) {
                                                                  selectedDays
                                                                      .remove(
                                                                        targetDay,
                                                                      );
                                                                } else {
                                                                  selectedDays
                                                                      .add(
                                                                        targetDay,
                                                                      );
                                                                }
                                                              });
                                                            },
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              vertical: 5,
                                                            ),
                                                        child: Row(
                                                          children: [
                                                            Container(
                                                              width: 18,
                                                              height: 18,
                                                              decoration: BoxDecoration(
                                                                color:
                                                                    isSourceDay
                                                                    ? Colors
                                                                          .grey
                                                                          .shade600
                                                                    : (isChecked
                                                                          ? Colors.white
                                                                          : Colors.transparent),
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      4,
                                                                    ),
                                                                border: Border.all(
                                                                  color:
                                                                      isSourceDay
                                                                      ? Colors
                                                                            .grey
                                                                            .shade600
                                                                      : (isChecked
                                                                            ? Colors.white
                                                                            : const Color(
                                                                                0xFF444444,
                                                                              )),
                                                                  width: 1.5,
                                                                ),
                                                              ),
                                                              child: isChecked
                                                                  ? const Icon(
                                                                      Icons
                                                                          .check,
                                                                      size: 13,
                                                                      color: Color(
                                                                        0xFF141414,
                                                                      ),
                                                                    )
                                                                  : null,
                                                            ),
                                                            const SizedBox(
                                                              width: 10,
                                                            ),
                                                            Text(
                                                              targetDay,
                                                              style: TextStyle(
                                                                color:
                                                                    isSourceDay
                                                                    ? Colors
                                                                          .grey
                                                                    : Colors
                                                                          .white,
                                                                fontSize: 14,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    );
                                                  }),
                                                  const SizedBox(height: 14),

                                                  OutlinedButton(
                                                    style: OutlinedButton.styleFrom(
                                                      backgroundColor:
                                                          const Color(
                                                            0xFF1F1F1F,
                                                          ),
                                                      side: const BorderSide(
                                                        color: Color(
                                                          0xFF3A3A3A,
                                                        ),
                                                      ),
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              6,
                                                            ),
                                                      ),
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 18,
                                                            vertical: 10,
                                                          ),
                                                    ),
                                                    onPressed: () {
                                                      setState(() {
                                                        for (final target
                                                            in selectedDays) {
                                                          _switchStates[target] =
                                                              true;
                                                          _daySchedules[target] = {
                                                            'startH':
                                                                schedule['startH']!,
                                                            'startM':
                                                                schedule['startM']!,
                                                            'endH':
                                                                schedule['endH']!,
                                                            'endM':
                                                                schedule['endM']!,
                                                          };
                                                        }
                                                      });
                                                      _wasWithinWorkingHours =
                                                          _isWithinWorkingHours();
                                                      _resetFrequencyTimer();
                                                      Navigator.pop(
                                                        dialogContext,
                                                      );
                                                    },
                                                    child: const Text(
                                                      'Apply',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                );
                              },
                              child: Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(
                                  Icons.copy_outlined,
                                  color: _workingHoursEnable == true
                                      ? Colors.white
                                      : Colors.grey[600]!,
                                  size: 17,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCustomizationTab() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _themePrimaryColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _themeTextColor.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Theme',
                style: TextStyle(
                  color: _themeTextColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Primary color',
                          style: TextStyle(
                            color: _themeTextColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () {
                            final List<Color> palette = [
                              const Color(0xFF14649C),
                              const Color(0xFF141414),
                              const Color(0xFF1E3A8A),
                              const Color(0xFF065F46),
                              const Color(0xFF7F1D1D),
                              const Color(0xFF581C87),
                              const Color(0xFFB45309),
                              const Color(0xFFE5E7EB),
                            ];
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                backgroundColor: const Color(0xFF1A1A1A),
                                title: const Text(
                                  'Select Primary Color',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                  ),
                                ),
                                content: Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: palette
                                      .map(
                                        (color) => InkWell(
                                          onTap: () {
                                            setState(
                                              () => _themePrimaryColor = color,
                                            );
                                            Navigator.pop(ctx);
                                          },
                                          child: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: color,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: Colors.white54,
                                              ),
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            );
                          },
                          child: Container(
                            width: 60,
                            height: 36,
                            decoration: BoxDecoration(
                              color: _themePrimaryColor,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: _themeTextColor.withValues(alpha: 0.35),
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Text color',
                          style: TextStyle(
                            color: _themeTextColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () {
                            final List<Color> textPalette = [
                              Colors.white,
                              const Color(0xFFE5E7EB),
                              const Color(0xFFFDE047),
                              const Color(0xFF67E8F9),
                              const Color(0xFF141414),
                              const Color(0xFFB45309),
                            ];
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                backgroundColor: const Color(0xFF1A1A1A),
                                title: const Text(
                                  'Select Text Color',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                  ),
                                ),
                                content: Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: textPalette
                                      .map(
                                        (color) => InkWell(
                                          onTap: () {
                                            setState(
                                              () => _themeTextColor = color,
                                            );
                                            Navigator.pop(ctx);
                                          },
                                          child: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: color,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: Colors.white54,
                                              ),
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            );
                          },
                          child: Container(
                            width: 60,
                            height: 36,
                            decoration: BoxDecoration(
                              color: _themeTextColor,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: _themeTextColor.withValues(alpha: 0.35),
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _themeTextColor,
                  side: BorderSide(
                    color: _themeTextColor.withValues(alpha: 0.35),
                    width: 1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
                onPressed: () {
                  setState(() {
                    _themePrimaryColor = const Color(0xFF14649C);
                    _themeTextColor = Colors.white;
                  });
                },
                child: Text(
                  'Reset',
                  style: TextStyle(
                    color: _themeTextColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF2E2E2E), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Audio',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),

              LayoutBuilder(
                builder: (context, constraints) {
                  final bool isWide = constraints.maxWidth > 550;

                  final Widget breakSoundSection = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Break sound',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1F1F1F),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: const Color(0xFF333333),
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedBreakSound,
                                  isExpanded: true,
                                  dropdownColor: const Color(0xFF262626),
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down,
                                    color: Colors.white70,
                                    size: 18,
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                  items:
                                      [
                                            'Gong',
                                            'Chime',
                                            'Bell',
                                            'Soft Ping',
                                            'None',
                                          ]
                                          .map(
                                            (sound) => DropdownMenuItem(
                                              value: sound,
                                              child: Text(sound),
                                            ),
                                          )
                                          .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _selectedBreakSound = val);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: _selectedBreakSound == 'None'
                                ? null
                                : _playBreakSound,
                            icon: const Icon(
                              Icons.play_arrow_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                            tooltip: 'Preview sound',
                            padding: const EdgeInsets.all(8),
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ],
                  );

                  final Widget volumeSection = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Break sound volume',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 24,
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 1.5,
                            activeTrackColor: Colors.white,
                            inactiveTrackColor: const Color(0xFF333333),
                            thumbColor: Colors.white,
                            overlayColor: Colors.white.withValues(alpha: 0.15),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 11,
                            ),
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6,
                              elevation: 0,
                            ),
                          ),
                          child: Slider(
                            value: _breaksEnableoundVolume,
                            min: 0,
                            max: 100,
                            onChanged: (val) {
                              setState(() => _breaksEnableoundVolume = val);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '0%',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            '${_breaksEnableoundVolume.round()}%',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          const Text(
                            '100%',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );

                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: breakSoundSection),
                        const SizedBox(width: 24),
                        Expanded(child: volumeSection),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      breakSoundSection,
                      const SizedBox(height: 18),
                      volumeSection,
                    ],
                  );
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        Builder(
          builder: (context) {
            final bool isBackdropEnabled = _switchStates['backdrop'] ?? true;

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF141414),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF2E2E2E), width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Backdrop',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(
                        height: 24,
                        child: Switch(
                          value: isBackdropEnabled,
                          onChanged: (bool newValue) {
                            setState(() {
                              _switchStates['backdrop'] = newValue;
                            });
                          },
                          activeThumbColor: const Color(0xFF141414),
                          activeTrackColor: Colors.white,
                          inactiveThumbColor: Colors.white,
                          inactiveTrackColor: const Color(0xFF262626),
                          trackOutlineColor: WidgetStateProperty.all(
                            Colors.transparent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  const Text(
                    'Show a colored overlay behind break windows to limit distractions.',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Opacity',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),

                  SizedBox(
                    height: 24,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 1.5,
                        activeTrackColor: Colors.white,
                        inactiveTrackColor: const Color(0xFF333333),
                        disabledActiveTrackColor: const Color(0xFF6E6E6E),
                        disabledInactiveTrackColor: const Color(0xFF2A2A2A),
                        thumbColor: Colors.white,
                        disabledThumbColor: const Color(0xFF141414),
                        overlayColor: Colors.white.withValues(alpha: 0.15),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 11,
                        ),
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                          disabledThumbRadius: 6,
                          elevation: 0,
                        ),
                      ),
                      child: Slider(
                        value: _backdropOpacity,
                        min: 20,
                        max: 100,
                        onChanged: isBackdropEnabled
                            ? (val) {
                                setState(() => _backdropOpacity = val);
                              }
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '20%',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                      Text(
                        '${_backdropOpacity.round()}%',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                      const Text(
                        '100%',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSystemTab() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF2E2E2E), width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Start at login',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Automatically start Blink when you log into your device.',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                height: 24,
                child: Switch(
                  value: _startAtLoginEnabled,
                  onChanged: (bool newValue) {
                    setState(() {
                      _startAtLoginEnabled = newValue;
                      _switchStates['startAtLogin'] = newValue;
                    });
                    _remainingFrequency = _breakFrequency;
                    _lastInteraction = DateTime.now();
                    _frequencyTimer?.cancel();
                    _startFrequencyTimer();
                    _foregroundChannel.invokeMethod(
                      'setStartAtLogin',
                      newValue,
                    );
                  },
                  activeThumbColor: const Color(0xFF141414),
                  activeTrackColor: Colors.white,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: const Color(0xFF262626),
                  trackOutlineColor: WidgetStateProperty.all(
                    Colors.transparent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
