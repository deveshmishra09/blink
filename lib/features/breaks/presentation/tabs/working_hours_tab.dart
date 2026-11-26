part of '../pages/home_page.dart';

extension _WorkingHoursTabBuilder on _HomePageState {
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
                        _updateState(() {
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
                                  _updateState(() {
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
                                  _updateState(() {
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
                                  _updateState(() {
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
                                                      _updateState(() {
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
}
