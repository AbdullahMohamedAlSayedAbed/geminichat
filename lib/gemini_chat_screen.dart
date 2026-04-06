import 'dart:async';

import 'package:cross_cache/cross_cache.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart'
    hide InMemoryChatController;
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flyer_chat_image_message/flyer_chat_image_message.dart';
import 'package:flyer_chat_text_message/flyer_chat_text_message.dart';
import 'package:flyer_chat_text_stream_message/flyer_chat_text_stream_message.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import 'gemini_stream_manager.dart';
import 'in_memory_chat_controller.dart';

const Duration _kChunkAnimationDuration = Duration(milliseconds: 350);
const double _kBottomFollowTolerance = 56;

enum _AttachmentType { image, file }

class GeminiChatScreen extends StatefulWidget {
  final String geminiApiKey;

  const GeminiChatScreen({super.key, required this.geminiApiKey});

  @override
  State<GeminiChatScreen> createState() => _GeminiChatScreenState();
}

class _GeminiChatScreenState extends State<GeminiChatScreen> {
  final _uuid = const Uuid();
  final _crossCache = CrossCache();
  final _scrollController = ScrollController();
  final _chatController = InMemoryChatController();

  final _currentUser = const User(id: 'me');
  final _agent = const User(id: 'agent');

  late final GenerativeModel _model;
  late ChatSession _chatSession;
  late final GeminiStreamManager _streamManager;

