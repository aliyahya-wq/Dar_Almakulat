enum NotificationType {
  newRecipe,
  newComment,
  reply,
  newFollower,
  like,
  recipeApproved,
  recipeRejected,
  reportResolved,
  upgrade,
  reminder,
  update,
  chatRequest,
  chatRequestAccepted,
  chatRequestRejected;

  static NotificationType fromString(String value) {
    switch (value) {
      case 'new_recipe':
        return NotificationType.newRecipe;
      case 'new_comment':
        return NotificationType.newComment;
      case 'reply':
        return NotificationType.reply;
      case 'new_follower':
        return NotificationType.newFollower;
      case 'like':
        return NotificationType.like;
      case 'recipe_approved':
        return NotificationType.recipeApproved;
      case 'recipe_rejected':
        return NotificationType.recipeRejected;
      case 'report_resolved':
        return NotificationType.reportResolved;
      case 'upgrade':
        return NotificationType.upgrade;
      case 'reminder':
        return NotificationType.reminder;
      case 'chat_request':
        return NotificationType.chatRequest;
      case 'chat_request_accepted':
        return NotificationType.chatRequestAccepted;
      case 'chat_request_rejected':
        return NotificationType.chatRequestRejected;
      case 'update':
        return NotificationType.update;
      default:
        return NotificationType.update;
    }
  }

  String get value {
    switch (this) {
      case NotificationType.newRecipe:
        return 'new_recipe';
      case NotificationType.newComment:
        return 'new_comment';
      case NotificationType.reply:
        return 'reply';
      case NotificationType.newFollower:
        return 'new_follower';
      case NotificationType.like:
        return 'like';
      case NotificationType.recipeApproved:
        return 'recipe_approved';
      case NotificationType.recipeRejected:
        return 'recipe_rejected';
      case NotificationType.reportResolved:
        return 'report_resolved';
      case NotificationType.upgrade:
        return 'upgrade';
      case NotificationType.reminder:
        return 'reminder';
      case NotificationType.chatRequest:
        return 'chat_request';
      case NotificationType.chatRequestAccepted:
        return 'chat_request_accepted';
      case NotificationType.chatRequestRejected:
        return 'chat_request_rejected';
      case NotificationType.update:
        return 'update';
    }
  }
}

class NotificationModel {
  final String id;
  final String userId;
  final NotificationType type;
  final String title;
  final String body;
  final String? relatedUserId;
  final String? relatedRecipeId;
  bool isRead;
  DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.relatedUserId,
    this.relatedRecipeId,
    this.isRead = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type.value,
      'title': title,
      'body': body,
      'relatedUserId': relatedUserId,
      'relatedRecipeId': relatedRecipeId,
      'isRead': isRead,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      type: NotificationType.fromString(map['type'] ?? 'update'),
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      relatedUserId: map['relatedUserId'],
      relatedRecipeId: map['relatedRecipeId'],
      isRead: map['isRead'] ?? false,
      createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt']) : DateTime.now(),
    );
  }

  factory NotificationModel.empty() {
    return NotificationModel(
      id: '',
      userId: '',
      type: NotificationType.update,
      title: '',
      body: '',
      createdAt: DateTime.now(),
    );
  }

  NotificationModel copyWith({
    String? id,
    String? userId,
    NotificationType? type,
    String? title,
    String? body,
    String? relatedUserId,
    String? relatedRecipeId,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      relatedUserId: relatedUserId ?? this.relatedUserId,
      relatedRecipeId: relatedRecipeId ?? this.relatedRecipeId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NotificationModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
