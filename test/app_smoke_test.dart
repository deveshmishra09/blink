import 'package:blink/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app shell starts', (tester) async {
    app.main();
    await tester.pump();
    expect(find.text('Blink'), findsOneWidget);
  });
}
