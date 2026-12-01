import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart';
import '../models/recipe.dart';
import '../models/category.dart';
import '../models/comment.dart';
import '../models/report.dart';
import '../models/activity_log.dart';
import '../models/notification.dart';
import '../models/chat_request.dart';
import '../models/message.dart';
import '../models/cooking_video.dart';

String _generateId() {
  final now = DateTime.now().microsecondsSinceEpoch;
  final rand = Random().nextInt(99999);
  return '${now}_$rand';
}

class SupabaseService {
  static final SupabaseClient _client = Supabase.instance.client;

  static SupabaseClient get client => _client;

  static String get currentUid => _client.auth.currentUser?.id ?? '';

  static User? get authUser => _client.auth.currentUser;

  /// الحسابات التجريبية التي ما زالت بريدها المسجّل في Supabase Auth
  /// بالدومين القديم. نعرض للمستخدم البريد الجديد، ونترجمه هنا فقط عند
  /// استدعاء Supabase Auth حتى تبقى بيانات الدخول صالحة بعد التوحيد.
  static final RegExp _legacySeededEmail = RegExp(
    r'^(admin|subadmin|sec-admin|user(?:0\d{2}|[1-9]\d))@daralmakulat\.com$',
    caseSensitive: false,
  );

  static String _authEmailFor(String email) {
    final normalized = email.trim().toLowerCase();
    if (_legacySeededEmail.hasMatch(normalized)) {
      return normalized.replaceFirst('@daralmakulat.com', '@maanaklna.com');
    }
    return normalized;
  }

  // ═══════════════════════════════════════════
  // المصادقة (Auth)
  // ═══════════════════════════════════════════

  static String _handleAuthError(dynamic e) {
    if (e is AuthException) {
      switch (e.message) {
        case 'Invalid login credentials':
          return 'البريد الإلكتروني أو كلمة المرور غير صحيحة';
        case 'User not found':
          return 'لا يوجد مستخدم بهذا البريد الإلكتروني';
        case 'Email not confirmed':
          return 'البريد الإلكتروني غير مؤكد بعد';
        case 'Rate limit exceeded':
          return 'محاولات كثيرة جداً. يرجى الانتظار قليلاً';
        case 'Password should be at least 6 characters':
          return 'كلمة المرور ضعيفة. يرجى استخدام 6 أحرف على الأقل';
        case 'A user with this email already registered':
          return 'البريد الإلكتروني مستخدم بالفعل';
        case 'Signup requires a valid password':
          return 'كلمة المرور مطلوبة';
        case 'User already registered':
          return 'البريد الإلكتروني مسجل بالفعل';
        case 'Invalid email':
          return 'البريد الإلكتروني غير صالح';
        case 'Email rate limit exceeded':
          return 'تم تجاوز الحد المسموح لإرسال البريد. يرجى الانتظار';
        default:
          return e.message;
      }
    }
    return 'حدث خطأ غير متوقع. يرجى المحاولة لاحقاً';
  }

