enum ReportTarget { recipe, comment, user }

enum ReportStatus { pending, resolved, dismissed }

class ReportModel {
  final String id;
  final String reporterId;
  final ReportTarget target;
  final String targetId;
  String reason;
  String? description;
  ReportStatus status;
  DateTime createdAt;
  DateTime? resolvedAt;

  ReportModel({
    required this.id,
    required this.reporterId,
    required this.target,
    required this.targetId,
    required this.reason,
    this.description,
    this.status = ReportStatus.pending,
    DateTime? createdAt,
    this.resolvedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isPending => status == ReportStatus.pending;
  bool get isResolved => status == ReportStatus.resolved;
  bool get isDismissed => status == ReportStatus.dismissed;

  String get statusArabic {
    switch (status) {
      case ReportStatus.pending:
        return 'قيد المراجعة';
      case ReportStatus.resolved:
        return 'تم الحل';
      case ReportStatus.dismissed:
        return 'تم الرفض';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'reporterId': reporterId,
      'target': target.name,
      'targetId': targetId,
      'reason': reason,
      'description': description,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'resolvedAt': resolvedAt?.toIso8601String(),
    };
  }

  factory ReportModel.fromMap(Map<String, dynamic> map) {
    return ReportModel(
      id: map['id'] ?? '',
      reporterId: map['reporterId'] ?? '',
      target: ReportTarget.values.firstWhere(
        (e) => e.name == map['target'],
        orElse: () => ReportTarget.recipe,
      ),
      targetId: map['targetId'] ?? '',
      reason: map['reason'] ?? '',
      description: map['description'],
      status: ReportStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => ReportStatus.pending,
      ),
      createdAt:
          map['createdAt'] != null ? DateTime.parse(map['createdAt']) : null,
      resolvedAt: map['resolvedAt'] != null
          ? DateTime.parse(map['resolvedAt'])
          : null,
    );
  }

  ReportModel copyWith({
    String? id,
    String? reporterId,
    ReportTarget? target,
    String? targetId,
    String? reason,
    String? description,
    ReportStatus? status,
    DateTime? createdAt,
    DateTime? resolvedAt,
  }) {
    return ReportModel(
      id: id ?? this.id,
      reporterId: reporterId ?? this.reporterId,
      target: target ?? this.target,
      targetId: targetId ?? this.targetId,
      reason: reason ?? this.reason,
      description: description ?? this.description,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  factory ReportModel.empty() {
    return ReportModel(
      id: '',
      reporterId: '',
      target: ReportTarget.recipe,
      targetId: '',
      reason: '',
      createdAt: DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'ReportModel(id: $id, target: ${target.name}, reason: $reason, status: ${status.name})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReportModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
