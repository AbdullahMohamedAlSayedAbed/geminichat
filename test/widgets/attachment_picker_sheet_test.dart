import 'package:chat_scroll_challenge/models/chat/attachment_option.dart';
import 'package:chat_scroll_challenge/widgets/chat/attachment_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('returns the selected attachment option', (
    WidgetTester tester,
  ) async {
    AttachmentOption? selectedOption;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  selectedOption = await AttachmentPickerSheet.show(context);
                },
                child: const Text('Open'),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Upload image'));
    await tester.pumpAndSettle();

    expect(selectedOption, AttachmentOption.image);
  });
}
