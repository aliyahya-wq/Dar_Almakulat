import 'dart:async';

import '../models/user.dart';
import 'local_storage_service.dart';

class AuthenticationService {
  static UserModel? currentUser;

  static late List<UserModel> _users;

  static late List<Map<String, String>> _followingRelationships;

  static Future<void> initialize() async {
    await LocalStorageService.initialize();

    final storedUsers = LocalStorageService.loadUsers();
    _users = storedUsers.isNotEmpty ? storedUsers : _defaultUsers();

    final storedRelationships =
        LocalStorageService.loadFollowingRelationships();
    _followingRelationships = storedRelationships.isNotEmpty
        ? storedRelationships
        : _defaultFollowingRelationships();

    final currentUserId = LocalStorageService.loadCurrentUserId();
    if (currentUserId != null) {
      try {
        currentUser = _users.firstWhere((u) => u.id == currentUserId);
      } catch (_) {
        currentUser = null;
      }
    }

    await _persistState();
  }

  static List<UserModel> _defaultUsers() => [
    UserModel(
      id: 'admin_001',
      name: 'المدير',
      email: 'admin@daralmakulat.com',
      phone: '0500000000',
      bio: 'مدير تطبيق دار المأكولات',
      role: 'super_admin',
      createdAt: DateTime(2024, 1, 1),
    ),
    UserModel(
      id: 'admin_002',
      name: 'مساعد المدير',
      email: 'subadmin@daralmakulat.com',
      phone: '0500000001',
      bio: 'مساعد مدير التطبيق',
      role: 'admin',
      createdAt: DateTime(2024, 1, 2),
    ),
    UserModel(
      id: 'chef_001',
      name: 'أم أحمد',
      email: 'umahmed@email.com',
      phone: '0551234567',
      // profileImage: 'assets/images/chefs/um_ahmed.jpg',
      bio: 'أم أحمد من الرياض، أحب الطبخ العربي الأصيل والتوابل الشرقية',
      role: 'chef',
      createdAt: DateTime(2024, 2, 1),
    ),
    UserModel(
      id: 'chef_002',
      name: 'الشيف خالد',
      email: 'khaled@email.com',
      phone: '0559876543',
      // profileImage: 'assets/images/chefs/khaled.jpg',
      bio: 'الشيف خالد متخصص في الأطباق الأردنية والخليجية التقليدية',
      role: 'chef',
      createdAt: DateTime(2024, 2, 15),
    ),
    UserModel(
      id: 'chef_003',
      name: 'سارة الطاهية',
      email: 'sara@email.com',
      phone: '0553456789',
      // profileImage: 'assets/images/chefs/sara.jpg',
      bio: 'سارة متخصصة في الحلويات العربية والغربية والمعجنات الحديثة',
      role: 'chef',
      createdAt: DateTime(2024, 3, 1),
    ),
    UserModel(
      id: 'chef_004',
      name: 'أبو مازن',
      email: 'abumazen@email.com',
      phone: '0557654321',
      // profileImage: 'assets/images/chefs/abu_mazen.jpg',
      bio: 'أبو مازن من نابلس، خبير في الطبخ الفلسطيني الأصيل والheritage',
      role: 'chef',
      createdAt: DateTime(2024, 3, 10),
    ),
    UserModel(
      id: 'user_001',
      name: 'محمد العلي',
      email: 'mohammed@email.com',
      phone: '0561112233',
      bio: 'عاشق للطعام العربي وأحب تجربة الوصفات الجديدة',
      role: 'user',
      createdAt: DateTime(2024, 4, 1),
    ),
    UserModel(
      id: 'user_002',
      name: 'فاطمة الزهراء',
      email: 'fatima@email.com',
      phone: '0564445566',
      bio: 'أحب طبخ الحلويات والتجربة في المطبخ',
      role: 'user',
      createdAt: DateTime(2024, 4, 15),
    ),
    UserModel(
      id: 'user_003',
      name: 'عمر الحربي',
      email: 'omar@email.com',
      phone: '0567778899',
      bio: 'مهتم بالطبخ الصحي والخضروات',
      role: 'user',
      createdAt: DateTime(2024, 5, 1),
    ),
  ];

  static List<Map<String, String>> _defaultFollowingRelationships() => [
    {'userId': 'user_001', 'chefId': 'chef_001'},
    {'userId': 'user_001', 'chefId': 'chef_002'},
    {'userId': 'user_002', 'chefId': 'chef_001'},
    {'userId': 'user_002', 'chefId': 'chef_003'},
    {'userId': 'user_003', 'chefId': 'chef_002'},
    {'userId': 'user_003', 'chefId': 'chef_004'},
  ];

  static Future<void> _persistState() async {
    await LocalStorageService.saveUsers(_users);
    await LocalStorageService.saveFollowingRelationships(
      _followingRelationships,
    );
    await LocalStorageService.saveCurrentUserId(currentUser?.id);
  }

