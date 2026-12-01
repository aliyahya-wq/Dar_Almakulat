class RecipeModel {
  final String id;
  String title;
  String description;
  String chefId;
  String categoryId;
  String? image;
  List<String> images;
  List<String> ingredients;
  List<String> steps;
  List<int> stepTimers;
  int cookingTime;
  int servings;
  double averageRating;
  double ratingTaste;
  double ratingEase;
  double ratingPresentation;
  int ratingCount;
  List<String> likedByUserIds;
  int visitCount;
  bool isApproved;
  bool isDeleted;
  DateTime? deletedAt;
  String difficulty;
  String country;
  String dishType;
  DateTime createdAt;
  DateTime updatedAt;
  /// True if this recipe is for sale (secret recipe)
  bool isForSale;
  /// True if ingredients and steps should be shown (false = hide them for sale recipes)
  bool showIngredientsAndSteps;
  /// سعر الوصفة عند عرضها للبيع
  double price;
  /// عملة السعر: SAR / AED / EGP ...
  String currency;

  RecipeModel({
    required this.id,
    required this.title,
    required this.description,
    required this.chefId,
    required this.categoryId,
    this.image,
    List<String>? images,
    List<String>? ingredients,
    List<String>? steps,
    List<int>? stepTimers,
    this.cookingTime = 30,
    this.servings = 4,
    this.averageRating = 0.0,
    this.ratingTaste = 0.0,
    this.ratingEase = 0.0,
    this.ratingPresentation = 0.0,
    this.ratingCount = 0,
    List<String>? likedByUserIds,
    this.visitCount = 0,
    this.isApproved = true,
    this.isDeleted = false,
    this.deletedAt,
    this.difficulty = 'متوسط',
    this.country = '',
    this.dishType = '',
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isForSale = false,
    this.showIngredientsAndSteps = true,
    this.price = 0,
    this.currency = 'SAR',
  })  : images = images ?? (image != null && image.isNotEmpty ? [image] : []),
        ingredients = ingredients ?? [],
        steps = steps ?? [],
        stepTimers = stepTimers ?? [],
        likedByUserIds = likedByUserIds ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  int get likesCount => likedByUserIds.length;

  bool isLikedBy(String userId) => likedByUserIds.contains(userId);

  /// الصورة المعروضة: الأولى من قائمة الصور المتعددة أو الصورة الرئيسية القديمة
  String? get displayImage {
    if (images.isNotEmpty) return images.first;
    if (image != null && image!.isNotEmpty) return image;
    return null;
  }

  /// كل صور الوصفة المتاحة (بدون تكرار)
  List<String> get allImages {
    final list = <String>[];
    for (final img in images) {
      if (img.isNotEmpty && !list.contains(img)) list.add(img);
    }
    if (list.isEmpty && image != null && image!.isNotEmpty) {
      list.add(image!);
    }
    return list;
  }

  /// رمز العملة
  String get currencySymbol {
    switch (currency) {
      case 'SAR':
        return 'ر.س';
      case 'AED':
        return 'د.إ';
      case 'EGP':
        return 'ج.م';
      case 'KWD':
        return 'د.ك';
      case 'QAR':
        return 'ر.ق';
      case 'OMR':
        return 'ر.ع';
      case 'BHD':
        return 'د.ب';
      case 'JOD':
        return 'د.أ';
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      default:
        return currency;
    }
  }

  /// سعر الوصفة بصيغة جاهزة للعرض
  String get priceLabel {
    final value = price == price.roundToDouble()
        ? price.toStringAsFixed(0)
        : price.toStringAsFixed(2);
    return '$value $currencySymbol';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'chefId': chefId,
      'categoryId': categoryId,
      'image': image ?? (images.isNotEmpty ? images.first : null),
      'images': images,
      'ingredients': ingredients,
      'steps': steps,
      'stepTimers': stepTimers,
      'cookingTime': cookingTime,
      'servings': servings,
      'averageRating': averageRating,
      'ratingTaste': ratingTaste,
      'ratingEase': ratingEase,
      'ratingPresentation': ratingPresentation,
      'ratingCount': ratingCount,
      'likedByUserIds': likedByUserIds,
      'visitCount': visitCount,
      'isApproved': isApproved,
      'isDeleted': isDeleted,
      'deletedAt': deletedAt?.toIso8601String(),
      'difficulty': difficulty,
      'country': country,
      'dishType': dishType,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isForSale': isForSale,
      'showIngredientsAndSteps': showIngredientsAndSteps,
      'price': price,
      'currency': currency,
    };
  }

  factory RecipeModel.fromMap(Map<String, dynamic> map) {
    return RecipeModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      chefId: map['chefId'] ?? '',
      categoryId: map['categoryId'] ?? '',
      image: map['image'] ?? (map['images'] != null && (map['images'] as List).isNotEmpty ? map['images'][0] : null),
      images: List<String>.from(map['images'] ?? (map['image'] != null && map['image'].toString().isNotEmpty ? [map['image']] : [])),
      ingredients: List<String>.from(map['ingredients'] ?? []),
      steps: List<String>.from(map['steps'] ?? []),
      stepTimers: List<int>.from(map['stepTimers'] ?? []),
      cookingTime: map['cookingTime'] ?? 30,
      servings: map['servings'] ?? 4,
      averageRating: (map['averageRating'] ?? 0.0).toDouble(),
      ratingTaste: (map['ratingTaste'] ?? 0.0).toDouble(),
      ratingEase: (map['ratingEase'] ?? 0.0).toDouble(),
      ratingPresentation: (map['ratingPresentation'] ?? 0.0).toDouble(),
      ratingCount: map['ratingCount'] ?? 0,
      likedByUserIds: List<String>.from(map['likedByUserIds'] ?? []),
      visitCount: map['visitCount'] ?? 0,
      isApproved: map['isApproved'] ?? true,
      isDeleted: map['isDeleted'] ?? false,
      deletedAt: map['deletedAt'] != null ? DateTime.parse(map['deletedAt']) : null,
      difficulty: map['difficulty'] ?? 'متوسط',
      country: map['country'] ?? '',
      dishType: map['dishType'] ?? '',
      isForSale: map['isForSale'] ?? false,
      showIngredientsAndSteps: map['showIngredientsAndSteps'] ?? true,
      price: (map['price'] ?? 0).toDouble(),
      currency: map['currency'] ?? 'SAR',
      createdAt:
          map['createdAt'] != null ? DateTime.parse(map['createdAt']) : null,
      updatedAt:
          map['updatedAt'] != null ? DateTime.parse(map['updatedAt']) : null,
    );
  }

  RecipeModel copyWith({
    String? id,
    String? title,
    String? description,
    String? chefId,
    String? categoryId,
    String? image,
    List<String>? images,
    List<String>? ingredients,
    List<String>? steps,
    List<int>? stepTimers,
    int? cookingTime,
    int? servings,
    double? averageRating,
    double? ratingTaste,
    double? ratingEase,
    double? ratingPresentation,
    int? ratingCount,
    List<String>? likedByUserIds,
    int? visitCount,
    bool? isApproved,
    bool? isDeleted,
    DateTime? deletedAt,
    String? difficulty,
    String? country,
    String? dishType,
    bool? isForSale,
    bool? showIngredientsAndSteps,
    double? price,
    String? currency,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RecipeModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      chefId: chefId ?? this.chefId,
      categoryId: categoryId ?? this.categoryId,
      image: image ?? this.image,
      images: images ?? this.images,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      stepTimers: stepTimers ?? this.stepTimers,
      cookingTime: cookingTime ?? this.cookingTime,
      servings: servings ?? this.servings,
      averageRating: averageRating ?? this.averageRating,
      ratingTaste: ratingTaste ?? this.ratingTaste,
      ratingEase: ratingEase ?? this.ratingEase,
      ratingPresentation: ratingPresentation ?? this.ratingPresentation,
      ratingCount: ratingCount ?? this.ratingCount,
      likedByUserIds: likedByUserIds ?? this.likedByUserIds,
      visitCount: visitCount ?? this.visitCount,
      isApproved: isApproved ?? this.isApproved,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
      difficulty: difficulty ?? this.difficulty,
      country: country ?? this.country,
      dishType: dishType ?? this.dishType,
      isForSale: isForSale ?? this.isForSale,
      showIngredientsAndSteps: showIngredientsAndSteps ?? this.showIngredientsAndSteps,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory RecipeModel.empty() {
    final now = DateTime.now();
    return RecipeModel(
      id: '',
      title: '',
      description: '',
      chefId: '',
      categoryId: '',
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  String toString() {
    return 'RecipeModel(id: $id, title: $title, chefId: $chefId, rating: $averageRating)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RecipeModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
