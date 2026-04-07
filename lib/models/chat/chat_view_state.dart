class ChatViewState {
  final bool isStreaming;
  final bool showScrollToBottom;
  final bool canSend;
  final bool canAttach;

  const ChatViewState({
    this.isStreaming = false,
    this.showScrollToBottom = false,
    this.canSend = true,
    this.canAttach = true,
  });

  ChatViewState copyWith({
    bool? isStreaming,
    bool? showScrollToBottom,
    bool? canSend,
    bool? canAttach,
  }) {
    return ChatViewState(
      isStreaming: isStreaming ?? this.isStreaming,
      showScrollToBottom: showScrollToBottom ?? this.showScrollToBottom,
      canSend: canSend ?? this.canSend,
      canAttach: canAttach ?? this.canAttach,
    );
  }
}