  bool _isStreaming = false;
  StreamSubscription? _currentStreamSubscription;
  String? _currentStreamId;
  bool _shouldFollowActiveStream = true;
  bool _hasPendingAutoScroll = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScrollControllerChanged);
    _streamManager = GeminiStreamManager(
      chatController: _chatController,
      chunkAnimationDuration: _kChunkAnimationDuration,
    );

    _model = GenerativeModel(
      model: 'gemini-2.5-flash-lite',
      apiKey: widget.geminiApiKey,
      safetySettings: [
        SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.none),
      ],
    );

    _chatSession = _model.startChat();
  }

  @override
  void dispose() {
    _currentStreamSubscription?.cancel();
    _scrollController.removeListener(_handleScrollControllerChanged);
    _streamManager.dispose();
    _chatController.dispose();
    _scrollController.dispose();
    _crossCache.dispose();
    super.dispose();
  }

  void _stopCurrentStream() {
    if (_currentStreamSubscription != null && _currentStreamId != null) {
      _currentStreamSubscription!.cancel();
      _currentStreamSubscription = null;
      _resetActiveStreamTracking();

      setState(() {
        _isStreaming = false;
      });

      if (_currentStreamId != null) {
        _streamManager.errorStream(_currentStreamId!, 'Stream stopped by user');
        _currentStreamId = null;
      }
    }
  }

  void _handleStreamError(
    String streamId,
    dynamic error,
    TextStreamMessage? streamMessage,
  ) async {
    debugPrint('Generation error for $streamId: $error');

    if (streamMessage != null) {
      await _streamManager.errorStream(streamId, error);
    }

    if (mounted) {
      setState(() {
        _isStreaming = false;
      });
    }
    _resetActiveStreamTracking();
    _currentStreamSubscription = null;
    _currentStreamId = null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Gemini Chat')),
      body: ChangeNotifierProvider.value(
        value: _streamManager,
        child: NotificationListener<UserScrollNotification>(
          onNotification: _handleUserScrollNotification,
          child: Chat(
            builders: Builders(
              chatAnimatedListBuilder: (context, itemBuilder) {
                return ChatAnimatedList(
                  scrollController: _scrollController,
                  itemBuilder: itemBuilder,
                );
              },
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
              composerBuilder: (context) => _Composer(
                isStreaming: _isStreaming,
                onStop: _stopCurrentStream,
              ),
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
                    padding: message.authorId == _agent.id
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
                  }) {
                    final streamState = context
                        .watch<GeminiStreamManager>()
                        .getState(message.streamId);
                    return FlyerChatTextStreamMessage(
                      message: message,
                      index: index,
                      streamState: streamState,
                      chunkAnimationDuration: _kChunkAnimationDuration,
                      showTime: false,
                      showStatus: false,
                      receivedBackgroundColor: Colors.transparent,
                      padding: message.authorId == _agent.id
                          ? EdgeInsets.zero
                          : const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                    );
                  },
            ),
            chatController: _chatController,
            crossCache: _crossCache,
            currentUserId: _currentUser.id,
            onAttachmentTap: _handleAttachmentTap,
            onMessageSend: _handleMessageSend,
            resolveUser: (id) => Future.value(switch (id) {
              'me' => _currentUser,
              'agent' => _agent,
              _ => null,
            }),
            theme: ChatTheme.fromThemeData(theme),
          ),
        ),
      ),
    );
  }

  void _handleMessageSend(String text) async {
    _beginFollowingActiveStream();

    await _chatController.insertMessage(
      TextMessage(
        id: _uuid.v4(),
        authorId: _currentUser.id,
        createdAt: DateTime.now().toUtc(),
        text: text,
        metadata: isOnlyEmoji(text) ? {'isOnlyEmoji': true} : null,
      ),
    );

    _sendContent(Content.text(text));
  }

  void _handleAttachmentTap() async {
    if (_isStreaming) return;

    final attachmentType = await showModalBottomSheet<_AttachmentType>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: const Text('Upload image'),
              onTap: () {
                Navigator.of(context).pop(_AttachmentType.image);
              },
            ),
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: const Text('Upload file'),
              onTap: () {
                Navigator.of(context).pop(_AttachmentType.file);
              },
            ),
          ],
        ),
      ),
    );

    if (!mounted || attachmentType == null) return;

    switch (attachmentType) {
      case _AttachmentType.image:
        await _pickAndSendImage();
        break;
      case _AttachmentType.file:
        await _pickAndSendFile();
        break;
    }
  }

  Future<void> _pickAndSendImage() async {
    _beginFollowingActiveStream();

    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    final bytes = await _crossCache.downloadAndSave(image.path);

    await _chatController.insertMessage(
      ImageMessage(
        id: _uuid.v4(),
        authorId: _currentUser.id,
        createdAt: DateTime.now().toUtc(),
        source: image.path,
      ),
    );

    final mimeType = _mimeTypeForFileName(
      image.name.isNotEmpty ? image.name : image.path,
      fallback: 'image/jpeg',
    );
    _sendContent(
      Content.multi([
        TextPart('Describe the attached image and help the user with it.'),
        DataPart(mimeType, bytes),
      ]),
    );
  }

  Future<void> _pickAndSendFile() async {
    _beginFollowingActiveStream();

    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      withData: true,
      type: FileType.any,
    );
    if (result == null || result.files.isEmpty) return;

    final pickedFile = result.files.first;
    final bytes = pickedFile.bytes ?? await pickedFile.xFile.readAsBytes();
    if (bytes.isEmpty) return;

    final fileName = pickedFile.name.trim().isEmpty
        ? 'attachment'
        : pickedFile.name.trim();
    await _chatController.insertMessage(
      TextMessage(
        id: _uuid.v4(),
        authorId: _currentUser.id,
        createdAt: DateTime.now().toUtc(),
        text: 'Uploaded file: $fileName',
      ),
    );

    final mimeType = _mimeTypeForFileName(fileName);
    _sendContent(
      Content.multi([
        TextPart('Analyze the attached file "$fileName" and answer the user.'),
        DataPart(mimeType, bytes),
      ]),
    );
  }

  void _sendContent(Content content) async {
    _beginFollowingActiveStream();

    final streamId = _uuid.v4();
    _currentStreamId = streamId;
    TextStreamMessage? streamMessage;
    var receivedText = false;
    var streamHadError = false;

    setState(() {
      _isStreaming = true;
    });

    Future<void> createAndInsertMessage() async {
      if (streamMessage != null || !mounted) return;

      streamMessage = TextStreamMessage(
        id: streamId,
        authorId: _agent.id,
        createdAt: DateTime.now().toUtc(),
        streamId: streamId,
      );
      await _chatController.insertMessage(streamMessage!);
      _streamManager.startStream(streamId, streamMessage!);
    }

    try {
      await createAndInsertMessage();
      _scheduleAutoScrollToBottom();

      final response = _chatSession.sendMessageStream(content);

      _currentStreamSubscription = response.listen(
        (chunk) async {
          if (chunk.text != null) {
            final textChunk = chunk.text!;
            if (textChunk.isEmpty) return;

            if (streamMessage == null) return;

            receivedText = true;
            _streamManager.addChunk(streamId, textChunk);
            _scheduleAutoScrollToBottom();
          }
        },
        onDone: () async {
          if (streamMessage != null) {
            if (streamHadError) {
              // The original Gemini error was already surfaced to the chat.
            } else if (receivedText) {
              await _streamManager.completeStream(streamId);
            } else {
              await _streamManager.errorStream(
                streamId,
                'No response received from Gemini.',
              );
            }
          }

          if (mounted) {
            setState(() {
              _isStreaming = false;
            });
          }
          _resetActiveStreamTracking();
          _currentStreamSubscription = null;
          _currentStreamId = null;
        },
        onError: (error) async {
          streamHadError = true;
          _handleStreamError(streamId, error, streamMessage);
        },
      );
    } catch (error) {
      streamHadError = true;
      _handleStreamError(streamId, error, streamMessage);
    }
  }

  bool _handleUserScrollNotification(UserScrollNotification notification) {
    if (!_isStreaming) {
      return false;
    }

    if (_isNearBottom()) {
      _shouldFollowActiveStream = true;
      return false;
    }

    if (notification.direction != ScrollDirection.idle) {
      _shouldFollowActiveStream = false;
    }

    return false;
  }

  void _handleScrollControllerChanged() {
    if (_isNearBottom()) {
      _shouldFollowActiveStream = true;
    }
  }

  bool _isNearBottom() {
    if (!_scrollController.hasClients) {
      return true;
    }

    final distanceFromBottom =
        _scrollController.position.maxScrollExtent - _scrollController.offset;
    return distanceFromBottom <= _kBottomFollowTolerance;
  }

  void _beginFollowingActiveStream() {
    _shouldFollowActiveStream = true;
    _hasPendingAutoScroll = false;
  }

  void _resetActiveStreamTracking() {
    _shouldFollowActiveStream = true;
    _hasPendingAutoScroll = false;
  }

  void _scheduleAutoScrollToBottom() {
    if (_hasPendingAutoScroll || !_isStreaming || !_shouldFollowActiveStream) {
      return;
    }

    _hasPendingAutoScroll = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _hasPendingAutoScroll = false;

      if (!mounted ||
          !_isStreaming ||
          !_shouldFollowActiveStream ||
          !_scrollController.hasClients) {
        return;
      }

      final maxScrollExtent = _scrollController.position.maxScrollExtent;
      if (!maxScrollExtent.isFinite) {
        return;
      }

      _scrollController.jumpTo(maxScrollExtent);
    });
  }

  String _mimeTypeForFileName(
    String fileName, {
    String fallback = 'application/octet-stream',
  }) {
    final normalized = fileName.toLowerCase();

    if (normalized.endsWith('.png')) return 'image/png';
    if (normalized.endsWith('.jpg') || normalized.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    if (normalized.endsWith('.webp')) return 'image/webp';
    if (normalized.endsWith('.gif')) return 'image/gif';
    if (normalized.endsWith('.heic')) return 'image/heic';
    if (normalized.endsWith('.pdf')) return 'application/pdf';
    if (normalized.endsWith('.txt')) return 'text/plain';
    if (normalized.endsWith('.md')) return 'text/markdown';
    if (normalized.endsWith('.json')) return 'application/json';
    if (normalized.endsWith('.csv')) return 'text/csv';
    if (normalized.endsWith('.html') || normalized.endsWith('.htm')) {
      return 'text/html';
    }
    if (normalized.endsWith('.xml')) return 'application/xml';

    return fallback;
  }
}

