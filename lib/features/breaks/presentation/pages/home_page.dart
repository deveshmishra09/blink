import 'dart:async';

import 'package:blink/features/breaks/data/break_platform_service.dart';
import 'package:blink/features/breaks/domain/working_hours_schedule.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

part '../tabs/general_tab.dart';
part '../tabs/working_hours_tab.dart';
part '../tabs/customization_tab.dart';
part '../tabs/system_tab.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.title});

  final String title;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final BreakPlatformService _platformService = BreakPlatformService();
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
    await _platformService.invokeMethod('playSound', {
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

  final Map<String, List<Map<String, String>>> _daySchedules = {
    'Monday': [
      {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
    ],
    'Tuesday': [
      {'startH': '09', 'startM': '00', 'endH': '17', 'endM': '00'},
    ],
    'Wednesday': [
      {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
    ],
    'Thursday': [
      {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
    ],
    'Friday': [
      {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
    ],
    'Saturday': [
      {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
    ],
    'Sunday': [
      {'startH': '18', 'startM': '12', 'endH': '18', 'endM': '30'},
    ],
  };

  bool _workingHoursEnable = false;

  Color _themePrimaryColor = const Color(0xFF14649C);
  Color _themeTextColor = Colors.white;

  String _selectedBreakSound = 'Soft Ping';
  double _breaksEnableoundVolume = 30.0;

  double _backdropOpacity = 75.0;

  void _updateState(VoidCallback update) {
    setState(update);
  }

  @override
  void initState() {
    super.initState();
    _platformService.setMethodCallHandler((call) async {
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
      _platformService.invokeMethod('getStartAtLogin').then((value) {
        if (!mounted || value is! bool) {
          return;
        }
        setState(() => _startAtLoginEnabled = value);
        _platformService.invokeMethod('isDeviceUnlocked').then((unlocked) {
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
    // _titleController.dispose();
    // _messageController.dispose();
    super.dispose();
  }

  void _recordInteraction() {
    _lastInteraction = DateTime.now();
    _smartIdleTriggered = false;
  }

  bool _isWithinWorkingHours() {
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
    return WorkingHoursSchedule.isWithinAny(
      now: now,
      enabled: _workingHoursEnable,
      dayEnabled: _switchStates[dayName] ?? false,
      schedules: _daySchedules[dayName]!,
    );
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
          _platformService.invokeMethod('hidePopup');
          _frequencyTimer?.cancel();
        }
        return;
      }

      if ((_bannerActive || _popupActive) && !isWithinWorkingHours) {
        _notificationResponseTimer?.cancel();
        _removeNotification();
        _bannerActive = false;
        _popupActive = false;
        _platformService.invokeMethod('hidePopup');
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
      final allowed = await _platformService.invokeMethod<bool>(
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
                  _platformService.invokeMethod('openOverlaySettings');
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
    _platformService.invokeMethod('hideBanner');
  }

  void _openBreakPopup() {
    _removeNotification();
    _bannerActive = false;
    _popupActive = true;
    _snoozeCount = 0;
    _snoozeTimer?.cancel();
    _frequencyTimer?.cancel();
    _platformService.invokeMethod('showPopup', {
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
    _platformService.invokeMethod('showBanner', {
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
}
