import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../models/category.dart';
import '../models/comment.dart';
import '../models/activity_log.dart';
import '../services/supabase_service.dart';
import '../services/platform_intelligence_service.dart';

String _logId() {
  final now = DateTime.now().microsecondsSinceEpoch;
  final rand = Random().nextInt(99999);
  return '${now}_$rand';
}

class RecipeProvider extends ChangeNotifier {
  List<RecipeModel> _recipes = [];
  List<CategoryModel> _categories = [];
  String _searchQuery = '';
  String? _selectedCategoryId;
  bool _isLoading = false;
  String? _errorMessage;

  List<RecipeModel> get recipes => _recipes;
  List<CategoryModel> get categories => _categories;
  String get searchQuery => _searchQuery;
  String? get selectedCategoryId => _selectedCategoryId;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  List<RecipeModel> get filteredRecipes {
    if (_searchQuery.isNotEmpty) {
      return PlatformIntelligenceService.instance.fastSearch(_searchQuery, fallbackList: _recipes);
    } else if (_selectedCategoryId != null) {
      return _recipes
          .where((r) => r.categoryId == _selectedCategoryId)
          .toList();
    }
    return _recipes;
  }

  Future<void> init() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _recipes = await SupabaseService.getRecipes();
      _categories = await SupabaseService.getAllCategories();
      // تحديث وفهرسة محرك البحث والذكاء التنبؤي فائق السرعة
      PlatformIntelligenceService.instance.indexRecipes(_recipes);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('خطأ في تحميل البيانات: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  /// خوارزمية التنبؤ الذكي بالوصفات المقترحة حسب سلوك وتفضيلات المستخدم
  List<RecipePredictionResult> getSmartRecommendations({int limit = 8}) {
    return PlatformIntelligenceService.instance.predictUserRecommendations(_recipes, limit: limit);
  }

  /// خوارزمية التنبؤ بالتريندات وسرعة الانتشار (Viral Velocity)
  List<RecipeModel> getTrendingVelocity({int limit = 10}) {
    return PlatformIntelligenceService.instance.predictTrendingVelocity(_recipes, limit: limit);
  }

  /// تتبع تفاعل المستخدم لدراسة السلوك بدقة
  void trackUserBehavior({
    required String recipeId,
    required String categoryId,
    List<String> ingredients = const [],
    int cookingTime = 30,
    int dwellSeconds = 10,
    bool isLiked = false,
  }) {
    PlatformIntelligenceService.instance.trackUserEngagement(
      recipeId: recipeId,
      categoryId: categoryId,
      ingredients: ingredients,
      cookingTime: cookingTime,
      dwellSeconds: dwellSeconds,
      isLiked: isLiked,
    );
  }

  /// بحث فائق السرعة عبر الفهرس العكسي المقلوب
  List<RecipeModel> fastSearch(String query) {
    return PlatformIntelligenceService.instance.fastSearch(query, fallbackList: _recipes);
  }

  /// استجابة مساعد الذكاء الاصطناعي الفورية
  AIAssistantResponse askAIAssistant(String question) {
    return PlatformIntelligenceService.instance.generateAIResponse(
      question: question,
      availableRecipes: _recipes,
      categories: _categories,
    );
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategoryId = null;
    notifyListeners();
  }

  Future<RecipeModel?> getRecipeById(String id) async {
    return await SupabaseService.getRecipeById(id);
  }

  Future<List<RecipeModel>> getRecipesByChef(String chefId, {bool onlyApproved = true}) async {
    return await SupabaseService.getRecipesByChef(chefId, onlyApproved: onlyApproved);
  }

  Future<List<RecipeModel>> searchRecipes(String query) async {
    return await SupabaseService.searchRecipes(query);
  }

  Future<RecipeModel> addRecipe(RecipeModel recipe) async {
    final result = await SupabaseService.addRecipe(recipe);
    _recipes.insert(0, result);
    PlatformIntelligenceService.instance.indexRecipes(_recipes);
    SupabaseService.addLog(ActivityLogModel(
      id: _logId(),
      userId: recipe.chefId,
      action: 'add_recipe',
      targetId: result.id,
      targetType: 'recipe',
      details: 'إضافة وصفة: ${result.title}',
      createdAt: DateTime.now(),
    ));
    notifyListeners();
    return result;
  }

  Future<RecipeModel> updateRecipe(RecipeModel recipe) async {
    final result = await SupabaseService.updateRecipe(recipe);
    final index = _recipes.indexWhere((r) => r.id == recipe.id);
    if (index != -1) {
      _recipes[index] = result;
      PlatformIntelligenceService.instance.indexRecipes(_recipes);
    }
    SupabaseService.addLog(ActivityLogModel(
      id: _logId(),
      userId: recipe.chefId,
      action: 'edit_recipe',
      targetId: recipe.id,
      targetType: 'recipe',
      details: 'تعديل وصفة: ${recipe.title}',
      createdAt: DateTime.now(),
    ));
    notifyListeners();
    return result;
  }

  Future<bool> deleteRecipe(String id) async {
    final result = await SupabaseService.deleteRecipe(id);
    if (result) {
      _recipes.removeWhere((r) => r.id == id);
      PlatformIntelligenceService.instance.indexRecipes(_recipes);
    }
    notifyListeners();
    return result;
  }

  Future<void> likeRecipe(String recipeId, String userId) async {
    await SupabaseService.likeRecipe(recipeId, userId);
    final index = _recipes.indexWhere((r) => r.id == recipeId);
    if (index != -1 && !_recipes[index].likedByUserIds.contains(userId)) {
      _recipes[index].likedByUserIds.add(userId);
    }
    SupabaseService.addLog(ActivityLogModel(
      id: _logId(),
      userId: userId,
      action: 'like_recipe',
      targetId: recipeId,
      targetType: 'recipe',
      createdAt: DateTime.now(),
    ));
    notifyListeners();
  }

  Future<void> unlikeRecipe(String recipeId, String userId) async {
    await SupabaseService.unlikeRecipe(recipeId, userId);
    final index = _recipes.indexWhere((r) => r.id == recipeId);
    if (index != -1) {
      _recipes[index].likedByUserIds.remove(userId);
      notifyListeners();
    }
  }

  Future<CommentModel> addComment(CommentModel comment) async {
    final result = await SupabaseService.addComment(comment);
    SupabaseService.addLog(ActivityLogModel(
      id: _logId(),
      userId: comment.userId,
      action: 'comment',
      targetId: comment.recipeId,
      targetType: 'recipe',
      details: 'تعليق على وصفة',
      createdAt: DateTime.now(),
    ));
    notifyListeners();
    return result;
  }

  Future<bool> deleteComment(String id) async {
    final result = await SupabaseService.deleteComment(id);
    notifyListeners();
    return result;
  }

  Future<List<CommentModel>> getCommentsByRecipe(String recipeId) async {
    return await SupabaseService.getCommentsByRecipe(recipeId);
  }

  Future<void> addReply(String commentId, ReplyModel reply) async {
    await SupabaseService.addReply(commentId, reply);
    notifyListeners();
  }

  Future<bool> deleteReply(String commentId, String replyId) async {
    final result = await SupabaseService.deleteReply(commentId, replyId);
    notifyListeners();
    return result;
  }

  Future<void> rateRecipe(String recipeId, String userId, double rating) async {
    await SupabaseService.rateRecipe(recipeId, userId, rating);
    final index = _recipes.indexWhere((r) => r.id == recipeId);
    if (index != -1) {
      _recipes[index].averageRating = rating;
      notifyListeners();
    }
  }

  Future<CategoryModel> addCategory(CategoryModel category) async {
    final result = await SupabaseService.addCategory(category);
    _categories.add(result);
    notifyListeners();
    return result;
  }

  Future<CategoryModel> updateCategory(CategoryModel category) async {
    final result = await SupabaseService.updateCategory(category);
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index != -1) {
      _categories[index] = result;
    }
    notifyListeners();
    return result;
  }

