part of '../pages/home_page.dart';

extension _CustomizationTabBuilder on _HomePageState {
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
                                            _updateState(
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
                                            _updateState(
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
                  _updateState(() {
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
                                      _updateState(
                                        () => _selectedBreakSound = val,
                                      );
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
                              _updateState(() => _breaksEnableoundVolume = val);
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
                            _updateState(() {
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
                                _updateState(() => _backdropOpacity = val);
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
}
