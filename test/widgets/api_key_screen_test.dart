import 'package:chat_scroll_challenge/main.dart' show ChatScrollChallenge;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('enables the start button after entering an API key', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ChatScrollChallenge());

    final buttonFinder = find.byType(ElevatedButton);
    expect(tester.widget<ElevatedButton>(buttonFinder).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'demo-key');
    await tester.pump();

    expect(tester.widget<ElevatedButton>(buttonFinder).onPressed, isNotNull);
  });
}
