import '../models/user.dart';
import '../models/recipe.dart';
import '../models/category.dart';
import '../models/comment.dart';
import '../models/report.dart';
import '../models/activity_log.dart';
import 'auth_service.dart';
import 'recipe_service.dart';

class AdminService {
  // ──── Dashboard Stats ────

  static Map<String, dynamic> getDashboardStats() {
    final allUsers = AuthenticationService.getAllUsers();
    final allRecipes = RecipeService.getRecipes();

    return {
      'totalUsers': allUsers.length,
      'totalChefs': allUsers.where((u) => u.isChef).length,
      'totalRecipes': allRecipes.length,
      'totalCategories': RecipeService.getAllCategories().length,
      'totalVisits': RecipeService.getTotalVisits(),
      'totalReports': RecipeService
          .getAllReports()
          .where((r) => r.isPending)
          .length,
    };
  }

  // ──── User Management ────

  static List<UserModel> getAllUsers() {
    return AuthenticationService.getAllUsers();
  }

  static bool deleteUser(String id) {
    return AuthenticationService.deleteUser(id);
  }

  static bool toggleUserBan(String id) {
    return AuthenticationService.toggleUserBan(id);
  }

  static UserModel? getUserById(String id) {
    return AuthenticationService.getUserById(id);
  }

  static UserModel addUser(
      String name, String email, String password, String phone, String role) {
    return AuthenticationService.adminCreateUser(
        name, email, password, phone, role);
  }

  // ──── Recipe Management ────

  static List<RecipeModel> getAllRecipes() {
    return RecipeService.getRecipes();
  }

  static bool approveRecipe(String id) {
    final recipe = RecipeService.getRecipeById(id);
    if (recipe == null) return false;
    recipe.isApproved = true;
    recipe.updatedAt = DateTime.now();
    return true;
  }

  static bool deleteRecipe(String id) {
    return RecipeService.deleteRecipe(id);
  }

  static RecipeModel? getRecipeById(String id) {
    return RecipeService.getRecipeById(id);
  }

  // ──── Comment Management ────

  static List<CommentModel> getAllComments() {
    final allRecipes = RecipeService.getRecipes();
    final List<CommentModel> allComments = [];
    for (final recipe in allRecipes) {
      allComments.addAll(RecipeService.getCommentsByRecipe(recipe.id));
    }
    return allComments;
  }

  static bool deleteComment(String id) {
    return RecipeService.deleteComment(id);
  }

  // ──── Report Management ────

  static List<ReportModel> getReports() {
    return RecipeService.getAllReports();
  }

  static List<ReportModel> getPendingReports() {
    return RecipeService.getAllReports().where((r) => r.isPending).toList();
  }

  static bool resolveReport(String id) {
    return RecipeService.resolveReport(id);
  }

  static bool dismissReport(String id) {
    return RecipeService.dismissReport(id);
  }

  // ──── Activity Logs ────

  static List<ActivityLogModel> getActivityLogs() {
    return RecipeService.getAllLogs();
  }

  // ──── Visits Stats ────

  static List<Map<String, dynamic>> getVisitsStats() {
    return RecipeService.getDailyVisits();
  }

  static int getRecipeVisits(String recipeId) {
    return RecipeService.getVisitCount(recipeId);
  }

  // ──── Trash Management ────

  static List<RecipeModel> getTrashRecipes() {
    return RecipeService.getTrashRecipes();
  }

  static bool restoreRecipe(String id) {
    return RecipeService.restoreRecipe(id);
  }

  static bool permanentDeleteRecipe(String id) {
    return RecipeService.permanentDeleteRecipe(id);
  }

  // ──── Category Management ────

  static List<CategoryModel> getAllCategories() {
    return RecipeService.getAllCategories();
  }
}