class _Composer extends StatefulWidget {
  final bool isStreaming;
  final VoidCallback? onStop;

  const _Composer({this.isStreaming = false, this.onStop});

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _key = GlobalKey();
  late final TextEditingController _textController;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
    _focusNode = FocusNode();
    _focusNode.onKeyEvent = _handleKeyEvent;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        HardwareKeyboard.instance.isShiftPressed) {
      _handleSubmitted(_textController.text);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void didUpdateWidget(covariant _Composer oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafeArea = MediaQuery.of(context).padding.bottom;
    final onAttachmentTap = context.read<OnAttachmentTapCallback?>();
    final theme = context.select(
      (ChatTheme t) => (
        bodyMedium: t.typography.bodyMedium,
        onSurface: t.colors.onSurface,
        surfaceContainerHigh: t.colors.surfaceContainerHigh,
        surfaceContainerLow: t.colors.surfaceContainerLow,
      ),
    );

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: ClipRect(
        child: Container(
          key: _key,
          color: theme.surfaceContainerLow,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.only(
                  bottom: bottomSafeArea,
                ).add(const EdgeInsets.all(8.0)),
                child: Row(
                  children: [
                    if (onAttachmentTap != null)
                      IconButton(
                        icon: const Icon(Icons.attachment),
                        color: theme.onSurface.withValues(alpha: 0.5),
                        onPressed: widget.isStreaming ? null : onAttachmentTap,
                      )
                    else
                      const SizedBox.shrink(),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        decoration: InputDecoration(
                          hintText: 'Type a message',
                          hintStyle: theme.bodyMedium.copyWith(
                            color: theme.onSurface.withValues(alpha: 0.5),
                          ),
                          border: const OutlineInputBorder(
                            borderSide: BorderSide.none,
                            borderRadius: BorderRadius.all(Radius.circular(24)),
                          ),
                          filled: true,
                          fillColor: theme.surfaceContainerHigh.withValues(
                            alpha: 0.8,
                          ),
                          hoverColor: Colors.transparent,
                        ),
                        style: theme.bodyMedium.copyWith(
                          color: theme.onSurface,
                        ),
                        onSubmitted: _handleSubmitted,
                        textInputAction: TextInputAction.newline,
                        autocorrect: true,
                        autofocus: false,
                        textCapitalization: TextCapitalization.sentences,
                        focusNode: _focusNode,
                        minLines: 1,
                        maxLines: 3,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: widget.isStreaming
                          ? const Icon(Icons.stop_circle)
                          : const Icon(Icons.send),
                      color: theme.onSurface.withValues(alpha: 0.5),
                      onPressed: widget.isStreaming
                          ? widget.onStop
                          : () => _handleSubmitted(_textController.text),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _measure() {
    if (!mounted) return;

    final renderBox = _key.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final height = renderBox.size.height;
      final bottomSafeArea = MediaQuery.of(context).padding.bottom;
      context.read<ComposerHeightNotifier>().setHeight(height - bottomSafeArea);
    }
  }

  void _handleSubmitted(String text) {
    if (text.isNotEmpty) {
      context.read<OnMessageSendCallback?>()?.call(text);
      _textController.clear();
    }
  }
}
