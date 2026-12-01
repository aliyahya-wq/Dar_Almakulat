class CategoryModel {
  final String id;
  String name;
  String? description;
  String? icon;
  String? image;
  bool isActive;
  int recipesCount;
  DateTime createdAt;
  bool isDeleted;
  DateTime? deletedAt;

  CategoryModel({
    required this.id,
    required this.name,
    this.description,
    this.icon,
    this.image,
    this.isActive = true,
    this.recipesCount = 0,
    DateTime? createdAt,
    this.isDeleted = false,
    this.deletedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'icon': icon,
      'image': image,
      'isActive': isActive,
      'recipesCount': recipesCount,
      'createdAt': createdAt.toIso8601String(),
      'isDeleted': isDeleted,
      'deletedAt': deletedAt?.toIso8601String(),
    };
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'],
      icon: map['icon'],
      image: map['image'],
      isActive: map['isActive'] ?? true,
      recipesCount: map['recipesCount'] ?? 0,
      createdAt:
          map['createdAt'] != null ? DateTime.parse(map['createdAt']) : null,
      isDeleted: map['isDeleted'] ?? false,
      deletedAt: map['deletedAt'] != null ? DateTime.parse(map['deletedAt']) : null,
    );
  }

  CategoryModel copyWith({
    String? id,
    String? name,
    String? description,
    String? icon,
    String? image,
    bool? isActive,
    int? recipesCount,
    DateTime? createdAt,
    bool? isDeleted,
    DateTime? deletedAt,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      image: image ?? this.image,
      isActive: isActive ?? this.isActive,
      recipesCount: recipesCount ?? this.recipesCount,
      createdAt: createdAt ?? this.createdAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  factory CategoryModel.empty() {
    return CategoryModel(
      id: '',
      name: '',
      createdAt: DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'CategoryModel(id: $id, name: $name, recipesCount: $recipesCount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
