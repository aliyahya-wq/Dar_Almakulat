import '../config/app_version.dart';

/// نموذج بيانات إصدار تطبيق الهاتف وبيانات التحميل
class AppReleaseModel {
  final String id;
  final String version;
  final int buildNumber;
  final String fileUrl;
  final String fileName;
  final int fileSizeBytes;
  final String fileSizeDisplay;
  final String releaseNotes;
  final String minOsVersion;
  final bool isActive;
  final int downloadCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AppReleaseModel({
    required this.id,
    required this.version,
    required this.buildNumber,
    required this.fileUrl,
    required this.fileName,
    required this.fileSizeBytes,
    required this.fileSizeDisplay,
    required this.releaseNotes,
    required this.minOsVersion,
    required this.isActive,
    required this.downloadCount,
    required this.createdAt,
    required this.updatedAt,
  });

  /// إصدار افتراضي احتياطي
  factory AppReleaseModel.defaultRelease() {
    return AppReleaseModel(
      id: 'default-release',
      version: AppVersion.version,
      buildNumber: int.tryParse(AppVersion.buildNumber) ?? 2,
      // رابط الإصدار الحقيقي على GitHub؛ يُبقى كما هو حتى يُنشأ release جديد باسم هوية dar_almakulat.
      fileUrl: 'https://github.com/aliyahya-wq/maanaklna/releases/download/1.0.1/app-release.apk',
      fileName: 'dar-almakulat-v1.0.1.apk',
      fileSizeBytes: 68157440,
      fileSizeDisplay: '65.0 ميجابايت',
      releaseNotes: 'إصدار مستقر يتميز بسرعة عالية وتصميم دافئ لمجتمع مشاركة الطعام.',
      minOsVersion: 'Android 6.0 فما فوق',
      isActive: true,
      downloadCount: 0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  factory AppReleaseModel.fromMap(Map<String, dynamic> map) {
    return AppReleaseModel(
      id: map['id']?.toString() ?? '',
      version: map['version']?.toString() ?? AppVersion.version,
      buildNumber: (map['build_number'] as num?)?.toInt() ??
          int.tryParse(AppVersion.buildNumber) ??
          2,
      fileUrl: map['file_url']?.toString() ?? '',
      fileName: map['file_name']?.toString() ?? 'dar-almakulat-v1.0.1.apk',
      fileSizeBytes: (map['file_size_bytes'] as num?)?.toInt() ?? 68157440,
      fileSizeDisplay: map['file_size_display']?.toString() ?? '65.0 ميجابايت',
      releaseNotes: map['release_notes']?.toString() ?? '',
      minOsVersion: map['min_os_version']?.toString() ?? 'Android 6.0 فما فوق',
      isActive: map['is_active'] as bool? ?? true,
      downloadCount: (map['download_count'] as num?)?.toInt() ?? 0,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'version': version,
      'build_number': buildNumber,
      'file_url': fileUrl,
      'file_name': fileName,
      'file_size_bytes': fileSizeBytes,
      'file_size_display': fileSizeDisplay,
      'release_notes': releaseNotes,
      'min_os_version': minOsVersion,
      'is_active': isActive,
      'download_count': downloadCount,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  AppReleaseModel copyWith({
    String? id,
    String? version,
    int? buildNumber,
    String? fileUrl,
    String? fileName,
    int? fileSizeBytes,
    String? fileSizeDisplay,
    String? releaseNotes,
    String? minOsVersion,
    bool? isActive,
    int? downloadCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppReleaseModel(
      id: id ?? this.id,
      version: version ?? this.version,
      buildNumber: buildNumber ?? this.buildNumber,
      fileUrl: fileUrl ?? this.fileUrl,
      fileName: fileName ?? this.fileName,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      fileSizeDisplay: fileSizeDisplay ?? this.fileSizeDisplay,
      releaseNotes: releaseNotes ?? this.releaseNotes,
      minOsVersion: minOsVersion ?? this.minOsVersion,
      isActive: isActive ?? this.isActive,
      downloadCount: downloadCount ?? this.downloadCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// نموذج سجل عملية تحميل حقيقية للتطبيق
class AppDownloadLogModel {
  final String id;
  final String? releaseId;
  final DateTime downloadedAt;
  final String? deviceFingerprint;
  final String? ipAddress;
  final String platform;
  final String? userAgent;
  final String? userId;
  final String source;

  const AppDownloadLogModel({
    required this.id,
    this.releaseId,
    required this.downloadedAt,
    this.deviceFingerprint,
    this.ipAddress,
    required this.platform,
    this.userAgent,
    this.userId,
    required this.source,
  });

  factory AppDownloadLogModel.fromMap(Map<String, dynamic> map) {
    return AppDownloadLogModel(
      id: map['id']?.toString() ?? '',
      releaseId: map['release_id']?.toString(),
      downloadedAt: map['downloaded_at'] != null
          ? DateTime.tryParse(map['downloaded_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      deviceFingerprint: map['device_fingerprint']?.toString(),
      ipAddress: map['ip_address']?.toString(),
      platform: map['platform']?.toString() ?? 'Android',
      userAgent: map['user_agent']?.toString(),
      userId: map['user_id']?.toString(),
      source: map['source']?.toString() ?? 'web_home',
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'downloaded_at': downloadedAt.toIso8601String(),
      'platform': platform,
      'source': source,
    };
    if (releaseId != null) map['release_id'] = releaseId;
    if (deviceFingerprint != null) map['device_fingerprint'] = deviceFingerprint;
    if (ipAddress != null) map['ip_address'] = ipAddress;
    if (userAgent != null) map['user_agent'] = userAgent;
    if (userId != null) map['user_id'] = userId;
    return map;
  }
}