  static UserModel register(
      String name, String email, String password, String phone) {
    final exists = _users.any(
      (u) => u.email.toLowerCase() == email.toLowerCase(),
    );
    if (exists) {
      throw Exception('البريد الإلكتروني مسجل بالفعل');
    }

    // كلمات المرور تُدار حصراً في Supabase Auth؛ لا تُخزَّن محلياً.
    final user = UserModel(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
      phone: phone,
      role: 'user',
    );
    _users.add(user);
    currentUser = user;
    unawaited(_persistState());
    return user;
  }

  static UserModel adminCreateUser(
      String name, String email, String password, String phone, String role) {
    if (currentUser?.isSuperAdmin != true) {
      throw Exception('غير مصرح لك بإضافة مستخدمين');
    }
    final exists = _users.any(
      (u) => u.email.toLowerCase() == email.toLowerCase(),
    );
    if (exists) {
      throw Exception('البريد الإلكتروني مسجل بالفعل');
    }

    // كلمات المرور تُدار حصراً في Supabase Auth؛ لا تُخزَّن محلياً.
    final user = UserModel(
      id: '${role}_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
      phone: phone,
      role: role,
    );
    _users.add(user);
    unawaited(_persistState());
    return user;
  }

  /// خدمة التخزين المحلية القديمة لا تتحقق من كلمات المرور.
  /// يجب استخدام [SupabaseService.login] لكل عمليات الدخول الحقيقية.
  static UserModel login(String email, String password) {
    throw UnsupportedError(
      'الدخول المحلي معطل؛ استخدم المصادقة السحابية (Supabase Auth)',
    );
  }

  static void logout() {
    currentUser = null;
    unawaited(_persistState());
  }

  static UserModel updateProfile(UserModel user) {
    final index = _users.indexWhere((u) => u.id == user.id);
    if (index == -1) {
      throw Exception('المستخدم غير موجود');
    }
    _users[index] = user;
    if (currentUser?.id == user.id) {
      currentUser = user;
    }
    unawaited(_persistState());
    return user;
  }

  static UserModel? getUserById(String id) {
    try {
      return _users.firstWhere((u) => u.id == id);
    } catch (_) {
      return null;
    }
  }

  static List<UserModel> getAllChefs() {
    return _users.where((u) => u.isChef).toList();
  }

  static void followChef(String chefId) {
    if (currentUser == null) throw Exception('يجب تسجيل الدخول أولاً');

    final alreadyFollowing = _followingRelationships.any(
      (r) => r['userId'] == currentUser!.id && r['chefId'] == chefId,
    );
    if (alreadyFollowing) {
      throw Exception('أنت تتابع هذا الشيف بالفعل');
    }

    _followingRelationships.add({
      'userId': currentUser!.id,
      'chefId': chefId,
    });

    final chefIndex = _users.indexWhere((u) => u.id == chefId);
    if (chefIndex != -1) {
      _users[chefIndex].followersIds.add(currentUser!.id);
    }

    final userIndex = _users.indexWhere((u) => u.id == currentUser!.id);
    if (userIndex != -1) {
      _users[userIndex].followingChefIds.add(chefId);
      currentUser = _users[userIndex];
    }
    unawaited(_persistState());
  }

  static void unfollowChef(String chefId) {
    if (currentUser == null) throw Exception('يجب تسجيل الدخول أولاً');

    _followingRelationships.removeWhere(
      (r) => r['userId'] == currentUser!.id && r['chefId'] == chefId,
    );

    final chefIndex = _users.indexWhere((u) => u.id == chefId);
    if (chefIndex != -1) {
      _users[chefIndex]
          .followersIds
          .removeWhere((id) => id == currentUser!.id);
    }

    final userIndex = _users.indexWhere((u) => u.id == currentUser!.id);
    if (userIndex != -1) {
      _users[userIndex].followingChefIds.removeWhere((id) => id == chefId);
      currentUser = _users[userIndex];
    }
    unawaited(_persistState());
  }

  static bool isFollowingChef(String chefId) {
    if (currentUser == null) return false;
    return _followingRelationships.any(
      (r) => r['userId'] == currentUser!.id && r['chefId'] == chefId,
    );
  }

  static List<UserModel> getAllUsers() {
    return List<UserModel>.from(_users);
  }

  static bool deleteUser(String id) {
    if (id == 'admin_001') {
      throw Exception('لا يمكن حذف حساب المدير');
    }
    final index = _users.indexWhere((u) => u.id == id);
    if (index == -1) return false;
    _users.removeAt(index);
    _followingRelationships.removeWhere(
      (r) => r['userId'] == id || r['chefId'] == id,
    );
    if (currentUser?.id == id) {
      currentUser = null;
    }
    unawaited(_persistState());
    return true;
  }

  static bool toggleUserBan(String id) {
    if (id == 'admin_001') {
      throw Exception('لا يمكن حظر حساب المدير');
    }
    final index = _users.indexWhere((u) => u.id == id);
    if (index == -1) return false;
    _users[index].isBanned = !_users[index].isBanned;
    if (currentUser?.id == id) {
      currentUser = null;
    }
    unawaited(_persistState());
    return true;
  }
}
