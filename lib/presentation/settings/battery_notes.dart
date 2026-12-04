/// Manufacturer notes for services stopped by battery managers (FR-BG-20).
String? manufacturerNote(String manufacturer) =>
    switch (manufacturer.toLowerCase()) {
      'xiaomi' || 'redmi' || 'poco' =>
        'On Xiaomi devices, turn on Autostart for Blink in Security, '
            'Permissions.',
      'samsung' =>
        'On Samsung devices, add Blink to Never sleeping apps in Battery, '
            'Background usage limits.',
      'huawei' || 'honor' =>
        'On Huawei devices, set Blink to Manage manually in Battery, '
            'App launch, and allow all three options.',
      'oneplus' || 'oppo' || 'realme' || 'vivo' =>
        'On this device, allow Blink to run in the background in the '
            'battery settings for the app.',
      _ => null,
    };

/// Extreme battery savers pause every app the user has not allowed, and
/// unrestricted battery use does not exempt it; Android offers no way for
/// an app to add itself.
String extremeSaverNote(String manufacturer) =>
    switch (manufacturer.toLowerCase()) {
      'google' =>
        'Extreme Battery Saver pauses Blink unless you add it to Essential '
            'apps in Battery Saver settings.',
      'samsung' =>
        'Maximum power saving pauses Blink unless you add it to the apps '
            'allowed in that mode.',
      'xiaomi' || 'redmi' || 'poco' =>
        'Ultra battery saver pauses Blink unless you add it to the apps '
            'allowed in that mode.',
      _ =>
        'An extreme or ultra battery saver pauses Blink unless you add it '
            'to the apps that mode allows.',
    };
