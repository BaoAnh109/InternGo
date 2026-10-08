class ConversationModel {
  const ConversationModel({
    required this.id,
    required this.candidateUserId,
    required this.jobId,
    required this.applicationId,
    required this.createdAt,
    required this.jobTitle,
    required this.companyName,
    required this.candidateName,
    required this.isReadOnly,
    required this.unreadCount,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      id: json['id'] as String,
      candidateUserId: json['candidateUserId'] as String,
      jobId: json['jobId'] as String,
      applicationId: json['applicationId'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      jobTitle: json['jobTitle'] as String,
      companyName: json['companyName'] as String,
      candidateName: json['candidateName'] as String,
      isReadOnly: json['isReadOnly'] as bool? ?? false,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String candidateUserId;
  final String jobId;
  final String? applicationId;
  final DateTime createdAt;
  final String jobTitle;
  final String companyName;
  final String candidateName;
  final bool isReadOnly;
  final int unreadCount;
}

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.conversationId,
    required this.senderUserId,
    required this.text,
    required this.createdAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as String,
      conversationId: json['conversationId'] as String,
      senderUserId: json['senderUserId'] as String,
      text: json['text'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  final String id;
  final String conversationId;
  final String senderUserId;
  final String text;
  final DateTime createdAt;
}

class ChatMessagePage {
  const ChatMessagePage({required this.messages, required this.nextCursor});

  factory ChatMessagePage.fromApi({
    required List<Map<String, dynamic>> items,
    required Map<String, dynamic> meta,
  }) => ChatMessagePage(
    messages: items.map(ChatMessageModel.fromJson).toList(growable: false),
    nextCursor: meta['nextCursor'] as String?,
  );

  final List<ChatMessageModel> messages;
  final String? nextCursor;
}
