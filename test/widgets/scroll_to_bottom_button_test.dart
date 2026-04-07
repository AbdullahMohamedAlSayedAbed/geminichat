import 'package:chat_scroll_challenge/widgets/chat/scroll_to_bottom_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('renders only when visible', (WidgetTester tester) async {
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
            body: Stack(
              children: [
                ScrollToBottomButton(
                  animation: const AlwaysStoppedAnimation<double>(1),
                  isVisible: true,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('scroll_to_bottom_button')), findsOneWidget);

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
            body: Stack(
              children: [
                ScrollToBottomButton(
                  animation: const AlwaysStoppedAnimation<double>(1),
                  isVisible: false,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('scroll_to_bottom_button_hidden')),
      findsOneWidget,
    );
  });
}
