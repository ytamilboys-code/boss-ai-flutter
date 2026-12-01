class ChatMessage {
  final String role;
  final String content;
  final DateTime createdAt;
  final bool hasImage;
  final String modeId;
  final List<String> citations;

  const ChatMessage({
    required this.role,
    required this.content,
    required this.createdAt,
    this.hasImage = false,
    this.modeId = 'chatSimple',
    this.citations = const [],
  });

  Map<String, dynamic> toJson() => {
        'role': role,
        'text': content,
        'ts': createdAt.millisecondsSinceEpoch,
        'img': hasImage,
        'mode': modeId,
        'citations': citations,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        role: (json['role'] ?? 'assistant').toString(),
        content: (json['text'] ?? '').toString(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (json['ts'] as num?)?.toInt() ?? 0,
        ),
        hasImage: json['img'] == true,
        modeId: (json['mode'] ?? 'chatSimple').toString(),
        citations: (json['citations'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );
}

class ReminderItem {
  final int id;
  final String title;
  final DateTime at;
  final String source;

  const ReminderItem({
    required this.id,
    required this.title,
    required this.at,
    this.source = 'user',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'at': at.millisecondsSinceEpoch,
        'source': source,
      };

  factory ReminderItem.fromJson(Map<String, dynamic> json) => ReminderItem(
        id: (json['id'] as num).toInt(),
        title: (json['title'] ?? '').toString(),
        at: DateTime.fromMillisecondsSinceEpoch((json['at'] as num).toInt()),
        source: (json['source'] ?? 'user').toString(),
      );
}
