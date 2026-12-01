class ReplyModel {
  final String id;
  final String userId;
  String text;
  DateTime createdAt;

  ReplyModel({
    required this.id,
    required this.userId,
    required this.text,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'text': text,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ReplyModel.fromMap(Map<String, dynamic> map) {
    return ReplyModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      text: map['text'] ?? '',
      createdAt:
          map['createdAt'] != null ? DateTime.parse(map['createdAt']) : null,
    );
  }

  ReplyModel copyWith({
    String? id,
    String? userId,
    String? text,
    DateTime? createdAt,
  }) {
    return ReplyModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'ReplyModel(id: $id, userId: $userId, text: $text)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReplyModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class CommentModel {
  final String id;
  final String recipeId;
  final String userId;
  String text;
  List<ReplyModel> replies;
  DateTime createdAt;
  bool isDeleted;
  DateTime? deletedAt;

  CommentModel({
    required this.id,
    required this.recipeId,
    required this.userId,
    required this.text,
    List<ReplyModel>? replies,
    DateTime? createdAt,
    this.isDeleted = false,
    this.deletedAt,
  })  : replies = replies ?? [],
        createdAt = createdAt ?? DateTime.now();

  int get repliesCount => replies.length;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'recipeId': recipeId,
      'userId': userId,
      'text': text,
      'replies': replies.map((r) => r.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'isDeleted': isDeleted,
      'deletedAt': deletedAt?.toIso8601String(),
    };
  }

  factory CommentModel.fromMap(Map<String, dynamic> map) {
    return CommentModel(
      id: map['id'] ?? '',
      recipeId: map['recipeId'] ?? '',
      userId: map['userId'] ?? '',
      text: map['text'] ?? '',
      replies: (map['replies'] as List<dynamic>?)
              ?.map((r) => ReplyModel.fromMap(r))
              .toList() ??
          [],
      createdAt:
          map['createdAt'] != null ? DateTime.parse(map['createdAt']) : null,
      isDeleted: map['isDeleted'] ?? false,
      deletedAt: map['deletedAt'] != null ? DateTime.parse(map['deletedAt']) : null,
    );
  }

  CommentModel copyWith({
    String? id,
    String? recipeId,
    String? userId,
    String? text,
    List<ReplyModel>? replies,
    DateTime? createdAt,
    bool? isDeleted,
    DateTime? deletedAt,
  }) {
    return CommentModel(
      id: id ?? this.id,
      recipeId: recipeId ?? this.recipeId,
      userId: userId ?? this.userId,
      text: text ?? this.text,
      replies: replies ?? this.replies,
      createdAt: createdAt ?? this.createdAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  factory CommentModel.empty() {
    return CommentModel(
      id: '',
      recipeId: '',
      userId: '',
      text: '',
      createdAt: DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'CommentModel(id: $id, userId: $userId, text: $text)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CommentModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
