import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds Blink's own notices to the licence page, next to the package
/// licences Flutter collects: Blink and BreakTimer (GPL-3.0-or-later),
/// Urbanist (OFL 1.1) and the vendored portal_labs code (MIT).
void registerLicenses({AssetBundle? bundle}) {
  final assets = bundle ?? rootBundle;
  LicenseRegistry.addLicense(() async* {
    Future<String> text(String key) => assets.loadString(key);
    yield LicenseEntryWithLineBreaks(const [
      'Blink',
      'BreakTimer',
    ], '${await text('NOTICE')}\n\n${await text('LICENSE')}');
    yield LicenseEntryWithLineBreaks(const [
      'Urbanist',
    ], await text('assets/fonts/OFL.txt'));
    yield LicenseEntryWithLineBreaks(const [
      'portal_labs',
    ], await text('lib/vendor/portal_labs/LICENSE'));
  });
}
