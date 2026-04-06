import 'package:flutter/foundation.dart';
import '../../../../core/services/scroll_service.dart';
import '../../domain/entities/message_model.dart';

class ChatViewModel extends ChangeNotifier {
  final ScrollService scrollService;

  // List of messages is encapsulated. We expose a getter.
  List<MessageModel> _messages = [];
  List<MessageModel> get messages => _messages;

  bool _isStreaming = false;
  bool get isStreaming => _isStreaming;

  // We expose whether the scroll button should be shown directly
  // derived from the ScrollService state.
  bool get showScrollButton => !scrollService.isAtBottom;

  ChatViewModel({required this.scrollService}) {
    // We listen to the scroll service purely to notify UI if the FAB should be shown/hidden.
    // The scrolling logic itself remains in ScrollService.
    scrollService.addListener(_onScrollStateChanged);
  }

  void _onScrollStateChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    scrollService.removeListener(_onScrollStateChanged);
    super.dispose();
  }

  void sendMessage(String text) {
    if (text.trim().isEmpty) return;

    // Add user message
    final userMsg = MessageModel(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      text: text.trim(),
      isMe: true,
      timestamp: DateTime.now(),
    );

    // Create new list reference to ensure UI (Selectors) detects changes cleanly
    _messages = List.from(_messages)..add(userMsg);

    // Notify scroll service of new message (Rule 1 & 4 applied inside)
    scrollService.autoScrollIfRequired(isNewMessage: true);
    notifyListeners();

    // Trigger mock response
    _simulateStreamingResponse();
  }

  Future<void> _simulateStreamingResponse() async {
    _isStreaming = true;
    notifyListeners();

    final botMsgId = 'bot_${DateTime.now().millisecondsSinceEpoch}';
    var botMsg = MessageModel(
      id: botMsgId,
      text: '',
      isMe: false,
      timestamp: DateTime.now(),
      isStreaming: true,
    );

    _messages = List.from(_messages)..add(botMsg);
    notifyListeners();

    // Initial auto-scroll for the empty bot message
    scrollService.autoScrollIfRequired(isNewMessage: true);

    final mockResponse =
        "Hello! I am a simulated response. "
        "This is designed to test the auto-scroll behaviors accurately. "
        "I will output many words dynamically to simulate the streaming chunks "
        "arriving over the network. "
        "If you scroll up right now, I should STOP auto-scrolling! "
        "If you scroll back down to the very bottom, I should RESUME auto-scrolling! "
        "This should provide a very realistic streaming experience "
        "that perfectly matches your Senior Flutter Architect requirements.";

    final words = mockResponse.split(' ');

    for (var word in words) {
      if (!_isStreaming) break; // In case of manual cancellation

      await Future.delayed(
        const Duration(milliseconds: 150),
      ); // Simulated chunk delay

      // Update the bot message
      final index = _messages.indexWhere((m) => m.id == botMsgId);
      if (index != -1) {
        _messages = List.from(_messages);
        _messages[index] = _messages[index].copyWith(
          text: '${_messages[index].text}$word ',
        );
        notifyListeners();

        // Notify scroll service of streaming update (Rule 2, 3, 5)
        scrollService.autoScrollIfRequired(isStreaming: true);
      }
    }

    // Streaming finished
    final finalIndex = _messages.indexWhere((m) => m.id == botMsgId);
    if (finalIndex != -1) {
      _messages = List.from(_messages);
      _messages[finalIndex] = _messages[finalIndex].copyWith(
        isStreaming: false,
      );
      _isStreaming = false;
      notifyListeners();
    }
  }

  // Force scroll to bottom and immediately clear scrolling up flag
  void scrollToBottom() {
    scrollService.scrollToBottom();
  }
}
