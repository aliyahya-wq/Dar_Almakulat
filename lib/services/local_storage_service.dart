import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity_log.dart';
import '../models/category.dart';
import '../models/comment.dart';
import '../models/recipe.dart';
import '../models/report.dart';
import '../models/user.dart';

class LocalStorageService {
  LocalStorageService._();

  static SharedPreferences? _prefs;

  static const String _usersKey = 'users';
  static const String _followingKey = 'following_relationships';
  static const String _currentUserIdKey = 'current_user_id';
  static const String _recipesKey = 'recipes';
  static const String _categoriesKey = 'categories';
  static const String _commentsKey = 'comments';
  static const String _ratingsKey = 'ratings';
  static const String _reportsKey = 'reports';
  static const String _logsKey = 'logs';
  static const String _visitsKey = 'visits';
  static const String _onboardingSeenKey = 'onboarding_seen';

  static Future<void> initialize() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static SharedPreferences get _instance {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('لم يتم تهيئة LocalStorageService');
    }
    return prefs;
  }

  static Future<void> saveUsers(List<UserModel> users) async {
    await _instance.setString(
      _usersKey,
      jsonEncode(users.map((user) => user.toMap()).toList()),
    );
  }

  static List<UserModel> loadUsers() {
    final raw = _instance.getString(_usersKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => UserModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<void> saveFollowingRelationships(
      List<Map<String, String>> relationships) async {
    await _instance.setString(_followingKey, jsonEncode(relationships));
  }

  static List<Map<String, String>> loadFollowingRelationships() {
    final raw = _instance.getString(_followingKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => Map<String, String>.from(item as Map))
        .toList();
  }

  static Future<void> saveCurrentUserId(String? userId) async {
    if (userId == null || userId.isEmpty) {
      await _instance.remove(_currentUserIdKey);
      return;
    }
    await _instance.setString(_currentUserIdKey, userId);
  }

  static String? loadCurrentUserId() {
    return _instance.getString(_currentUserIdKey);
  }

  static Future<void> saveRecipes(List<RecipeModel> recipes) async {
    await _instance.setString(
      _recipesKey,
      jsonEncode(recipes.map((recipe) => recipe.toMap()).toList()),
    );
  }

  static List<RecipeModel> loadRecipes() {
    final raw = _instance.getString(_recipesKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => RecipeModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<void> saveCategories(List<CategoryModel> categories) async {
    await _instance.setString(
      _categoriesKey,
      jsonEncode(categories.map((category) => category.toMap()).toList()),
    );
  }

  static List<CategoryModel> loadCategories() {
    final raw = _instance.getString(_categoriesKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => CategoryModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<void> saveComments(List<CommentModel> comments) async {
    await _instance.setString(
      _commentsKey,
      jsonEncode(comments.map((comment) => comment.toMap()).toList()),
    );
  }

  static List<CommentModel> loadComments() {
    final raw = _instance.getString(_commentsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => CommentModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<void> saveRatings(List<Map<String, dynamic>> ratings) async {
    await _instance.setString(_ratingsKey, jsonEncode(ratings));
  }

  static List<Map<String, dynamic>> loadRatings() {
    final raw = _instance.getString(_ratingsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  static Future<void> saveReports(List<ReportModel> reports) async {
    await _instance.setString(
      _reportsKey,
      jsonEncode(reports.map((report) => report.toMap()).toList()),
    );
  }

  static List<ReportModel> loadReports() {
    final raw = _instance.getString(_reportsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => ReportModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<void> saveLogs(List<ActivityLogModel> logs) async {
    await _instance.setString(
      _logsKey,
      jsonEncode(logs.map((log) => log.toMap()).toList()),
    );
  }

  static List<ActivityLogModel> loadLogs() {
    final raw = _instance.getString(_logsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => ActivityLogModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<void> saveVisits(List<Map<String, dynamic>> visits) async {
    await _instance.setString(_visitsKey, jsonEncode(visits));
  }

  static List<Map<String, dynamic>> loadVisits() {
    final raw = _instance.getString(_visitsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  /// حفظ علم ظهور الواجهات الترحيبية (مرة واحدة بعد التثبيت)
  static Future<void> markOnboardingSeen() async {
    await _instance.setBool(_onboardingSeenKey, true);
  }

  /// هل شاهد المستخدم الواجهات الترحيبية من قبل؟
  static bool hasSeenOnboarding() {
    return _instance.getBool(_onboardingSeenKey) ?? false;
  }

  /// إعادة تعيين علم الواجهات الترحيبية
  static Future<void> resetOnboarding() async {
    await _instance.remove(_onboardingSeenKey);
  }

  /// حفظ نص عام في التخزين المحلي
  static Future<void> saveString(String key, String value) async {
    await _instance.setString(key, value);
  }

  /// قراءة نص عام من التخزين المحلي
  static String? getString(String key) {
    return _instance.getString(key);
  }
}
