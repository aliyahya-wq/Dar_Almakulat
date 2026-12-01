class ActivityLogModel {
  final String id;
  final String userId;
  final String action;
  final String? targetId;
  final String? targetType;
  final String? details;
  DateTime createdAt;

  ActivityLogModel({
    required this.id,
    required this.userId,
    required this.action,
    this.targetId,
    this.targetType,
    this.details,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get actionLabel {
    switch (action) {
      case 'login':
        return 'تسجيل الدخول';
      case 'logout':
        return 'تسجيل الخروج';
      case 'register':
        return 'إنشاء حساب';
      case 'add_recipe':
        return 'إضافة وصفة';
      case 'edit_recipe':
        return 'تعديل وصفة';
      case 'delete_recipe':
        return 'حذف وصفة';
      case 'like_recipe':
        return 'إعجاب بوصفة';
      case 'comment':
        return 'تعليق';
      case 'follow':
        return 'متابعة مستخدم';
      case 'unfollow':
        return 'إلغاء المتابعة';
      case 'report':
        return 'إبلاغ';
      case 'update_profile':
        return 'تحديث الملف الشخصي';
      default:
        return action;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'action': action,
      'targetId': targetId,
      'targetType': targetType,
      'details': details,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ActivityLogModel.fromMap(Map<String, dynamic> map) {
    return ActivityLogModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      action: map['action'] ?? '',
      targetId: map['targetId'],
      targetType: map['targetType'],
      details: map['details'],
      createdAt:
          map['createdAt'] != null ? DateTime.parse(map['createdAt']) : null,
    );
  }

  factory ActivityLogModel.empty() {
    return ActivityLogModel(
      id: '',
      userId: '',
      action: '',
      createdAt: DateTime.now(),
    );
  }

  ActivityLogModel copyWith({
    String? id,
    String? userId,
    String? action,
    String? targetId,
    String? targetType,
    String? details,
    DateTime? createdAt,
  }) {
    return ActivityLogModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      action: action ?? this.action,
      targetId: targetId ?? this.targetId,
      targetType: targetType ?? this.targetType,
      details: details ?? this.details,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'ActivityLogModel(id: $id, userId: $userId, action: $action)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ActivityLogModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
