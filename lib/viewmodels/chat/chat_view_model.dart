import 'dart:async';

import 'package:cross_cache/cross_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart'
    hide InMemoryChatController;
import 'package:uuid/uuid.dart';

import '../../models/chat/attachment_option.dart';
import '../../models/chat/chat_view_state.dart';
import '../../models/chat/picked_attachment.dart';
import '../../services/chat/chat_attachment_service.dart';
import '../../services/chat/chat_scroll_service.dart';
import '../../services/chat/gemini_chat_service.dart';
import '../../services/chat/gemini_stream_manager.dart';
import '../../services/chat/in_memory_chat_controller.dart';

class ChatViewModel extends ChangeNotifier {
  static const Duration _chunkAnimationDuration = Duration(milliseconds: 350);

  ChatViewModel({
    required GeminiChatService geminiChatService,
    required ChatAttachmentService attachmentService,
    ChatScrollService? scrollService,
    InMemoryChatController? chatController,
    GeminiStreamManager? streamManager,
    Uuid? uuid,
    User? currentUser,
    User? agentUser,
  }) : _geminiChatService = geminiChatService,
       _attachmentService = attachmentService,
       _scrollService = scrollService ?? ChatScrollService(),
       _uuid = uuid ?? const Uuid(),
       _currentUser = currentUser ?? const User(id: 'me'),
       _agentUser = agentUser ?? const User(id: 'agent') {
    _chatController = chatController ?? InMemoryChatController();
    _streamManager =
        streamManager ??
        GeminiStreamManager(
          chatController: _chatController,
          chunkAnimationDuration: _chunkAnimationDuration,
        );
    _scrollService.addListener(_handleScrollStateChanged);
    _syncState();
  }

  final GeminiChatService _geminiChatService;
  final ChatAttachmentService _attachmentService;
  final ChatScrollService _scrollService;
  final Uuid _uuid;
  final User _currentUser;
  final User _agentUser;

  late final InMemoryChatController _chatController;
  late final GeminiStreamManager _streamManager;

  ChatViewState _state = const ChatViewState();
  StreamSubscription<String>? _currentStreamSubscription;
  String? _currentStreamId;

  ChatViewState get state => _state;
  ChatController get chatController => _chatController;
  ScrollController get scrollController => _scrollService.scrollController;
  CrossCache get crossCache => _attachmentService.crossCache;
  GeminiStreamManager get streamManager => _streamManager;
  UserID get currentUserId => _currentUser.id;

  Future<User?> resolveUser(String id) async {
    return switch (id) {
      'me' => _currentUser,
      'agent' => _agentUser,
      _ => null,
    };
  }

