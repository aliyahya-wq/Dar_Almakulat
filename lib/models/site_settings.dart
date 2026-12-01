/// ============================================================================
/// نموذج بيانات التواصل والحسابات الاجتماعية للمنصة (Site Settings)
/// ============================================================================
/// صف واحد فقط في جدول `site_settings` بالمعرّف `site`، ويُدار بالكامل من
/// لوحة التحكم (بيانات التواصل + روابط إنستغرام/تيك توك/يوتيوب/فيسبوك/إكس).
///
/// القيم الافتراضية مؤقتة (روابط وهمية) إلى أن يتم تعديلها من لوحة التحكم.
/// ============================================================================
class SiteSettingsModel {
  final String id;
  final String contactEmail;
  final String contactPhone;
  final String whatsapp;
  final String supportHours;
  final String address;
  final String instagramUrl;
  final String tiktokUrl;
  final String youtubeUrl;
  final String facebookUrl;
  final String xUrl;
  final DateTime updatedAt;

  const SiteSettingsModel({
    this.id = 'site',
    required this.contactEmail,
    required this.contactPhone,
    required this.whatsapp,
    required this.supportHours,
    required this.address,
    required this.instagramUrl,
    required this.tiktokUrl,
    required this.youtubeUrl,
    required this.facebookUrl,
    required this.xUrl,
    required this.updatedAt,
  });

  /// إعدادات افتراضية ببيانات وروابط وهمية قابلة للتعديل من لوحة التحكم.
  factory SiteSettingsModel.defaults() {
    return SiteSettingsModel(
      contactEmail: 'support@daralmakulat.com',
      contactPhone: '+966500000000',
      whatsapp: '+966500000000',
      supportHours: 'يومياً من 9 صباحاً حتى 9 مساءً',
      address: 'الرياض، المملكة العربية السعودية',
      instagramUrl: 'https://instagram.com/daralmakulat',
      tiktokUrl: 'https://tiktok.com/@daralmakulat',
      youtubeUrl: 'https://youtube.com/@daralmakulat',
      facebookUrl: 'https://facebook.com/daralmakulat',
      xUrl: 'https://x.com/daralmakulat',
      updatedAt: DateTime.now(),
    );
  }

  factory SiteSettingsModel.fromMap(Map<String, dynamic> map) {
    final d = SiteSettingsModel.defaults();
    return SiteSettingsModel(
      id: map['id']?.toString() ?? 'site',
      contactEmail: _safe(map['contact_email'], d.contactEmail),
      contactPhone: _safe(map['contact_phone'], d.contactPhone),
      whatsapp: _safe(map['whatsapp'], d.whatsapp),
      supportHours: _safe(map['support_hours'], d.supportHours),
      address: _safe(map['address'], d.address),
      instagramUrl: _safe(map['instagram_url'], d.instagramUrl),
      tiktokUrl: _safe(map['tiktok_url'], d.tiktokUrl),
      youtubeUrl: _safe(map['youtube_url'], d.youtubeUrl),
      facebookUrl: _safe(map['facebook_url'], d.facebookUrl),
      xUrl: _safe(map['x_url'], d.xUrl),
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'contact_email': contactEmail,
      'contact_phone': contactPhone,
      'whatsapp': whatsapp,
      'support_hours': supportHours,
      'address': address,
      'instagram_url': instagramUrl,
      'tiktok_url': tiktokUrl,
      'youtube_url': youtubeUrl,
      'facebook_url': facebookUrl,
      'x_url': xUrl,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  /// قائمة موحّدة لروابط التواصل الاجتماعي لعرضها في التذييل وصفحة الإدارة.
  List<SiteSocialLink> get socialLinks => [
        SiteSocialLink(
          key: 'instagram',
          label: 'إنستغرام',
          url: instagramUrl,
        ),
        SiteSocialLink(
          key: 'tiktok',
          label: 'تيك توك',
          url: tiktokUrl,
        ),
        SiteSocialLink(
          key: 'youtube',
          label: 'يوتيوب',
          url: youtubeUrl,
        ),
        SiteSocialLink(
          key: 'facebook',
          label: 'فيسبوك',
          url: facebookUrl,
        ),
        SiteSocialLink(
          key: 'x',
          label: 'إكس (تويتر)',
          url: xUrl,
        ),
      ];

  SiteSettingsModel copyWith({
    String? id,
    String? contactEmail,
    String? contactPhone,
    String? whatsapp,
    String? supportHours,
    String? address,
    String? instagramUrl,
    String? tiktokUrl,
    String? youtubeUrl,
    String? facebookUrl,
    String? xUrl,
    DateTime? updatedAt,
  }) {
    return SiteSettingsModel(
      id: id ?? this.id,
      contactEmail: contactEmail ?? this.contactEmail,
      contactPhone: contactPhone ?? this.contactPhone,
      whatsapp: whatsapp ?? this.whatsapp,
      supportHours: supportHours ?? this.supportHours,
      address: address ?? this.address,
      instagramUrl: instagramUrl ?? this.instagramUrl,
      tiktokUrl: tiktokUrl ?? this.tiktokUrl,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      facebookUrl: facebookUrl ?? this.facebookUrl,
      xUrl: xUrl ?? this.xUrl,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static String _safe(dynamic value, String fallback) {
    final v = value?.toString().trim() ?? '';
    return v.isEmpty ? fallback : v;
  }
}

/// رابط تواصل اجتماعي واحد.
class SiteSocialLink {
  final String key;
  final String label;
  final String url;

  const SiteSocialLink({
    required this.key,
    required this.label,
    required this.url,
  });

  bool get isConfigured => url.trim().isNotEmpty;
}
