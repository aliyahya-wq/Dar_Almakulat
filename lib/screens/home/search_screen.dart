import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/recipe.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/recipe_card.dart';
import '../../widgets/empty_state_widget.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<RecipeModel> _results = [];
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _onSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _hasSearched = false;
      });
      return;
    }
    final results = await context.read<RecipeProvider>().searchRecipes(query.trim());
    setState(() {
      _results = results;
      _hasSearched = true;
    });
  }

  /// تحديث الصفحة عند السحب للأسفل
  Future<void> _refresh() async {
    await context.read<RecipeProvider>().refresh();
    if (_hasSearched && _searchController.text.trim().isNotEmpty) {
      await _onSearch(_searchController.text);
    } else if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        appBar: AppBar(
          backgroundColor: AppTheme.isDark(context) ? AppTheme.surfaceDark : AppTheme.primaryGreen,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          title: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios, size: 20),
                color: Colors.white,
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.search, color: Colors.white70, size: 22),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _focusNode,
                  onChanged: _onSearch,
                  style: AppTheme.cairo(fontSize: 16, color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن وصفة، مكون، أو شيف...',
                    hintStyle: AppTheme.cairo(
                      fontSize: 16,
                      color: Colors.white70,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              if (_searchController.text.isNotEmpty)
                IconButton(
                  icon: const Icon(
                    Icons.clear,
                    color: Colors.white70,
                    size: 20,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    _onSearch('');
                  },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                )
              else
                const SizedBox(width: 8),
            ],
          ),
        ),
        body: RefreshIndicator(
          color: AppTheme.primaryGreen,
          onRefresh: _refresh,
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (!_hasSearched) {
      return _buildSuggestions();
    }

    if (_results.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: _buildEmptyState(),
          ),
        ],
      );
    }

    return _buildResults();
  }

  Widget _buildSuggestions() {
    final popularRecipes = context.read<RecipeProvider>().recipes
      ..sort((a, b) => b.visitCount.compareTo(a.visitCount));
    final topRecipes = popularRecipes.take(5).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'الأكثر بحثاً',
          style: AppTheme.cairo(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimaryLight,
          ),
        ),
        const SizedBox(height: 8),
        ...topRecipes.map((recipe) {
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.1),
              child: const Icon(
                Icons.trending_up,
                color: AppTheme.primaryGreen,
                size: 20,
              ),
            ),
            title: Text(
              recipe.title,
              style: AppTheme.cairo(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${recipe.cookingTime} دقيقة • ${recipe.averageRating.toStringAsFixed(1)} ★',
              style: AppTheme.cairo(
                fontSize: 12,
                color: AppTheme.textSecondaryLight,
              ),
            ),
            onTap: () {
              Navigator.pushNamed(
                context,
                AppRoutes.recipeDetail,
                arguments: {'recipeId': recipe.id},
              );
            },
          );
        }),
      ],
    );
  }

  Widget _buildResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            '${_results.length} نتيجة',
            style: AppTheme.cairo(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondaryLight,
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: Responsive.gridCrossAxisCount(context),
              childAspectRatio: Responsive.gridChildAspectRatio(context, mobile: 0.68),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: _results.length,
            itemBuilder: (context, index) {
              return RecipeCard(recipe: _results[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return EmptyStatePresets.noSearchResults(_searchController.text);
  }
}
