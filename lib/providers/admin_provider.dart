import 'dart:math';
import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/recipe.dart';
import '../models/comment.dart';
import '../models/report.dart';
import '../models/activity_log.dart';
import '../models/trash_item.dart';
import '../services/supabase_service.dart';

String _logId() {
  final now = DateTime.now().microsecondsSinceEpoch;
  final rand = Random().nextInt(99999);
  return '${now}_$rand';
}

class AdminProvider extends ChangeNotifier {
  bool _isLoading = false;
  Map<String, dynamic> _stats = {};
  String? _errorMessage;

  bool get isLoading => _isLoading;
  Map<String, dynamic> get stats => _stats;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _stats = await SupabaseService.getDashboardStats();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('خطأ في تحميل الإحصائيات: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<List<UserModel>> getAllUsers() async {
    return await SupabaseService.getAllUsers();
  }

  Future<bool> changeUserRole(String id, String newRole) async {
    final result = await SupabaseService.changeUserRole(id, newRole);
    if (result) {
      SupabaseService.addLog(ActivityLogModel(
        id: _logId(),
        userId: '',
        action: 'تغيير صلاحية مستخدم إلى $newRole',
        targetId: id,
        targetType: 'user',
        createdAt: DateTime.now(),
      ));
    }
    notifyListeners();
    return result;
  }

  Future<bool> deleteUser(String id) async {
    final result = await SupabaseService.deleteUser(id);
    SupabaseService.addLog(ActivityLogModel(
      id: _logId(),
      userId: '',
      action: 'حذف مستخدم',
      targetId: id,
      targetType: 'user',
      createdAt: DateTime.now(),
    ));
    notifyListeners();
    return result;
  }

  Future<bool> toggleUserBan(String id, {bool? currentlyBanned}) async {
    final result = await SupabaseService.toggleUserBan(id);
    final action = currentlyBanned == true ? 'إلغاء حظر مستخدم' : 'حظر مستخدم';
    SupabaseService.addLog(ActivityLogModel(
      id: _logId(),
      userId: '',
      action: action,
      targetId: id,
      targetType: 'user',
      createdAt: DateTime.now(),
    ));
    notifyListeners();
    return result;
  }

  Future<List<RecipeModel>> getAllRecipes() async {
    return await SupabaseService.getAllRecipesForAdmin();
  }

  Future<bool> toggleRecipeApproval(String id) async {
    final result = await SupabaseService.toggleRecipeApproval(id);
    notifyListeners();
    return result;
  }

  Future<bool> deleteRecipe(String id) async {
    final result = await SupabaseService.deleteRecipe(id);
    notifyListeners();
    return result;
  }

  Future<List<CommentModel>> getAllComments() async {
    return await SupabaseService.getAllVisibleComments();
  }

  Future<bool> deleteComment(String id) async {
    final result = await SupabaseService.deleteComment(id);
    notifyListeners();
    return result;
  }

  Future<List<ReportModel>> getReports() async {
    return await SupabaseService.getAllReports();
  }

  Future<bool> resolveReport(String id) async {
    final result = await SupabaseService.resolveReport(id);
    notifyListeners();
    return result;
  }

  Future<bool> dismissReport(String id) async {
    final result = await SupabaseService.dismissReport(id);
    notifyListeners();
    return result;
  }

  Future<List<ActivityLogModel>> getActivityLogs() async {
    return await SupabaseService.getAllLogs();
  }

  Future<List<Map<String, dynamic>>> getVisitsStats() async {
    return await SupabaseService.getDailyVisits();
  }

  Future<List<TrashItemModel>> getTrashItems() async {
    final List<TrashItemModel> items = [];

    final deletedRecipes = await SupabaseService.getTrashRecipes();
    for (final r in deletedRecipes) {
      items.add(TrashItemModel(
        id: 'recipe_${r.id}',
        originalId: r.id,
        itemType: 'recipe',
        name: r.title,
        subtitle: 'وصفة',
        deletedAt: r.deletedAt ?? r.updatedAt,
      ));
    }

    final deletedUsers = await SupabaseService.getDeletedUsers();
    for (final u in deletedUsers) {
      items.add(TrashItemModel(
        id: 'user_${u.id}',
        originalId: u.id,
        itemType: 'user',
        name: u.name,
        subtitle: 'مستخدم • ${u.email}',
        deletedAt: u.deletedAt ?? u.createdAt,
      ));
    }

    final deletedCategories = await SupabaseService.getDeletedCategories();
    for (final c in deletedCategories) {
      items.add(TrashItemModel(
        id: 'category_${c.id}',
        originalId: c.id,
        itemType: 'category',
        name: c.name,
        subtitle: 'تصنيف',
        deletedAt: c.deletedAt ?? c.createdAt,
      ));
    }

    final deletedComments = await SupabaseService.getDeletedComments();
    for (final c in deletedComments) {
      items.add(TrashItemModel(
        id: 'comment_${c.id}',
        originalId: c.id,
        itemType: 'comment',
        name: c.text.length > 50 ? '${c.text.substring(0, 50)}...' : c.text,
        subtitle: 'تعليق',
        deletedAt: c.deletedAt ?? c.createdAt,
      ));
    }

    items.sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    return items;
  }

  Future<bool> restoreItem(String itemType, String originalId) async {
    bool result;
    switch (itemType) {
      case 'recipe':
        result = await SupabaseService.restoreRecipe(originalId);
        break;
      case 'user':
        result = await SupabaseService.restoreUser(originalId);
        break;
      case 'category':
        result = await SupabaseService.restoreCategory(originalId);
        break;
      case 'comment':
        result = await SupabaseService.restoreComment(originalId);
        break;
      default:
        return false;
    }
    notifyListeners();
    return result;
  }

  Future<bool> permanentDeleteItem(String itemType, String originalId) async {
    bool result;
    switch (itemType) {
      case 'recipe':
        result = await SupabaseService.permanentDeleteRecipe(originalId);
        break;
      case 'user':
        try {
          await SupabaseService.client.from('profiles').delete().eq('id', originalId);
          result = true;
        } catch (_) {
          result = false;
        }
        break;
      case 'category':
        try {
          await SupabaseService.client.from('categories').delete().eq('id', originalId);
          result = true;
        } catch (_) {
          result = false;
        }
        break;
      case 'comment':
        try {
          await SupabaseService.client.from('comments').delete().eq('id', originalId);
          result = true;
        } catch (_) {
          result = false;
        }
        break;
      default:
        return false;
    }
    notifyListeners();
    return result;
  }

  Future<bool> emptyTrash() async {
    try {
      final recipes = await SupabaseService.getTrashRecipes();
      for (final r in recipes) {
        await SupabaseService.permanentDeleteRecipe(r.id);
      }
      final users = await SupabaseService.getDeletedUsers();
      for (final u in users) {
        await SupabaseService.client.from('profiles').delete().eq('id', u.id);
      }
      final categories = await SupabaseService.getDeletedCategories();
      for (final c in categories) {
        await SupabaseService.client.from('categories').delete().eq('id', c.id);
      }
      final comments = await SupabaseService.getDeletedComments();
      for (final c in comments) {
        await SupabaseService.client.from('comments').delete().eq('id', c.id);
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}
