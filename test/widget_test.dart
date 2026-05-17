import 'package:flutter_test/flutter_test.dart';

import 'package:android_flutter_sample/main.dart';

void main() {
  testWidgets('shows bridge demo title', (WidgetTester tester) async {
    await tester.pumpWidget(const NativeFlutterSampleApp());
    expect(find.textContaining('↔ Flutter 範例'), findsOneWidget);
  });
}
