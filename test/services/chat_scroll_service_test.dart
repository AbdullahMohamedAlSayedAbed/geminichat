import 'package:chat_scroll_challenge/services/chat/chat_scroll_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'shows the jump button away from bottom and pauses auto-scroll until returning',
    (tester) async {
      final scrollService = ChatScrollService();
      addTearDown(scrollService.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NotificationListener<UserScrollNotification>(
              onNotification: (notification) {
                scrollService.handleUserScroll(notification, isStreaming: true);
                return false;
              },
              child: ListView.builder(
                controller: scrollService.scrollController,
                itemCount: 40,
                itemExtent: 80,
                itemBuilder: (context, index) => Text('Message $index'),
              ),
            ),
          ),
        ),
      );

      scrollService.scrollController.jumpTo(
        scrollService.scrollController.position.maxScrollExtent,
      );
      await tester.pump();

      expect(scrollService.showScrollToBottom, isFalse);

      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pumpAndSettle();

      expect(scrollService.showScrollToBottom, isTrue);

      final offsetAfterManualScroll = scrollService.scrollController.offset;
      scrollService.scheduleAutoScrollToBottom();
      await tester.pump();

      expect(
        scrollService.scrollController.offset,
        offsetAfterManualScroll,
      );

      await scrollService.scrollToBottom(duration: Duration.zero);
      await tester.pump();

      expect(scrollService.showScrollToBottom, isFalse);
      expect(
        scrollService.scrollController.offset,
        scrollService.scrollController.position.maxScrollExtent,
      );
    },
  );
}
