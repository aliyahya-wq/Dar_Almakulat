class UserModel {
  final String id;
  String name;
  String email;
  String password;
  String phone;
  String? profileImage;
  String? bio;
  String role; // admin / chef / user
  bool isBanned;
  bool isVerified;
  DateTime createdAt;
  List<String> followersIds;
  List<String> followingChefIds;
  List<String> favoriteRecipeIds;
  List<String> viewHistoryIds;
  bool isDeleted;
  DateTime? deletedAt;

  bool get isSuperAdmin => role == 'super_admin';
  bool get isAdmin => role == 'admin' || role == 'super_admin';
  bool get isSecurityAdmin => role == 'security_admin' || role == 'security_investigator';
  bool get isSecurityInvestigator =>
      role == 'security_investigator' ||
      role == 'security_admin' ||
      role == 'admin' ||
      role == 'super_admin';
  bool get isChef => role == 'chef';
  bool get isNormalUser => role == 'user';

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.password = '',
    required this.phone,
    this.profileImage,
    this.bio,
    this.role = 'user',
    this.isBanned = false,
    this.isVerified = false,
    DateTime? createdAt,
    List<String>? followersIds,
    List<String>? followingChefIds,
    List<String>? favoriteRecipeIds,
    List<String>? viewHistoryIds,
    this.isDeleted = false,
    this.deletedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        followersIds = followersIds ?? [],
        followingChefIds = followingChefIds ?? [],
        favoriteRecipeIds = favoriteRecipeIds ?? [],
        viewHistoryIds = viewHistoryIds ?? [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      // password intentionally omitted - auth is handled by Supabase Auth
      'phone': phone,
      'profileImage': profileImage,
      'bio': bio,
      'role': role,
      'isBanned': isBanned,
      'isVerified': isVerified,
      'createdAt': createdAt.toIso8601String(),
      'followersIds': followersIds,
      'followingChefIds': followingChefIds,
      'favoriteRecipeIds': favoriteRecipeIds,
      'viewHistoryIds': viewHistoryIds,
      'isDeleted': isDeleted,
      'deletedAt': deletedAt?.toIso8601String(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      password: map['password'] ?? '',
      phone: map['phone'] ?? '',
      profileImage: map['profileImage'],
      bio: map['bio'],
      role: map['role'] ?? 'user',
      isBanned: map['isBanned'] ?? false,
      isVerified: map['isVerified'] ?? false,
      createdAt:
          map['createdAt'] != null ? DateTime.parse(map['createdAt']) : null,
      followersIds: List<String>.from(map['followersIds'] ?? []),
      followingChefIds: List<String>.from(map['followingChefIds'] ?? []),
      favoriteRecipeIds: List<String>.from(map['favoriteRecipeIds'] ?? []),
      viewHistoryIds: List<String>.from(map['viewHistoryIds'] ?? []),
      isDeleted: map['isDeleted'] ?? false,
      deletedAt: map['deletedAt'] != null ? DateTime.parse(map['deletedAt']) : null,
    );
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? password,
    String? phone,
    String? profileImage,
    String? bio,
    String? role,
    bool? isBanned,
    bool? isVerified,
    DateTime? createdAt,
    List<String>? followersIds,
    List<String>? followingChefIds,
    List<String>? favoriteRecipeIds,
    List<String>? viewHistoryIds,
    bool? isDeleted,
    DateTime? deletedAt,
    bool clearProfileImage = false,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      phone: phone ?? this.phone,
      profileImage: clearProfileImage ? null : (profileImage ?? this.profileImage),
      bio: bio ?? this.bio,
      role: role ?? this.role,
      isBanned: isBanned ?? this.isBanned,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      followersIds: followersIds ?? this.followersIds,
      followingChefIds: followingChefIds ?? this.followingChefIds,
      favoriteRecipeIds: favoriteRecipeIds ?? this.favoriteRecipeIds,
      viewHistoryIds: viewHistoryIds ?? this.viewHistoryIds,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  factory UserModel.empty() {
    return UserModel(
      id: '',
      name: '',
      email: '',
      password: '',
      phone: '',
      createdAt: DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'UserModel(id: $id, name: $name, email: $email, role: $role)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
