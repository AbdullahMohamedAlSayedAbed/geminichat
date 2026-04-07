import 'package:chat_scroll_challenge/widgets/chat/chat_composer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('sends the drafted message through the callback', (
    WidgetTester tester,
  ) async {
    String? sentText;

    await _pumpComposer(
      tester,
      ChatComposer(
        isStreaming: false,
        canSend: true,
        canAttach: true,
        onSend: (text) async {
          sentText = text;
        },
      ),
    );

    await tester.enterText(find.byType(TextField), 'Hello there');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('composer_send_button')));
    await tester.pump();

    expect(sentText, 'Hello there');
    expect(find.text('Hello there'), findsNothing);
  });

  testWidgets('shows the stop action while streaming', (
    WidgetTester tester,
  ) async {
    var stopTapped = false;

    await _pumpComposer(
      tester,
      ChatComposer(
        isStreaming: true,
        canSend: false,
        canAttach: false,
        onStop: () {
          stopTapped = true;
        },
      ),
    );

    expect(find.byKey(const ValueKey('composer_stop_button')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('composer_stop_button')));
    await tester.pump();

    expect(stopTapped, isTrue);
  });
}

Future<void> _pumpComposer(WidgetTester tester, Widget composer) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ChatTheme>.value(
          value: ChatTheme.fromThemeData(ThemeData()),
        ),
        ChangeNotifierProvider(create: (_) => ComposerHeightNotifier()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Stack(children: [composer]),
        ),
      ),
    ),
  );
  await tester.pump();
}
