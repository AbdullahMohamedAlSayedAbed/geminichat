import 'package:chat_scroll_challenge/main.dart' show ChatScrollChallenge;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('navigates to chat screen after entering an API key', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ChatScrollChallenge());

    expect(find.text('Chat Auto-Scroll Challenge'), findsOneWidget);
    expect(find.text('Gemini Chat'), findsNothing);

    await tester.enterText(find.byType(TextField), 'fake-api-key');
    await tester.pump();
    await tester.tap(find.text('Start Chat'));
    await tester.pumpAndSettle();

    expect(find.text('Gemini Chat'), findsOneWidget);
    expect(find.text('Type a message'), findsOneWidget);
  });
}
