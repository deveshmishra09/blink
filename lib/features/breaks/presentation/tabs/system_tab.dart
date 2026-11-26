part of '../pages/home_page.dart';

extension _SystemTabBuilder on _HomePageState {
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
                    _updateState(() {
                      _startAtLoginEnabled = newValue;
                      _switchStates['startAtLogin'] = newValue;
                    });
                    _remainingFrequency = _breakFrequency;
                    _lastInteraction = DateTime.now();
                    _frequencyTimer?.cancel();
                    _startFrequencyTimer();
                    _platformService.invokeMethod('setStartAtLogin', newValue);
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