  Future<bool> deleteCategory(String id) async {
    final result = await SupabaseService.deleteCategory(id);
    if (result) {
      _categories.removeWhere((c) => c.id == id);
    }
    notifyListeners();
    return result;
  }

  Future<String> uploadImage(Uint8List bytes, String path) async {
    return await SupabaseService.uploadImage(bytes, path);
  }

  Future<void> incrementVisits(String recipeId) async {
    await SupabaseService.incrementVisits(recipeId);
    final index = _recipes.indexWhere((r) => r.id == recipeId);
    if (index != -1) {
      _recipes[index].visitCount++;
      notifyListeners();
    }
  }

  Future<List<RecipeModel>> getTrashRecipes() async {
    return await SupabaseService.getTrashRecipes();
  }

  Future<bool> restoreRecipe(String id) async {
    final result = await SupabaseService.restoreRecipe(id);
    notifyListeners();
    return result;
  }

  Future<bool> permanentDeleteRecipe(String id) async {
    final result = await SupabaseService.permanentDeleteRecipe(id);
    notifyListeners();
    return result;
  }

  /// Get recipes for sale (secret recipes) for a specific user/chef
  Future<List<RecipeModel>> getForSaleRecipes(String? userId) async {
    try {
      List<RecipeModel> allRecipes;
      if (userId != null) {
        allRecipes = await SupabaseService.getRecipesByChef(userId);
      } else {
        allRecipes = await SupabaseService.getRecipes();
      }
      // Filter for recipes that are for sale
      return allRecipes.where((recipe) => recipe.isForSale).toList();
    } catch (e) {
      throw Exception('فشل جلب الوصفات المعروضة للبيع: $e');
    }
  }

  Future<void> refresh() async {
    await init();
  }
}
