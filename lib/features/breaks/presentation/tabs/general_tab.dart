part of '../pages/home_page.dart';

extension _GeneralTabBuilder on _HomePageState {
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
                        _updateState(() {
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
                                    _updateState(
                                      () => _breakFrequency = picked,
                                    );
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
                                    _updateState(() => _breakLength = picked);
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
                        _updateState(() {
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
                          _updateState(() => _minimumIdleTime = picked);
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
                        _updateState(() {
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
                              _updateState(() {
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
                                  _updateState(() => _snoozeLength = picked);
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
                                    _updateState(() {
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
                          _updateState(() {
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
                        _updateState(() {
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
                        _updateState(() {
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
}