  Future<void> sendTextMessage(String text) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty || _state.isStreaming) {
      return;
    }

    final shouldAutoScroll = _beginOutgoingRequest();

    await _chatController.insertMessage(
      TextMessage(
        id: _uuid.v4(),
        authorId: _currentUser.id,
        createdAt: DateTime.now().toUtc(),
        text: trimmedText,
        metadata: isOnlyEmoji(trimmedText) ? {'isOnlyEmoji': true} : null,
      ),
    );

    if (shouldAutoScroll) {
      _scrollService.scheduleAutoScrollToBottom();
    }

    await _startStream(_geminiChatService.sendText(trimmedText));
  }

  Future<void> attach(AttachmentOption option) async {
    if (_state.isStreaming) {
      return;
    }

    final attachment = await _pickAttachment(option);
    if (attachment == null) {
      return;
    }

    final shouldAutoScroll = _beginOutgoingRequest();

    if (attachment.type == AttachmentOption.image &&
        attachment.sourcePath != null) {
      await _chatController.insertMessage(
        ImageMessage(
          id: _uuid.v4(),
          authorId: _currentUser.id,
          createdAt: DateTime.now().toUtc(),
          source: attachment.sourcePath!,
        ),
      );
    } else {
      await _chatController.insertMessage(
        TextMessage(
          id: _uuid.v4(),
          authorId: _currentUser.id,
          createdAt: DateTime.now().toUtc(),
          text: 'Uploaded file: ${attachment.fileName}',
        ),
      );
    }

    if (shouldAutoScroll) {
      _scrollService.scheduleAutoScrollToBottom();
    }

    if (attachment.type == AttachmentOption.image) {
      await _startStream(_geminiChatService.sendImage(attachment));
    } else {
      await _startStream(_geminiChatService.sendFile(attachment));
    }
  }

  void stopStreaming() {
    final streamSubscription = _currentStreamSubscription;
    final streamId = _currentStreamId;
    if (streamSubscription == null || streamId == null) {
      return;
    }

    _currentStreamSubscription = null;
    _currentStreamId = null;

    unawaited(streamSubscription.cancel());
    unawaited(_streamManager.errorStream(streamId, 'Stream stopped by user'));

    _setStreaming(false);
    _scrollService.resetFollowingState();
  }

  void handleUserScroll(UserScrollNotification notification) {
    _scrollService.handleUserScroll(
      notification,
      isStreaming: _state.isStreaming,
    );
  }

  void scrollToBottom() {
    unawaited(_scrollService.scrollToBottom());
  }

  Future<PickedAttachment?> _pickAttachment(AttachmentOption option) {
    return switch (option) {
      AttachmentOption.image => _attachmentService.pickImage(),
      AttachmentOption.file => _attachmentService.pickFile(),
    };
  }

  bool _beginOutgoingRequest() {
    final shouldAutoScroll = _scrollService.prepareForOutgoingContent();
    _setStreaming(true);
    return shouldAutoScroll;
  }

  Future<void> _startStream(Stream<String> response) async {
    final streamId = _uuid.v4();
    _currentStreamId = streamId;

    var receivedText = false;
    var streamHadError = false;

    final streamMessage = TextStreamMessage(
      id: streamId,
      authorId: _agentUser.id,
      createdAt: DateTime.now().toUtc(),
      streamId: streamId,
    );

    try {
      await _chatController.insertMessage(streamMessage);
      _streamManager.startStream(streamId, streamMessage);
      _scrollService.scheduleAutoScrollToBottom();

      _currentStreamSubscription = response.listen(
        (chunk) {
          if (chunk.isEmpty) {
            return;
          }

          receivedText = true;
          _streamManager.addChunk(streamId, chunk);
          _scrollService.scheduleAutoScrollToBottom();
        },
        onDone: () async {
          if (streamHadError) {
            _clearCurrentStream(streamId);
            return;
          }

          if (receivedText) {
            await _streamManager.completeStream(streamId);
          } else {
            await _streamManager.errorStream(
              streamId,
              'No response received from Gemini.',
            );
          }

          _clearCurrentStream(streamId);
        },
        onError: (Object error, StackTrace stackTrace) async {
          streamHadError = true;
          await _handleStreamError(streamId, error);
        },
      );
    } catch (error) {
      streamHadError = true;
      await _handleStreamError(streamId, error);
    }
  }

  Future<void> _handleStreamError(String streamId, Object error) async {
    debugPrint('Generation error for $streamId: $error');
    await _streamManager.errorStream(streamId, error);
    _clearCurrentStream(streamId);
  }

  void _clearCurrentStream(String streamId) {
    if (_currentStreamId == streamId) {
      _currentStreamId = null;
      _currentStreamSubscription = null;
    }

    _setStreaming(false);
    _scrollService.resetFollowingState();
  }

  void _handleScrollStateChanged() {
    final nextState = _state.copyWith(
      showScrollToBottom: _scrollService.showScrollToBottom,
    );
    if (nextState.showScrollToBottom == _state.showScrollToBottom) {
      return;
    }

    _state = nextState;
    notifyListeners();
  }

  void _setStreaming(bool isStreaming) {
    _state = _state.copyWith(
      isStreaming: isStreaming,
      canSend: !isStreaming,
      canAttach: !isStreaming,
      showScrollToBottom: _scrollService.showScrollToBottom,
    );
    notifyListeners();
  }

  void _syncState() {
    _state = ChatViewState(
      isStreaming: false,
      showScrollToBottom: _scrollService.showScrollToBottom,
      canSend: true,
      canAttach: true,
    );
  }

  @override
  void dispose() {
    _currentStreamSubscription?.cancel();
    _scrollService.removeListener(_handleScrollStateChanged);
    _streamManager.dispose();
    _chatController.dispose();
    _scrollService.dispose();
    _attachmentService.dispose();
    _geminiChatService.dispose();
    super.dispose();
  }
}
