import 'dart:async';

import 'package:chat_scroll_challenge/models/chat/picked_attachment.dart';
import 'package:chat_scroll_challenge/services/chat/chat_attachment_service.dart';
import 'package:chat_scroll_challenge/services/chat/gemini_chat_service.dart';
import 'package:chat_scroll_challenge/services/chat/gemini_stream_manager.dart';
import 'package:chat_scroll_challenge/services/chat/in_memory_chat_controller.dart';
import 'package:chat_scroll_challenge/viewmodels/chat/chat_view_model.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart' hide InMemoryChatController;
import 'package:flyer_chat_text_stream_message/flyer_chat_text_stream_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ChatViewModel', () {
    test('sends a text message and completes a streamed response', () async {
      final geminiService = FakeGeminiChatService();
      final attachmentService = FakeChatAttachmentService();
      final chatController = InMemoryChatController();
      final streamManager = GeminiStreamManager(
        chatController: chatController,
        chunkAnimationDuration: Duration.zero,
      );

      final viewModel = ChatViewModel(
        geminiChatService: geminiService,
        attachmentService: attachmentService,
        chatController: chatController,
        streamManager: streamManager,
      );
      addTearDown(viewModel.dispose);

      await viewModel.sendTextMessage('  Hello Gemini  ');

      expect(geminiService.lastText, 'Hello Gemini');
      expect(viewModel.state.isStreaming, isTrue);

      final userMessage = chatController.messages.whereType<TextMessage>().first;
      final streamMessage =
          chatController.messages.whereType<TextStreamMessage>().single;

      expect(userMessage.text, 'Hello Gemini');
      expect(streamManager.getState(streamMessage.streamId), isNotNull);

      geminiService.textController.add('Streaming reply');
      await _flushAsync();

      expect(
        streamManager.getState(streamMessage.streamId),
        isA<StreamStateStreaming>(),
      );

      await geminiService.closeTextStream();
      await _flushAsync();

      expect(viewModel.state.isStreaming, isFalse);
      expect(
        chatController.messages.whereType<TextMessage>().last.text,
        'Streaming reply',
      );
    });

    test('stops an active stream and surfaces the stop message', () async {
      final geminiService = FakeGeminiChatService();
      final attachmentService = FakeChatAttachmentService();
      final chatController = InMemoryChatController();
      final streamManager = GeminiStreamManager(
        chatController: chatController,
        chunkAnimationDuration: Duration.zero,
      );

      final viewModel = ChatViewModel(
        geminiChatService: geminiService,
        attachmentService: attachmentService,
        chatController: chatController,
        streamManager: streamManager,
      );
      addTearDown(viewModel.dispose);

      await viewModel.sendTextMessage('Stop this');
      viewModel.stopStreaming();
      await _flushAsync();

      expect(viewModel.state.isStreaming, isFalse);
      expect(
        chatController.messages.whereType<TextMessage>().last.text,
        contains('Stream stopped by user'),
      );
    });
  });
}

class FakeGeminiChatService extends GeminiChatService {
  FakeGeminiChatService() : super(apiKey: 'test-api-key');

  final StreamController<String> textController = StreamController<String>();
  String? lastText;
  PickedAttachment? lastImageAttachment;
  PickedAttachment? lastFileAttachment;

  @override
  Stream<String> sendText(String text) {
    lastText = text;
    return textController.stream;
  }

  @override
  Stream<String> sendImage(PickedAttachment attachment) {
    lastImageAttachment = attachment;
    return const Stream<String>.empty();
  }

  @override
  Stream<String> sendFile(PickedAttachment attachment) {
    lastFileAttachment = attachment;
    return const Stream<String>.empty();
  }

  Future<void> closeTextStream() => textController.close();

  @override
  void dispose() {
    if (!textController.isClosed) {
      textController.close();
    }
  }
}

class FakeChatAttachmentService extends ChatAttachmentService {
  FakeChatAttachmentService({this.imageAttachment, this.fileAttachment});

  final PickedAttachment? imageAttachment;
  final PickedAttachment? fileAttachment;

  @override
  Future<PickedAttachment?> pickImage() async => imageAttachment;

  @override
  Future<PickedAttachment?> pickFile() async => fileAttachment;
}

Future<void> _flushAsync() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}
