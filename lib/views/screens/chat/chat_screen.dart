import 'package:flutter/material.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flyer_chat_image_message/flyer_chat_image_message.dart';
import 'package:flyer_chat_text_message/flyer_chat_text_message.dart';
import 'package:flyer_chat_text_stream_message/flyer_chat_text_stream_message.dart';
import 'package:provider/provider.dart';

import '../../../services/chat/chat_attachment_service.dart';
import '../../../services/chat/chat_scroll_service.dart';
import '../../../services/chat/gemini_chat_service.dart';
import '../../../viewmodels/chat/chat_view_model.dart';
import '../../../widgets/chat/attachment_picker_sheet.dart';
import '../../../widgets/chat/chat_composer.dart';
import '../../../widgets/chat/scroll_to_bottom_button.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  static Route<void> route({required String apiKey}) {
    return MaterialPageRoute<void>(
      builder: (_) => ChangeNotifierProvider(
        create: (_) => ChatViewModel(
          geminiChatService: GeminiChatService(apiKey: apiKey),
          attachmentService: ChatAttachmentService(),
          scrollService: ChatScrollService(),
        ),
        child: const ChatScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.read<ChatViewModel>();
    final viewState = context.select((ChatViewModel vm) => vm.state);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Gemini Chat')),
      body: NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          viewModel.handleUserScroll(notification);
          return false;
        },
        child: Chat(
          builders: Builders(
            chatAnimatedListBuilder: (context, itemBuilder) {
              return ChatAnimatedList(
                scrollController: viewModel.scrollController,
                scrollToBottomAppearanceThreshold: 56,
                shouldScrollToEndWhenAtBottom: false,
                shouldScrollToEndWhenSendingMessage: false,
                itemBuilder: itemBuilder,
              );
            },
            composerBuilder: (context) => ChatComposer(
              isStreaming: viewState.isStreaming,
              canSend: viewState.canSend,
              canAttach: viewState.canAttach,
              onSend: viewModel.sendTextMessage,
              onStop: viewModel.stopStreaming,
              onAttachmentTap: viewState.canAttach
                  ? () => _handleAttachmentTap(context)
                  : null,
            ),
            imageMessageBuilder:
                (
                  context,
                  message,
                  index, {
                  required bool isSentByMe,
                  MessageGroupStatus? groupStatus,
                }) => FlyerChatImageMessage(
                  message: message,
                  index: index,
                  showTime: false,
                  showStatus: false,
                ),
            scrollToBottomBuilder: (context, animation, onPressed) {
              return ScrollToBottomButton(
                animation: animation,
                isVisible: viewState.showScrollToBottom,
                onPressed: viewModel.scrollToBottom,
              );
            },
            textMessageBuilder:
                (
                  context,
                  message,
                  index, {
                  required bool isSentByMe,
                  MessageGroupStatus? groupStatus,
                }) => FlyerChatTextMessage(
                  message: message,
                  index: index,
                  showTime: false,
                  showStatus: false,
                  receivedBackgroundColor: Colors.transparent,
                  padding: message.authorId == 'agent'
                      ? EdgeInsets.zero
                      : const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                ),
            textStreamMessageBuilder:
                (
                  context,
                  message,
                  index, {
                  required bool isSentByMe,
                  MessageGroupStatus? groupStatus,
                }) => ListenableBuilder(
                  listenable: viewModel.streamManager,
                  builder: (context, child) {
                    final streamState = viewModel.streamManager.getState(
                      message.streamId,
                    );

                    return FlyerChatTextStreamMessage(
                      message: message,
                      index: index,
                      streamState: streamState,
                      chunkAnimationDuration: const Duration(milliseconds: 350),
                      showTime: false,
                      showStatus: false,
                      receivedBackgroundColor: Colors.transparent,
                      padding: message.authorId == 'agent'
                          ? EdgeInsets.zero
                          : const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                    );
                  },
                ),
          ),
          chatController: viewModel.chatController,
          crossCache: viewModel.crossCache,
          currentUserId: viewModel.currentUserId,
          onAttachmentTap: viewState.canAttach
              ? () => _handleAttachmentTap(context)
              : null,
          onMessageSend: (text) {
            viewModel.sendTextMessage(text);
          },
          resolveUser: viewModel.resolveUser,
          theme: ChatTheme.fromThemeData(theme),
        ),
      ),
    );
  }

  Future<void> _handleAttachmentTap(BuildContext context) async {
    final option = await AttachmentPickerSheet.show(context);
    if (!context.mounted || option == null) {
      return;
    }

    await context.read<ChatViewModel>().attach(option);
  }
}
