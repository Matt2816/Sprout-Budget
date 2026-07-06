import 'package:flutter_test/flutter_test.dart';

import 'package:sprout_mobile/main.dart';

void main() {
  testWidgets('Welcome screen loads', (WidgetTester tester) async {
    await tester.pumpWidget(const SproutApp());
    await tester.pumpAndSettle();

    expect(find.text('How do you want to run Sprout?'), findsOneWidget);
    expect(find.text('Sprout Cloud'), findsOneWidget);
    expect(find.text('Connect to my server'), findsOneWidget);
  });
}
