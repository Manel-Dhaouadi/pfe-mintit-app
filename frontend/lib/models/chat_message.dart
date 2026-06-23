class ChatMessage {
  final String userId;
  final String content;
  final bool isBot;
  final DateTime timestamp;

  ChatMessage({
    required this.userId,
    required this.content,
    required this.isBot,
    required this.timestamp,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      userId: json['userId'] as String,
      content: json['content'] as String,
      isBot: json['isBot'] as bool,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'content': content,
      'isBot': isBot,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}
