class TrashItemModel {
  final String id;
  final String originalId;
  final String itemType; // 'recipe', 'user', 'comment', 'category'
  final String name;
  final String? subtitle;
  final DateTime deletedAt;

  TrashItemModel({
    required this.id,
    required this.originalId,
    required this.itemType,
    required this.name,
    this.subtitle,
    required this.deletedAt,
  });
}