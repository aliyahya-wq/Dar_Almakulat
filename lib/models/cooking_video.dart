/// منصة الفيديو ومصدره
class VideoPlatform {
  VideoPlatform._();

  static const String youtube = 'youtube';
  static const String vimeo = 'vimeo';
  static const String facebook = 'facebook';
  static const String instagram = 'instagram';
  static const String tiktok = 'tiktok';
  static const String dailymotion = 'dailymotion';
  static const String direct = 'direct';
  static const String other = 'other';

  /// اكتشاف المنصة من الرابط
  static String detect(String url) {
    final u = url.trim().toLowerCase();
    if (u.contains('youtube.com') || u.contains('youtu.be')) return youtube;
    if (u.contains('vimeo.com')) return vimeo;
    if (u.contains('facebook.com') || u.contains('fb.watch')) return facebook;
    if (u.contains('instagram.com')) return instagram;
    if (u.contains('tiktok.com')) return tiktok;
    if (u.contains('dailymotion.com') || u.contains('dai.ly')) {
      return dailymotion;
    }
    if (RegExp(r'\.(mp4|webm|mov|m3u8|ogv|ogg)(\?|#|$)').hasMatch(u)) {
      return direct;
    }
    return other;
  }

  /// اسم عربي للعرض
  static String label(String provider) {
    switch (provider) {
      case youtube:
        return 'يوتيوب';
      case vimeo:
        return 'Vimeo';
      case facebook:
        return 'فيسبوك';
      case instagram:
        return 'إنستغرام';
      case tiktok:
        return 'تيك توك';
      case dailymotion:
        return 'Dailymotion';
      case direct:
        return 'رابط مباشر';
      default:
        return 'موقع خارجي';
    }
  }

  /// هل يمكن تشغيله داخل التطبيق مباشرة؟
  static bool canPlayInline(String provider) =>
      provider == direct || provider == 'upload';

  /// استخراج صورة مصغّرة من يوتيوب إن أمكن
  static String? youtubeThumbnail(String url) {
    final id = youtubeId(url);
    if (id == null) return null;
    return 'https://img.youtube.com/vi/$id/hqdefault.jpg';
  }

  /// استخراج معرّف فيديو يوتيوب
  static String? youtubeId(String url) {
    final u = Uri.tryParse(url.trim());
    if (u == null) return null;
    if (u.host.contains('youtu.be')) {
      return u.pathSegments.isNotEmpty ? u.pathSegments.first : null;
    }
    if (u.host.contains('youtube.com')) {
      final v = u.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
      if (u.pathSegments.length >= 2 &&
          (u.pathSegments.first == 'embed' ||
              u.pathSegments.first == 'shorts' ||
              u.pathSegments.first == 'live')) {
        return u.pathSegments[1];
      }
    }
    return null;
  }

  /// التحقق من صحة الرابط
  static bool isValidUrl(String url) {
    final u = Uri.tryParse(url.trim());
    return u != null &&
        u.hasScheme &&
        (u.scheme == 'http' || u.scheme == 'https') &&
        u.host.isNotEmpty;
  }
}

/// نموذج فيديو تعلم الطبخ
class CookingVideoModel {
  final String id;
  String chefId;
  String chefName;
  String title;
  String description;
  String category;
  String level;
  int durationMinutes;

  /// link | upload | local
  String sourceType;

  /// رابط الفيديو (خارجي أو رابط التخزين بعد الرفع) أو مسار محلي
  String videoUrl;
  String provider;
  String? thumbnailUrl;
  bool isApproved;
  bool isDeleted;
  int views;
  DateTime createdAt;
  DateTime updatedAt;

  CookingVideoModel({
    required this.id,
    required this.chefId,
    this.chefName = '',
    required this.title,
    this.description = '',
    this.category = 'أساسيات',
    this.level = 'مبتدئ',
    this.durationMinutes = 0,
    this.sourceType = 'link',
    required this.videoUrl,
    String? provider,
    this.thumbnailUrl,
    this.isApproved = true,
    this.isDeleted = false,
    this.views = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : provider = provider ?? VideoPlatform.detect(videoUrl),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isLocal => sourceType == 'local';
  bool get isUploaded => sourceType == 'upload';
  bool get canPlayInline =>
      isUploaded || isLocal || VideoPlatform.canPlayInline(provider);

  /// الصورة المصغّرة: المخزّنة، أو المستخرجة من يوتيوب
  String? get effectiveThumbnail {
    if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty) return thumbnailUrl;
    return VideoPlatform.youtubeThumbnail(videoUrl);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'chefId': chefId,
      'chefName': chefName,
      'title': title,
      'description': description,
      'category': category,
      'level': level,
      'durationMinutes': durationMinutes,
      'sourceType': sourceType,
      'videoUrl': videoUrl,
      'provider': provider,
      'thumbnailUrl': thumbnailUrl,
      'isApproved': isApproved,
      'isDeleted': isDeleted,
      'views': views,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CookingVideoModel.fromMap(Map<String, dynamic> map) {
    return CookingVideoModel(
      id: map['id'] ?? '',
      chefId: map['chefId'] ?? '',
      chefName: map['chefName'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? 'أساسيات',
      level: map['level'] ?? 'مبتدئ',
      durationMinutes: map['durationMinutes'] ?? 0,
      sourceType: map['sourceType'] ?? 'link',
      videoUrl: map['videoUrl'] ?? '',
      provider: map['provider'],
      thumbnailUrl: map['thumbnailUrl'],
      isApproved: map['isApproved'] ?? true,
      isDeleted: map['isDeleted'] ?? false,
      views: map['views'] ?? 0,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString())
          : null,
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString())
          : null,
    );
  }

  CookingVideoModel copyWith({
    String? id,
    String? chefId,
    String? chefName,
    String? title,
    String? description,
    String? category,
    String? level,
    int? durationMinutes,
    String? sourceType,
    String? videoUrl,
    String? provider,
    String? thumbnailUrl,
    bool? isApproved,
    bool? isDeleted,
    int? views,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CookingVideoModel(
      id: id ?? this.id,
      chefId: chefId ?? this.chefId,
      chefName: chefName ?? this.chefName,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      level: level ?? this.level,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      sourceType: sourceType ?? this.sourceType,
      videoUrl: videoUrl ?? this.videoUrl,
      provider: provider ?? this.provider,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      isApproved: isApproved ?? this.isApproved,
      isDeleted: isDeleted ?? this.isDeleted,
      views: views ?? this.views,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is CookingVideoModel && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'CookingVideoModel(id: $id, title: $title, provider: $provider)';
}
