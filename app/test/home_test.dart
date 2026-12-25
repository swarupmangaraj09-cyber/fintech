import 'package:flutter_test/flutter_test.dart';
import 'package:fm_app/main.dart';

void main() {
  test('sample month adds up', () {
    final s = sampleSummary();
    expect(s.incomePaise, 12000000);
    expect(s.investedPaise, 1500000);
    expect(s.spentPaise + s.investedPaise + s.leftPaise, s.incomePaise);
    expect(s.overspent, isFalse);
  });

  testWidgets('home shows the big number only for what is left', (tester) async {
    await tester.pumpWidget(const FmApp());
    expect(find.text('Left after spending and investing'), findsOneWidget);
    expect(find.text('Income'), findsOneWidget);
    expect(find.text('Spent'), findsNWidgets(2)); // the row and the tab label
    expect(find.text('Invested'), findsOneWidget);
  });
}
