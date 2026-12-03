import 'package:blink/presentation/widgets/time_input.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('D06 segments clamp and wrap like the desktop', () {
    expect(TimeSegments.split(3661), [1, 1, 1]);
    expect(TimeSegments.join([99, 99, 99]), 23 * 3600 + 59 * 60 + 59);
    expect(TimeSegments.step(0, 1, -1), 59 * 60);
    expect(TimeSegments.step(59, 2, 1), 0);
  });

  testWidgets('D06 typing two digits commits and advances', (tester) async {
    var value = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => TimeInput(
              seconds: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byKey(const ValueKey('time-segment-1')), '45');
    await tester.pump();
    expect(value, 45 * 60);
    await tester.enterText(find.byKey(const ValueKey('time-segment-2')), '75');
    await tester.pump();
    expect(value, 45 * 60 + 59, reason: 'seconds clamp to 59');
  });
}
