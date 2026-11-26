import 'package:flutter_test/flutter_test.dart';

import 'package:blink/main.dart';

void main() {
  testWidgets('Blink app loads break settings', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('Blink'), findsOneWidget);
    expect(find.text('Breaks'), findsOneWidget);
    expect(find.text('Frequency'), findsOneWidget);
    expect(find.text('Length'), findsWidgets);
  });
}
