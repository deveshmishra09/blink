import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:blink/main.dart';

void main() {
  testWidgets('Blink app loads break settings', (WidgetTester tester) async {
    const channel = MethodChannel('blink/foreground');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'getStartAtLogin':
              return false;
            case 'canDrawOverlays':
            case 'isDeviceUnlocked':
              return true;
            default:
              return null;
          }
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('BLINK'), findsOneWidget);
    expect(find.text('Breaks'), findsOneWidget);
    expect(find.text('Frequency'), findsOneWidget);
    expect(find.text('Length'), findsWidgets);
  });
}
