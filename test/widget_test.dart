import 'package:flutter_test/flutter_test.dart';

import 'package:android_flutter_sample/main.dart';

void main() {
  testWidgets('shows bridge demo title', (WidgetTester tester) async {
    await tester.pumpWidget(const AndroidFlutterSampleApp());
    expect(find.text('Kotlin ↔ Flutter 範例'), findsOneWidget);
  });
}