  static Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    String role = 'user',
    String? bio,
    String? profileImage,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
      );

      final uid = response.user?.id;
      if (uid == null) {
        throw Exception('فشل إنشاء الحساب');
      }

      final now = DateTime.now();

      final userModel = UserModel(
        id: uid,
        name: name,
        email: email,
        phone: phone,
        bio: bio,
        role: role,
        profileImage: profileImage,
        createdAt: now,
      );

      await _client.from('profiles').insert(userModel.toMap());

      return userModel;
    } on AuthException catch (e) {
      throw Exception(_handleAuthError(e));
    }
  }

  static Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: _authEmailFor(email),
        password: password,
      );

      final uid = response.user?.id;
      if (uid == null) {
        throw Exception('فشل تسجيل الدخول');
      }

      var data = await _client
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();

      // إذا لم يوجد profile، أنشئه تلقائياً كـ user عادي فقط.
      // لا يُشتق أي دور إداري من البريد الإلكتروني: الصلاحيات تُمنح صراحةً
      // بواسطة مسؤول مصادق عليه في جدول profiles.
      if (data == null) {
        final now = DateTime.now().toIso8601String();
        const role = 'user';
        final newProfile = {
          'id': uid,
          'name': email.split('@')[0],
          'email': email,
          'phone': '',
          'role': role,
          'isBanned': false,
          'isVerified': true,
          'createdAt': now,
          'followersIds': [],
          'followingChefIds': [],
          'favoriteRecipeIds': [],
          'viewHistoryIds': [],
        };
        await _client.from('profiles').insert(newProfile);
        data = newProfile;
      }

      final userModel = UserModel.fromMap(data);

      if (userModel.isBanned) {
        await _client.auth.signOut();
        throw Exception('تم حظر هذا الحساب');
      }

      return userModel;
    } on AuthException catch (e) {
      throw Exception(_handleAuthError(e));
    }
  }

  static Future<void> logout() async {
    await _client.auth.signOut();
  }

  static Future<UserModel?> getCurrentUser() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return null;

      final data = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) return null;

      return UserModel.fromMap(data);
    } catch (_) {
      return null;
    }
  }

  static Future<UserModel?> getUserById(String uid) async {
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();

      if (data == null) return null;
      return UserModel.fromMap(data);
    } catch (_) {
      return null;
    }
  }

  static Future<UserModel> updateProfile(UserModel user) async {
    await _client.from('profiles').update(user.toMap()).eq('id', user.id);
    return user;
  }

  static Future<String> uploadProfileImage(String uid, Uint8List bytes, String fileName) async {
    final ext = fileName.contains('.') ? fileName.split('.').last : 'jpg';
    // مسار فريد لكل رفع حتى يمكن تغيير الصورة في أي وقت دون تعارض
    final path =
        'profile_images/$uid/${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _client.storage.from('profiles').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        );
    final url = _client.storage.from('profiles').getPublicUrl(path);

    await _client.from('profiles').update({'profileImage': url}).eq('id', uid);

    return url;
  }

  static Future<void> setProfileImage(String uid, String imagePath) async {
    await _client.from('profiles').update({'profileImage': imagePath}).eq('id', uid);
  }

  static Future<List<UserModel>> getAllChefs() async {
    final data = await _client
        .from('profiles')
        .select()
        .eq('role', 'chef') as List<dynamic>;

    return data.map((e) => UserModel.fromMap(e)).toList();
  }

  static Future<List<UserModel>> getAllUsers() async {
    final data = await _client
        .from('profiles')
        .select()
        .eq('isDeleted', false) as List<dynamic>;

    return data.map((e) => UserModel.fromMap(e)).toList();
  }

  static Future<List<UserModel>> getDeletedUsers() async {
    final data = await _client
        .from('profiles')
        .select()
        .eq('isDeleted', true) as List<dynamic>;

    return data.map((e) => UserModel.fromMap(e)).toList();
  }

  static Future<bool> deleteUser(String uid) async {
    try {
      await _client
          .from('profiles')
          .update({'isDeleted': true, 'deletedAt': DateTime.now().toIso8601String()})
          .eq('id', uid);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> restoreUser(String uid) async {
    try {
      await _client
          .from('profiles')
          .update({'isDeleted': false, 'deletedAt': null})
          .eq('id', uid);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> changeUserRole(String uid, String newRole) async {
    try {
      await _client
          .from('profiles')
          .update({'role': newRole})
          .eq('id', uid);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> toggleUserBan(String uid) async {
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();

      if (data == null) return false;

      final currentBanned = data['isBanned'] ?? false;
      await _client
          .from('profiles')
          .update({'isBanned': !currentBanned})
          .eq('id', uid);

      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> followChef(String chefId) async {
    final uid = currentUid;
    if (uid.isEmpty) throw Exception('يجب تسجيل الدخول أولاً');
    if (uid == chefId) throw Exception('لا يمكنك متابعة حسابك الشخصي');

    final myData = await _client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();
    final chefData = await _client
        .from('profiles')
        .select()
        .eq('id', chefId)
        .maybeSingle();

    if (myData == null || chefData == null) {
      throw Exception('تعذر العثور على بيانات المستخدم أو الشيف');
    }

    final myFollowing = List<String>.from(myData['followingChefIds'] ?? []);
    final chefFollowers = List<String>.from(chefData['followersIds'] ?? []);

    if (!myFollowing.contains(chefId)) {
      myFollowing.add(chefId);
    }
    if (!chefFollowers.contains(uid)) {
      chefFollowers.add(uid);
    }

    await _client
        .from('profiles')
        .update({'followingChefIds': myFollowing})
        .eq('id', uid);
    await _client
        .from('profiles')
        .update({'followersIds': chefFollowers})
        .eq('id', chefId);

    // إرسال إشعار للشيف بمتابع جديد
    try {
      final myName = myData['name'] ?? 'مستخدم';
      await addNotification(NotificationModel(
        id: _generateId(),
        userId: chefId,
        type: NotificationType.newFollower,
        title: 'متابع جديد! 🎉',
        body: 'قام $myName بمتابعتك',
        relatedUserId: uid,
      ));
    } catch (_) {}
  }

  static Future<void> unfollowChef(String chefId) async {
    final uid = currentUid;
    if (uid.isEmpty) throw Exception('يجب تسجيل الدخول أولاً');

    final myData = await _client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();
    final chefData = await _client
        .from('profiles')
        .select()
        .eq('id', chefId)
        .maybeSingle();

    if (myData == null || chefData == null) return;

    final myFollowing = List<String>.from(myData['followingChefIds'] ?? []);
    final chefFollowers = List<String>.from(chefData['followersIds'] ?? []);

    myFollowing.remove(chefId);
    chefFollowers.remove(uid);

    await _client
        .from('profiles')
        .update({'followingChefIds': myFollowing})
        .eq('id', uid);
    await _client
        .from('profiles')
        .update({'followersIds': chefFollowers})
        .eq('id', chefId);
  }

  static Future<bool> isFollowingChef(String chefId) async {
    final uid = currentUid;
    if (uid.isEmpty) return false;

    try {
      final data = await _client
          .from('profiles')
          .select('followingChefIds')
          .eq('id', uid)
          .maybeSingle();

      if (data == null) return false;

      final following = List<String>.from(data['followingChefIds'] ?? []);
      return following.contains(chefId);
    } catch (_) {
      return false;
    }
  }

  // ═══════════════════════════════════════════
  // استعادة كلمة المرور (Password Reset)
  // ═══════════════════════════════════════════

  /// إرسال بريد استعادة كلمة المرور
  static Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(_authEmailFor(email));
    } on AuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception('تعذر إرسال بريد الاستعادة. تحقق من صحة البريد الإلكتروني');
    }
  }

  /// التحقق من رمز الاستعادة OTP
  static Future<void> verifyPasswordResetOTP({
    required String email,
    required String token,
  }) async {
    try {
      await _client.auth.verifyOTP(
        email: _authEmailFor(email),
        token: token,
        type: OtpType.recovery,
      );
    } on AuthException catch (e) {
      throw Exception(_handleAuthError(e));
    }
  }

  /// تحديث كلمة المرور للمستخدم المسجل حالياً أو أثناء الاستعادة
  static Future<void> updatePassword(String newPassword) async {
    try {
      await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      // كلمات المرور تُدار حصراً داخل Supabase Auth؛ لا تُخزَّن في profiles.
    } on AuthException catch (e) {
      throw Exception(_handleAuthError(e));
    }
  }

  /// إعادة تعيين كلمة المرور برمز التحقق OTP
  static Future<void> resetPasswordWithOTP({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    try {
      await _client.auth.verifyOTP(
        email: _authEmailFor(email),
        token: token,
        type: OtpType.recovery,
      );
      await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      // كلمات المرور تُدار حصراً داخل Supabase Auth؛ لا تُخزَّن في profiles.
    } on AuthException catch (e) {
      throw Exception(_handleAuthError(e));
    }
  }

  // ═══════════════════════════════════════════
  // الوصفات (Recipes)
  // ═══════════════════════════════════════════

  static Future<RecipeModel> addRecipe(RecipeModel recipe) async {
    final data = recipe.toMap();
    data.remove('id');
    data['id'] = _generateId();
    lastSaleDataDropped = false;
    try {
      await _client.from('recipes').insert(data);
    } on PostgrestException catch (e) {
      if (_isMissingColumnError(e)) {
        // قاعدة البيانات لا تحتوي أعمدة البيع بعد — احفظ الوصفة الأساسية
        lastSaleDataDropped = true;
        final fallback = _withoutSaleColumns(Map<String, dynamic>.from(data));
        await _client.from('recipes').insert(fallback);
      } else {
        rethrow;
      }
    }
    return recipe.copyWith(id: data['id']);
  }

  static Future<RecipeModel> updateRecipe(RecipeModel recipe) async {
    final updated = recipe.copyWith(updatedAt: DateTime.now());
    lastSaleDataDropped = false;
    try {
      await _client.from('recipes').update(updated.toMap()).eq('id', recipe.id);
    } on PostgrestException catch (e) {
      if (_isMissingColumnError(e)) {
        lastSaleDataDropped = true;
        final fallback =
            _withoutSaleColumns(Map<String, dynamic>.from(updated.toMap()));
        await _client.from('recipes').update(fallback).eq('id', recipe.id);
      } else {
        rethrow;
      }
    }
    return updated;
  }

  /// هل فشل آخر حفظ وصفة لأن أعمدة البيع غير موجودة في قاعدة البيانات؟
  static bool lastSaleDataDropped = false;

  static bool _isMissingColumnError(PostgrestException e) {
    final msg = e.message.toLowerCase();
    return e.code == '42703' ||
        msg.contains('does not exist') ||
        msg.contains('column') && msg.contains('not found');
  }

  static Map<String, dynamic> _withoutSaleColumns(Map<String, dynamic> data) {
    data.remove('isForSale');
    data.remove('showIngredientsAndSteps');
    data.remove('price');
    data.remove('currency');
    return data;
  }

  /// فحص جاهزية أعمدة البيع في قاعدة البيانات (مع تخزين النتيجة مؤقتاً)
  static bool? _saleSchemaReady;
  static Future<bool> isSaleSchemaReady({bool force = false}) async {
    if (_saleSchemaReady != null && !force) return _saleSchemaReady!;
    try {
      await _client
          .from('recipes')
          .select('isForSale, price, currency')
          .limit(1);
      _saleSchemaReady = true;
    } catch (_) {
      _saleSchemaReady = false;
    }
    return _saleSchemaReady!;
  }

  static Future<bool> toggleRecipeApproval(String id) async {
    try {
      final data = await _client
          .from('recipes')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (data == null) return false;

      final currentApproved = data['isApproved'] ?? false;
      await _client
          .from('recipes')
          .update({'isApproved': !currentApproved, 'updatedAt': DateTime.now().toIso8601String()})
          .eq('id', id);

      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> deleteRecipe(String id) async {
    try {
      await _client
          .from('recipes')
          .update({'isDeleted': true, 'deletedAt': DateTime.now().toIso8601String(), 'updatedAt': DateTime.now().toIso8601String()})
          .eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<RecipeModel>> getRecipes() async {
    final data = await _client
        .from('recipes')
        .select()
        .eq('isDeleted', false)
        .eq('isApproved', true)
        .order('createdAt', ascending: false) as List<dynamic>;

    return data.map((e) => RecipeModel.fromMap(e)).toList();
  }

  static Future<List<RecipeModel>> getRecipesByCategory(
      String categoryId) async {
    final data = await _client
        .from('recipes')
        .select()
        .eq('categoryId', categoryId)
        .eq('isDeleted', false)
        .eq('isApproved', true) as List<dynamic>;

    return data.map((e) => RecipeModel.fromMap(e)).toList();
  }

  static Future<RecipeModel?> getRecipeById(String id) async {
    try {
      final data = await _client
          .from('recipes')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (data == null) return null;
      return RecipeModel.fromMap(data);
    } catch (_) {
      return null;
    }
  }

  static Future<List<RecipeModel>> searchRecipes(String query) async {
    final q = query.toLowerCase();
    final data = await _client
        .from('recipes')
        .select()
        .eq('isDeleted', false)
        .eq('isApproved', true) as List<dynamic>;

    final recipes = data.map((e) => RecipeModel.fromMap(e)).toList();

    return recipes.where((r) {
      final matchTitle = r.title.toLowerCase().contains(q);
      final matchDesc = r.description.toLowerCase().contains(q);
      final matchIngredients =
          r.ingredients.any((i) => i.toLowerCase().contains(q));
      return matchTitle || matchDesc || matchIngredients;
    }).toList();
  }

  static Future<List<RecipeModel>> getRecipesByChef(String chefId, {bool onlyApproved = true}) async {
    var query = _client
        .from('recipes')
        .select()
        .eq('chefId', chefId)
        .eq('isDeleted', false);

    if (onlyApproved) {
      query = query.eq('isApproved', true);
    }

    final data = await query as List<dynamic>;
    return data.map((e) => RecipeModel.fromMap(e)).toList();
  }

  static Future<List<RecipeModel>> getAllRecipesForAdmin() async {
    final data = await _client
        .from('recipes')
        .select()
        .eq('isDeleted', false) as List<dynamic>;
    return data.map((e) => RecipeModel.fromMap(e)).toList();
  }

  // ═══════════════════════════════════════════
  // الإعجابات
  // ═══════════════════════════════════════════

  static Future<void> likeRecipe(String recipeId, String userId) async {
    final data = await _client
        .from('recipes')
        .select()
        .eq('id', recipeId)
        .single();

    final likedBy = List<String>.from(data['likedByUserIds'] ?? []);
    if (!likedBy.contains(userId)) {
      likedBy.add(userId);
      await _client.from('recipes').update({'likedByUserIds': likedBy}).eq('id', recipeId);
    }
  }

  static Future<void> unlikeRecipe(String recipeId, String userId) async {
    final data = await _client
        .from('recipes')
        .select()
        .eq('id', recipeId)
        .single();

    final likedBy = List<String>.from(data['likedByUserIds'] ?? []);
    likedBy.remove(userId);
    await _client.from('recipes').update({'likedByUserIds': likedBy}).eq('id', recipeId);
  }

  // ═══════════════════════════════════════════
  // التقييم
  // ═══════════════════════════════════════════

  static Future<void> rateRecipe(
      String recipeId, String userId, double rating) async {
    final ratingsData = await _client
        .from('ratings')
        .select()
        .eq('recipeId', recipeId)
        .eq('userId', userId) as List<dynamic>;

    for (final r in ratingsData) {
      await _client.from('ratings').delete().eq('id', r['id']);
    }

    await _client.from('ratings').insert({
      'id': _generateId(),
      'recipeId': recipeId,
      'userId': userId,
      'rating': rating,
      'createdAt': DateTime.now().toIso8601String(),
    });

    final allRatings = await _client
        .from('ratings')
        .select()
        .eq('recipeId', recipeId) as List<dynamic>;

    if (allRatings.isNotEmpty) {
      double total = 0;
      for (final r in allRatings) {
        total += (r['rating'] as num).toDouble();
      }
      final avg = total / allRatings.length;

      await _client.from('recipes').update({'averageRating': avg}).eq('id', recipeId);
    }
  }

  // ═══════════════════════════════════════════
  // التعليقات
  // ═══════════════════════════════════════════

  static Future<CommentModel> addComment(CommentModel comment) async {
    final data = comment.toMap();
    data.remove('id');
    data['id'] = _generateId();
    await _client.from('comments').insert(data);
    return comment.copyWith(id: data['id']);
  }

  static Future<bool> deleteComment(String id) async {
    try {
      await _client
          .from('comments')
          .update({'isDeleted': true, 'deletedAt': DateTime.now().toIso8601String()})
          .eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> restoreComment(String id) async {
    try {
      await _client
          .from('comments')
          .update({'isDeleted': false, 'deletedAt': null})
          .eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<CommentModel>> getCommentsByRecipe(String recipeId) async {
    final data = await _client
        .from('comments')
        .select()
        .eq('recipeId', recipeId)
        .eq('isDeleted', false)
        .order('createdAt', ascending: false) as List<dynamic>;

    return data.map((e) => CommentModel.fromMap(e)).toList();
  }

  /// جلب كل التعليقات في استعلام واحد (بدلاً من حلقات N+1 لكل وصفة)
  static Future<List<CommentModel>> getAllVisibleComments() async {
    try {
      final data = await _client
          .from('comments')
          .select()
          .eq('isDeleted', false)
          .order('createdAt', ascending: false) as List<dynamic>;
      return data.map((e) => CommentModel.fromMap(e)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> addReply(String commentId, ReplyModel reply) async {
    final data = await _client
        .from('comments')
        .select()
        .eq('id', commentId)
        .single();

    final replies = List<Map<String, dynamic>>.from(data['replies'] ?? []);
    replies.add(reply.toMap());
    await _client.from('comments').update({'replies': replies}).eq('id', commentId);
  }

  static Future<bool> deleteReply(String commentId, String replyId) async {
    try {
      final data = await _client
          .from('comments')
          .select()
          .eq('id', commentId)
          .maybeSingle();

      if (data == null) return false;

      final replies = List<Map<String, dynamic>>.from(data['replies'] ?? []);
      replies.removeWhere((r) => r['id'] == replyId);

      await _client.from('comments').update({'replies': replies}).eq('id', commentId);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ═══════════════════════════════════════════
  // التصنيفات
  // ═══════════════════════════════════════════

  static Future<CategoryModel> addCategory(CategoryModel category) async {
    try {
      final data = category.toMap();
      data.remove('id');
      data['id'] = _generateId();
      await _client.from('categories').insert(data);
      return category.copyWith(id: data['id']);
    } catch (e) {
      debugPrint('خطأ في إضافة تصنيف: $e');
      final msg = e.toString();
      if (msg.contains('relation "categories" does not exist')) {
        throw Exception('جدول التصنيفات غير موجود في قاعدة البيانات. يرجى تنفيذ ملف supabase_schema.sql في SQL Editor');
      }
      if (msg.contains('duplicate key') || msg.contains('unique constraint')) {
        throw Exception('يوجد تصنيف بنفس الاسم بالفعل');
      }
      throw Exception('حدث خطأ أثناء إضافة التصنيف: ${e.toString().replaceAll('Exception: ', '')}');
    }
  }

  static Future<CategoryModel> updateCategory(CategoryModel category) async {
    try {
      await _client
          .from('categories')
          .update(category.toMap())
          .eq('id', category.id);
      return category;
    } catch (e) {
      debugPrint('خطأ في تحديث تصنيف: $e');
      throw Exception('حدث خطأ أثناء تحديث التصنيف: ${e.toString().replaceAll('Exception: ', '')}');
    }
  }

  static Future<bool> deleteCategory(String id) async {
    try {
      await _client
          .from('categories')
          .update({'isDeleted': true, 'deletedAt': DateTime.now().toIso8601String()})
          .eq('id', id);
      return true;
    } catch (e) {
      debugPrint('خطأ في حذف تصنيف: $e');
      return false;
    }
  }

  static Future<bool> restoreCategory(String id) async {
    try {
      await _client
          .from('categories')
          .update({'isDeleted': false, 'deletedAt': null})
          .eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<CategoryModel>> getAllCategories() async {
    final data = await _client
        .from('categories')
        .select()
        .eq('isDeleted', false) as List<dynamic>;
    return data.map((e) => CategoryModel.fromMap(e)).toList();
  }

  static Future<List<CategoryModel>> getDeletedCategories() async {
    final data = await _client
        .from('categories')
        .select()
        .eq('isDeleted', true) as List<dynamic>;
    return data.map((e) => CategoryModel.fromMap(e)).toList();
  }

  static Future<CategoryModel?> getCategoryById(String id) async {
    try {
      final data = await _client
          .from('categories')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (data == null) return null;
      return CategoryModel.fromMap(data);
    } catch (_) {
      return null;
    }
  }

  // ═══════════════════════════════════════════
  // البلاغات
  // ═══════════════════════════════════════════

  static Future<ReportModel> addReport(ReportModel report) async {
    final data = report.toMap();
    data.remove('id');
    data['id'] = _generateId();
    await _client.from('reports').insert(data);
    return report.copyWith(id: data['id']);
  }

  static Future<List<ReportModel>> getAllReports() async {
    final data = await _client.from('reports').select() as List<dynamic>;
    return data.map((e) => ReportModel.fromMap(e)).toList();
  }

  static Future<bool> resolveReport(String id) async {
    try {
      await _client
          .from('reports')
          .update({
            'status': 'resolved',
            'resolvedAt': DateTime.now().toIso8601String(),
          })
          .eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> dismissReport(String id) async {
    try {
      await _client
          .from('reports')
          .update({
            'status': 'dismissed',
            'resolvedAt': DateTime.now().toIso8601String(),
          })
          .eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ═══════════════════════════════════════════
  // سلة المحذوفات
  // ═══════════════════════════════════════════

  static Future<List<RecipeModel>> getTrashRecipes() async {
    final data = await _client
        .from('recipes')
        .select()
        .eq('isDeleted', true)
        .order('updatedAt', ascending: false) as List<dynamic>;

    return data.map((e) => RecipeModel.fromMap(e)).toList();
  }

  static Future<List<CommentModel>> getDeletedComments() async {
    final data = await _client
        .from('comments')
        .select()
        .eq('isDeleted', true)
        .order('createdAt', ascending: false) as List<dynamic>;

    return data.map((e) => CommentModel.fromMap(e)).toList();
  }

  static Future<bool> restoreRecipe(String id) async {
    try {
      await _client
          .from('recipes')
          .update({
            'isDeleted': false,
            'updatedAt': DateTime.now().toIso8601String(),
          })
          .eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> permanentDeleteRecipe(String id) async {
    try {
      await _client.from('recipes').delete().eq('id', id);

      for (final table in ['comments', 'ratings', 'reports', 'visits']) {
        final rows = await _client
            .from(table)
            .select()
            .eq('recipeId', id) as List<dynamic>;
        for (final r in rows) {
          await _client.from(table).delete().eq('id', r['id']);
        }
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  // ═══════════════════════════════════════════
  // سجل النشاطات
  // ═══════════════════════════════════════════

  static Future<void> addLog(ActivityLogModel log) async {
    try {
      await _client.from('activity_logs').insert(log.toMap());
    } catch (_) {
      // Silent fail - logging should never crash the app
    }
  }

  static Future<List<ActivityLogModel>> getAllLogs() async {
    final data = await _client
        .from('activity_logs')
        .select()
        .order('createdAt', ascending: false) as List<dynamic>;

    return data.map((e) => ActivityLogModel.fromMap(e)).toList();
  }

  // ═══════════════════════════════════════════
  // الإشعارات
  // ═══════════════════════════════════════════

  static Future<void> addNotification(NotificationModel notification) async {
    try {
      final data = notification.toMap()..remove('id');
      data['id'] = _generateId();
      await _client.from('notifications').insert(data);
    } catch (_) {}
  }

  static Future<List<NotificationModel>> getUserNotifications(String userId) async {
    try {
      final data = await _client
          .from('notifications')
          .select()
          .eq('userId', userId)
          .order('createdAt', ascending: false) as List<dynamic>;
      return data.map((e) => NotificationModel.fromMap(e)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _client.from('notifications').update({'isRead': true}).eq('id', notificationId);
    } catch (_) {}
  }

  static Future<void> markAllNotificationsAsRead(String userId) async {
    try {
      await _client.from('notifications').update({'isRead': true}).eq('userId', userId).eq('isRead', false);
    } catch (_) {}
  }

  static Future<int> getUnreadNotificationsCount(String userId) async {
    try {
      final data = await _client
          .from('notifications')
          .select('id')
          .eq('userId', userId)
          .eq('isRead', false) as List<dynamic>;
      return data.length;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> deleteNotification(String notificationId) async {
    try {
      await _client.from('notifications').delete().eq('id', notificationId);
    } catch (_) {}
  }

  // ═══════════════════════════════════════════
  // طلبات المحادثة والرسائل
  // ═══════════════════════════════════════════

  static Future<ChatRequestModel> sendChatRequest(String senderId, String receiverId) async {
    // التحقق مما إذا كان هناك طلب سابق
    final existing = await getPendingChatRequest(senderId, receiverId);
    if (existing != null) return existing;

    final accepted = await getAcceptedConversationBetween(senderId, receiverId);
    if (accepted != null) return accepted;

    final id = _generateId();
    final request = ChatRequestModel(
      id: id,
      senderId: senderId,
      receiverId: receiverId,
      status: 'pending',
    );
    await _client.from('chat_requests').insert(request.toMap());

    // إرسال إشعار للمستلم بطلب مراسلة جديد
    try {
      final sender = await getUserById(senderId);
      final senderName = sender?.name ?? 'مستخدم';
      await addNotification(NotificationModel(
        id: _generateId(),
        userId: receiverId,
        type: NotificationType.chatRequest,
        title: 'طلب مراسلة جديد 💬',
        body: 'أرسل لك $senderName طلب محادثة خاص',
        relatedUserId: senderId,
      ));
    } catch (_) {}

    return request;
  }

  static Future<ChatRequestModel?> getPendingChatRequest(String senderId, String receiverId) async {
    try {
      final data = await _client
          .from('chat_requests')
          .select()
          .eq('senderId', senderId)
          .eq('receiverId', receiverId)
          .eq('status', 'pending')
          .maybeSingle();
      if (data == null) return null;
      return ChatRequestModel.fromMap(data);
    } catch (_) {
      return null;
    }
  }

  static Future<List<ChatRequestModel>> getPendingRequestsForUser(String userId) async {
    try {
      final data = await _client
          .from('chat_requests')
          .select()
          .eq('receiverId', userId)
          .eq('status', 'pending')
          .order('createdAt', ascending: false) as List<dynamic>;
      return data.map((e) => ChatRequestModel.fromMap(e)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<ChatRequestModel>> getAcceptedConversations(String userId) async {
    try {
      final data = await _client
          .from('chat_requests')
          .select()
          .or('senderId.eq.$userId,receiverId.eq.$userId')
          .eq('status', 'accepted')
          .order('createdAt', ascending: false) as List<dynamic>;
      return data.map((e) => ChatRequestModel.fromMap(e)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> respondToChatRequest(String requestId, String newStatus) async {
    await _client.from('chat_requests').update({'status': newStatus}).eq('id', requestId);

    // إرسال إشعار لصاحب الطلب
    try {
      final reqData = await _client.from('chat_requests').select().eq('id', requestId).maybeSingle();
      if (reqData != null) {
        final senderId = reqData['senderId'] as String;
        final receiverId = reqData['receiverId'] as String;
        final receiver = await getUserById(receiverId);
        final receiverName = receiver?.name ?? 'الشيف';

        if (newStatus == 'accepted') {
          await addNotification(NotificationModel(
            id: _generateId(),
            userId: senderId,
            type: NotificationType.chatRequestAccepted,
            title: 'تم قبول طلب المراسلة! 🎉',
            body: 'وافق $receiverName على طلب المراسلة، يمكنك الآن بدء المحادثة',
            relatedUserId: receiverId,
          ));
        } else if (newStatus == 'rejected') {
          await addNotification(NotificationModel(
            id: _generateId(),
            userId: senderId,
            type: NotificationType.chatRequestRejected,
            title: 'تم رفض طلب المراسلة',
            body: 'رفض $receiverName طلب المراسلة الخاص بك',
            relatedUserId: receiverId,
          ));
        }
      }
    } catch (_) {}
  }

  static Future<void> sendMessage(MessageModel message) async {
    final data = message.toMap()..remove('id');
    data['id'] = _generateId();
    await _client.from('messages').insert(data);

    // إرسال إشعار للطرف الآخر في المحادثة
    try {
      final convData = await _client
          .from('chat_requests')
          .select()
          .eq('id', message.conversationId)
          .maybeSingle();

      if (convData != null) {
        final conv = ChatRequestModel.fromMap(convData);
        final receiverId = conv.senderId == message.senderId ? conv.receiverId : conv.senderId;
        final sender = await getUserById(message.senderId);
        final senderName = sender?.name ?? 'مستخدم';

        await addNotification(NotificationModel(
          id: _generateId(),
          userId: receiverId,
          type: NotificationType.update,
          title: 'رسالة جديدة من $senderName 💬',
          body: message.text,
          relatedUserId: message.senderId,
        ));
      }
    } catch (_) {}
  }

  static Future<List<MessageModel>> getConversationMessages(String conversationId) async {
    try {
      final data = await _client
          .from('messages')
          .select()
          .eq('conversationId', conversationId)
          .order('createdAt', ascending: true) as List<dynamic>;
      return data.map((e) => MessageModel.fromMap(e)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<MessageModel?> getLastMessage(String conversationId) async {
    try {
      final data = await _client
          .from('messages')
          .select()
          .eq('conversationId', conversationId)
          .order('createdAt', ascending: false)
          .limit(1) as List<dynamic>;
      if (data.isEmpty) return null;
      return MessageModel.fromMap(data.first);
    } catch (_) {
      return null;
    }
  }

  static Future<int> getUnreadMessageCount(String conversationId, String userId) async {
    try {
      final data = await _client
          .from('messages')
          .select('id')
          .eq('conversationId', conversationId)
          .eq('isRead', false)
          .neq('senderId', userId) as List<dynamic>;
      return data.length;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> markMessagesAsRead(String conversationId, String userId) async {
    try {
      await _client
          .from('messages')
          .update({'isRead': true})
          .eq('conversationId', conversationId)
          .eq('isRead', false)
          .neq('senderId', userId);
    } catch (_) {}
  }

  static Future<bool> hasExistingAcceptedRequest(String userId1, String userId2) async {
    final conv = await getAcceptedConversationBetween(userId1, userId2);
    return conv != null;
  }

  static Future<ChatRequestModel?> getAcceptedConversationBetween(String userId1, String userId2) async {
    try {
      final data = await _client
          .from('chat_requests')
          .select()
          .or('and(senderId.eq.$userId1,receiverId.eq.$userId2),and(senderId.eq.$userId2,receiverId.eq.$userId1)')
          .eq('status', 'accepted')
          .maybeSingle();
      if (data == null) return null;
      return ChatRequestModel.fromMap(data);
    } catch (_) {
      return null;
    }
  }

  // ═══════════════════════════════════════════
  // الزيارات
  // ═══════════════════════════════════════════

  static Future<void> incrementVisits(String recipeId) async {
    final data = await _client
        .from('recipes')
        .select()
        .eq('id', recipeId)
        .single();

    final currentVisits = (data['visitCount'] as num?)?.toInt() ?? 0;
    await _client
        .from('recipes')
        .update({'visitCount': currentVisits + 1})
        .eq('id', recipeId);

    final today = DateTime.now().toIso8601String().substring(0, 10);
    await _client.from('visits').insert({
      'id': _generateId(),
      'recipeId': recipeId,
      'date': today,
      'count': 1,
    });
  }

  static Future<int> getVisitCount(String recipeId) async {
    try {
      final data = await _client
          .from('recipes')
          .select()
          .eq('id', recipeId)
          .maybeSingle();

      if (data == null) return 0;
      return (data['visitCount'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<int> getTotalVisits() async {
    try {
      final data = await _client.from('recipes').select() as List<dynamic>;
      int total = 0;
      for (final doc in data) {
        total += (doc['visitCount'] as num?)?.toInt() ?? 0;
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  static Future<List<Map<String, dynamic>>> getDailyVisits() async {
    try {
      final data = await _client.from('visits').select() as List<dynamic>;
      final Map<String, int> dailyTotals = {};

      for (final doc in data) {
        final date = doc['date'] as String;
        final count = (doc['count'] as num).toInt();
        dailyTotals[date] = (dailyTotals[date] ?? 0) + count;
      }

      return dailyTotals.entries
          .map((e) => {'date': e.key, 'count': e.value})
          .toList()
        ..sort(
            (a, b) => (a['date'] as String).compareTo(b['date'] as String));
    } catch (_) {
      return [];
    }
  }

  // ═══════════════════════════════════════════
  // رفع الصور
  // ═══════════════════════════════════════════

  static Future<String> uploadImage(Uint8List bytes, String path) async {
    await _client.storage.from('recipes').uploadBinary(path, bytes);
    return _client.storage.from('recipes').getPublicUrl(path);
  }

  static Future<void> deleteImage(String path) async {
    try {
      await _client.storage.from('recipes').remove([path]);
    } catch (_) {}
  }

  // ═══════════════════════════════════════════
  // فيديوهات تعلم الطبخ
  // ═══════════════════════════════════════════

  static Future<String> uploadVideo(Uint8List bytes, String path) async {
    await _client.storage.from('videos').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        );
    return _client.storage.from('videos').getPublicUrl(path);
  }

  static Future<List<CookingVideoModel>> getCookingVideos() async {
    final data = await _client
        .from('cooking_videos')
        .select()
        .eq('isDeleted', false)
        .order('createdAt', ascending: false) as List<dynamic>;
    return data
        .map((e) =>
            CookingVideoModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<List<CookingVideoModel>> getCookingVideosByChef(
      String chefId) async {
    final data = await _client
        .from('cooking_videos')
        .select()
        .eq('isDeleted', false)
        .eq('chefId', chefId)
        .order('createdAt', ascending: false) as List<dynamic>;
    return data
        .map((e) =>
            CookingVideoModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<CookingVideoModel> addCookingVideo(
      CookingVideoModel video) async {
    final now = DateTime.now();
    final toSave = video.copyWith(
      id: video.id.isEmpty ? _generateId() : video.id,
      createdAt: now,
      updatedAt: now,
    );
    await _client.from('cooking_videos').insert(toSave.toMap());
    return toSave;
  }

  static Future<CookingVideoModel> updateCookingVideo(
      CookingVideoModel video) async {
    final updated = video.copyWith(updatedAt: DateTime.now());
    await _client
        .from('cooking_videos')
        .update(updated.toMap())
        .eq('id', video.id);
    return updated;
  }

  static Future<bool> deleteCookingVideo(String id) async {
    try {
      await _client.from('cooking_videos').update({
        'isDeleted': true,
        'updatedAt': DateTime.now().toIso8601String(),
      }).eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> incrementVideoViews(String id) async {
    try {
      final row = await _client
          .from('cooking_videos')
          .select('views')
          .eq('id', id)
          .maybeSingle();
      if (row == null) return;
      await _client.from('cooking_videos').update({
        'views': ((row['views'] ?? 0) as num).toInt() + 1,
      }).eq('id', id);
    } catch (_) {}
  }

  // ═══════════════════════════════════════════
  // إحصائيات لوحة التحكم
  // ═══════════════════════════════════════════

  static Future<Map<String, dynamic>> getDashboardStats() async {
    final usersData = await _client
        .from('profiles')
        .select('id, role')
        .eq('isDeleted', false) as List<dynamic>;
    final recipesData = await _client
        .from('recipes')
        .select('visitCount')
        .eq('isDeleted', false) as List<dynamic>;
    final commentsData = await _client
        .from('comments')
        .select('id')
        .eq('isDeleted', false) as List<dynamic>;
    final reportsData = await _client
        .from('reports')
        .select('status') as List<dynamic>;
    final categoriesData = await _client
        .from('categories')
        .select('id')
        .eq('isDeleted', false) as List<dynamic>;

    int totalVisits = 0;
    for (final doc in recipesData) {
      totalVisits += (doc['visitCount'] as num?)?.toInt() ?? 0;
    }

    final pendingReports = reportsData
        .where((doc) => doc['status'] == 'pending')
        .length;

    return {
      'totalUsers': usersData.length,
      'totalChefs': usersData.where((doc) => doc['role'] == 'chef').length,
      'totalRecipes': recipesData.length,
      'totalComments': commentsData.length,
      'totalCategories': categoriesData.length,
      'totalVisits': totalVisits,
      'totalReports': pendingReports,
    };
  }
}
