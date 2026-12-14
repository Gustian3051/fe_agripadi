import 'package:flutter_test/flutter_test.dart';

import 'package:fe_agripadi/main.dart';

void main() {
  testWidgets('AgriPadi app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AgriPadiApp());
    expect(find.text('AgriPadi'), findsOneWidget);
  });
}
