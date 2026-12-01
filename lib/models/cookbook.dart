/// نموذج كتاب الطبخ وفصوله ومراجعاته
class CookbookChapter {
  final String id;
  final String title;
  final String content;
  final String? imageUrl;
  final List<String> tips;

  const CookbookChapter({
    required this.id,
    required this.title,
    required this.content,
    this.imageUrl,
    this.tips = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'imageUrl': imageUrl,
        'tips': tips,
      };

  factory CookbookChapter.fromJson(Map<String, dynamic> map) => CookbookChapter(
        id: map['id'] ?? '',
        title: map['title'] ?? '',
        content: map['content'] ?? '',
        imageUrl: map['imageUrl'],
        tips: List<String>.from(map['tips'] ?? const []),
      );
}

/// مراجعة وتقييم الكتاب
class CookbookReview {
  final String userId;
  final String userName;
  final double rating;
  final String? comment;
  final DateTime createdAt;

  const CookbookReview({
    required this.userId,
    required this.userName,
    required this.rating,
    this.comment,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'userName': userName,
        'rating': rating,
        'comment': comment,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CookbookReview.fromJson(Map<String, dynamic> map) => CookbookReview(
        userId: map['userId'] ?? '',
        userName: map['userName'] ?? 'مستخدم',
        rating: (map['rating'] as num?)?.toDouble() ?? 5.0,
        comment: map['comment'],
        createdAt: map['createdAt'] != null
            ? DateTime.tryParse(map['createdAt']) ?? DateTime.now()
            : DateTime.now(),
      );
}

class CookbookModel {
  final String id;
  final String title;
  final String authorName;
  final String authorId;
  final String? coverImage;
  final String description;
  final String category;
  final int pageCount;
  final bool isForSale;
  final double price;
  final String currency; // افتراضياً YER (الريال اليمني)
  final bool hideContentIfForSale; // إخفاء محتوى الكتاب إذا كان للبيع
  final bool preventDownload; // منع التنزيل
  final String uploadType; // 'url' أو 'file'
  final String? pdfUrl;
  final String? localFileName;
  final double rating;
  final int ratingCount;
  final int readCount;
  final DateTime createdAt;
  final List<CookbookChapter> chapters;
  final List<CookbookReview> reviews;

  const CookbookModel({
    required this.id,
    required this.title,
    required this.authorName,
    required this.authorId,
    this.coverImage,
    required this.description,
    this.category = 'عام',
    this.pageCount = 30,
    this.isForSale = false,
    this.price = 0.0,
    this.currency = 'YER',
    this.hideContentIfForSale = false,
    this.preventDownload = false,
    this.uploadType = 'url',
    this.pdfUrl,
    this.localFileName,
    this.rating = 4.8,
    this.ratingCount = 1,
    this.readCount = 120,
    required this.createdAt,
    this.chapters = const [],
    this.reviews = const [],
  });

  /// فحص صلاحية التعديل (الناشر فقط!)
  bool canEdit(String? currentUserId) {
    if (currentUserId == null || currentUserId.isEmpty) return false;
    return authorId == currentUserId;
  }

  /// فحص صلاحية الحذف (الناشر أو مدير النظام فقط!)
  bool canDelete(String? currentUserId, bool isAdmin) {
    if (currentUserId == null || currentUserId.isEmpty) return false;
    return authorId == currentUserId || isAdmin;
  }

  /// هل التنزيل متاح لهذا الكتاب
  bool get canDownload => !preventDownload && (!isForSale || !hideContentIfForSale);

  CookbookModel copyWith({
    String? id,
    String? title,
    String? authorName,
    String? authorId,
    String? coverImage,
    String? description,
    String? category,
    int? pageCount,
    bool? isForSale,
    double? price,
    String? currency,
    bool? hideContentIfForSale,
    bool? preventDownload,
    String? uploadType,
    String? pdfUrl,
    String? localFileName,
    double? rating,
    int? ratingCount,
    int? readCount,
    DateTime? createdAt,
    List<CookbookChapter>? chapters,
    List<CookbookReview>? reviews,
  }) {
    return CookbookModel(
      id: id ?? this.id,
      title: title ?? this.title,
      authorName: authorName ?? this.authorName,
      authorId: authorId ?? this.authorId,
      coverImage: coverImage ?? this.coverImage,
      description: description ?? this.description,
      category: category ?? this.category,
      pageCount: pageCount ?? this.pageCount,
      isForSale: isForSale ?? this.isForSale,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      hideContentIfForSale: hideContentIfForSale ?? this.hideContentIfForSale,
      preventDownload: preventDownload ?? this.preventDownload,
      uploadType: uploadType ?? this.uploadType,
      pdfUrl: pdfUrl ?? this.pdfUrl,
      localFileName: localFileName ?? this.localFileName,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      readCount: readCount ?? this.readCount,
      createdAt: createdAt ?? this.createdAt,
      chapters: chapters ?? this.chapters,
      reviews: reviews ?? this.reviews,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'authorName': authorName,
        'authorId': authorId,
        'coverImage': coverImage,
        'description': description,
        'category': category,
        'pageCount': pageCount,
        'isForSale': isForSale,
        'price': price,
        'currency': currency,
        'hideContentIfForSale': hideContentIfForSale,
        'preventDownload': preventDownload,
        'uploadType': uploadType,
        'pdfUrl': pdfUrl,
        'localFileName': localFileName,
        'rating': rating,
        'ratingCount': ratingCount,
        'readCount': readCount,
        'createdAt': createdAt.toIso8601String(),
        'chapters': chapters.map((c) => c.toJson()).toList(),
        'reviews': reviews.map((r) => r.toJson()).toList(),
      };

  factory CookbookModel.fromJson(Map<String, dynamic> map) {
    return CookbookModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      authorName: map['authorName'] ?? 'شيف متميز',
      authorId: map['authorId'] ?? '',
      coverImage: map['coverImage'],
      description: map['description'] ?? '',
      category: map['category'] ?? 'عام',
      pageCount: map['pageCount'] ?? 30,
      isForSale: map['isForSale'] ?? false,
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      currency: map['currency'] ?? 'YER',
      hideContentIfForSale: map['hideContentIfForSale'] ?? false,
      preventDownload: map['preventDownload'] ?? false,
      uploadType: map['uploadType'] ?? 'url',
      pdfUrl: map['pdfUrl'],
      localFileName: map['localFileName'],
      rating: (map['rating'] as num?)?.toDouble() ?? 4.8,
      ratingCount: map['ratingCount'] ?? 1,
      readCount: map['readCount'] ?? 120,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt']) ?? DateTime.now()
          : DateTime.now(),
      chapters: (map['chapters'] as List<dynamic>?)
              ?.map((c) => CookbookChapter.fromJson(c as Map<String, dynamic>))
              .toList() ??
          const [],
      reviews: (map['reviews'] as List<dynamic>?)
              ?.map((r) => CookbookReview.fromJson(r as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}
