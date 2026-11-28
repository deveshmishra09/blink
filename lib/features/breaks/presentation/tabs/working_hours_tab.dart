part of '../pages/home_page.dart';

const double _workingHoursDayColumnWidth = 200;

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
                final schedules = _daySchedules[day]!;
                final schedule = schedules.first;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          SizedBox(
                            width: _workingHoursDayColumnWidth,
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
                                    activeThumbColor:
                                        _workingHoursEnable == true
                                        ? const Color(0xFF141414)
                                        : Colors.grey[800]!,
                                    activeTrackColor:
                                        _workingHoursEnable == true
                                        ? Colors.white
                                        : Colors.grey[500]!,
                                    inactiveThumbColor:
                                        _workingHoursEnable == true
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
                                _buildScheduleTimeField(
                                  schedule['startH']!,
                                  schedule['startM']!,
                                  () => _pickScheduleTime(
                                    day,
                                    0,
                                    'startH',
                                    'startM',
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

                                _buildScheduleTimeField(
                                  schedule['endH']!,
                                  schedule['endM']!,
                                  () =>
                                      _pickScheduleTime(day, 0, 'endH', 'endM'),
                                ),

                                const SizedBox(width: 8),

                                InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: () {
                                    _updateState(() {
                                      _daySchedules[day]!.add(
                                        Map<String, String>.of(schedule),
                                      );
                                    });
                                  },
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
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                side: const BorderSide(
                                                  color: Color(0xFF2E2E2E),
                                                  width: 1,
                                                ),
                                              ),
                                              child: ConstrainedBox(
                                                constraints:
                                                    const BoxConstraints(
                                                      maxWidth: 240,
                                                    ),
                                                child: Padding(
                                                  padding: const EdgeInsets.all(
                                                    16,
                                                  ),
                                                  child: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      const Text(
                                                        'Copy this time slot to:',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                        height: 12,
                                                      ),

                                                      ...allDays.map((
                                                        targetDay,
                                                      ) {
                                                        final bool isSourceDay =
                                                            targetDay == day;
                                                        final bool isChecked =
                                                            isSourceDay ||
                                                            selectedDays
                                                                .contains(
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
                                                                          ? Colors.grey.shade600
                                                                          : (isChecked
                                                                                ? Colors.white
                                                                                : const Color(
                                                                                    0xFF444444,
                                                                                  )),
                                                                      width:
                                                                          1.5,
                                                                    ),
                                                                  ),
                                                                  child:
                                                                      isChecked
                                                                      ? const Icon(
                                                                          Icons
                                                                              .check,
                                                                          size:
                                                                              13,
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
                                                                    fontSize:
                                                                        14,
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
                                                      const SizedBox(
                                                        height: 14,
                                                      ),

                                                      OutlinedButton(
                                                        style: OutlinedButton.styleFrom(
                                                          backgroundColor:
                                                              const Color(
                                                                0xFF1F1F1F,
                                                              ),
                                                          side:
                                                              const BorderSide(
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
                                                              _daySchedules[target] = schedules
                                                                  .map(
                                                                    (slot) =>
                                                                        Map<
                                                                          String,
                                                                          String
                                                                        >.of(
                                                                          slot,
                                                                        ),
                                                                  )
                                                                  .toList();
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
                      if (isDayEnabled && schedules.length > 1)
                        const SizedBox(height: 8),
                      if (isDayEnabled)
                        ...schedules
                            .skip(1)
                            .toList()
                            .asMap()
                            .entries
                            .map(
                              (entry) => _buildAdditionalScheduleSlot(
                                day,
                                entry.key + 1,
                                entry.value,
                              ),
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

  Widget _buildAdditionalScheduleSlot(
    String day,
    int index,
    Map<String, String> schedule,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        left: _workingHoursDayColumnWidth + 10,
        bottom: 8,
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 0,
        runSpacing: 8,
        children: [
          _buildScheduleTimeField(
            schedule['startH']!,
            schedule['startM']!,
            () => _pickScheduleTime(day, index, 'startH', 'startM'),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'to',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          _buildScheduleTimeField(
            schedule['endH']!,
            schedule['endM']!,
            () => _pickScheduleTime(day, index, 'endH', 'endM'),
          ),
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () {
              _updateState(() {
                _daySchedules[day]!.removeAt(index);
              });
              _wasWithinWorkingHours = _isWithinWorkingHours();
              _resetFrequencyTimer();
            },
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.close, color: Colors.white70, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleTimeField(
    String hour,
    String minute,
    VoidCallback onTap,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        width: 96,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF1F1F1F),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: _workingHoursEnable
                ? Colors.grey.shade800
                : const Color(0xFF333333),
          ),
        ),
        alignment: Alignment.center,
        child: RichText(
          text: TextSpan(
            style: TextStyle(
              color: _workingHoursEnable ? Colors.white : Colors.grey,
              fontSize: 13,
            ),
            children: [
              TextSpan(text: hour),
              const TextSpan(
                text: ' h : ',
                style: TextStyle(color: Colors.grey),
              ),
              TextSpan(text: minute),
              const TextSpan(
                text: ' m',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickScheduleTime(
    String day,
    int index,
    String hourKey,
    String minuteKey,
  ) async {
    final schedule = _daySchedules[day]![index];
    final picked = await _showTimeWheelPicker(
      initialTime: TimeOfDay(
        hour: int.parse(schedule[hourKey]!),
        minute: int.parse(schedule[minuteKey]!),
      ),
    );
    if (picked == null) {
      return;
    }

    _updateState(() {
      schedule[hourKey] = picked.hour.toString().padLeft(2, '0');
      schedule[minuteKey] = picked.minute.toString().padLeft(2, '0');
    });
    _wasWithinWorkingHours = _isWithinWorkingHours();
    _resetFrequencyTimer();
  }
}
