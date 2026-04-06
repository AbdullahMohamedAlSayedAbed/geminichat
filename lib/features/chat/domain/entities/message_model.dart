class MessageModel {
  final String id;
  final String text;
  final bool isMe;
  final DateTime timestamp;
  final bool isStreaming;

  MessageModel({
    required this.id,
    required this.text,
    required this.isMe,
    required this.timestamp,
    this.isStreaming = false,
  });

  MessageModel copyWith({
    String? id,
    String? text,
    bool? isMe,
    DateTime? timestamp,
    bool? isStreaming,
  }) {
    return MessageModel(
      id: id ?? this.id,
      text: text ?? this.text,
      isMe: isMe ?? this.isMe,
      timestamp: timestamp ?? this.timestamp,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }
}
