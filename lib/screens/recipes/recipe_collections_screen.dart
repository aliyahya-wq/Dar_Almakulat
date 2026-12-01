import 'dart:convert';
import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../providers/recipe_provider.dart';
import 'package:provider/provider.dart';
import '../../services/local_storage_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/empty_state_widget.dart';
import '../../utils/responsive.dart';

class RecipeCollection {
  final String id;
  final String name;
  final String? description;
  final List<String> recipeIds;
  final DateTime createdAt;

  RecipeCollection({
    required this.id,
    required this.name,
    this.description,
    required this.recipeIds,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'recipeIds': recipeIds,
        'createdAt': createdAt.toIso8601String(),
      };

  factory RecipeCollection.fromMap(Map<String, dynamic> map) => RecipeCollection(
        id: map['id'] ?? '',
        name: map['name'] ?? '',
        description: map['description'],
        recipeIds: List<String>.from(map['recipeIds'] ?? []),
        createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
      );
}

class RecipeCollectionsScreen extends StatefulWidget {
  const RecipeCollectionsScreen({super.key});

  @override
  State<RecipeCollectionsScreen> createState() => _RecipeCollectionsScreenState();
}

class _RecipeCollectionsScreenState extends State<RecipeCollectionsScreen> {
  final List<RecipeCollection> _collections = [
    RecipeCollection(
      id: '1',
      name: 'حلويات رمضان',
      description: 'أفضل الحلويات لوجبات الإفطار الرمضانية',
      recipeIds: ['r1', 'r2', 'r3'],
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    ),
    RecipeCollection(
      id: '2',
      name: 'فطور سريع',
      description: 'وصفات فطور سريعة في أقل من 15 دقيقة',
      recipeIds: ['r4', 'r5'],
      createdAt: DateTime.now().subtract(const Duration(days: 15)),
    ),
    RecipeCollection(
      id: '3',
      name: 'وجبات خفيفة',
      description: 'وجبات خفيفة وصحية للسهر',
      recipeIds: ['r6', 'r7', 'r8'],
      createdAt: DateTime.now().subtract(const Duration(days: 7)),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadCollections();
  }

  void _loadCollections() {
    final saved = LocalStorageService.getString('custom_recipe_collections');
    if (saved != null && saved.isNotEmpty) {
      try {
        final decoded = jsonDecode(saved) as List;
        final loaded = decoded
            .map((e) => RecipeCollection.fromMap(Map<String, dynamic>.from(e)))
            .toList();
        if (loaded.isNotEmpty) {
          setState(() {
            _collections.clear();
            _collections.addAll(loaded);
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _saveCollections() async {
    final encoded = jsonEncode(_collections.map((c) => c.toMap()).toList());
    await LocalStorageService.saveString('custom_recipe_collections', encoded);
  }

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();

  void _showAddCollectionDialog() {
    _nameController.clear();
    _descController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'إضافة مجموعة جديدة',
          style: AppTheme.cairo(fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                hintText: 'اسم المجموعة',
                hintStyle: AppTheme.cairo(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              decoration: InputDecoration(
                hintText: 'وصف المجموعة (اختياري)',
                hintStyle: AppTheme.cairo(color: Colors.grey),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'إلغاء',
              style: AppTheme.cairo(color: AppTheme.textSecondaryLight),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              if (_nameController.text.trim().isNotEmpty) {
                setState(() {
                  _collections.add(RecipeCollection(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: _nameController.text.trim(),
                    description: _descController.text.trim().isNotEmpty
                        ? _descController.text.trim()
                        : null,
                    recipeIds: [],
                    createdAt: DateTime.now(),
                  ));
                });
                _saveCollections();
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'تم إنشاء المجموعة بنجاح',
                      style: AppTheme.cairo(color: Colors.white),
                    ),
                    backgroundColor: AppTheme.success,
                  ),
                );
              }
            },
            child: Text(
              'إنشاء',
              style: AppTheme.cairo(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(String collectionId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'حذف المجموعة',
          style: AppTheme.cairo(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'هل تريد حذف هذه المجموعة نهائياً؟',
          style: AppTheme.cairo(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'إلغاء',
              style: AppTheme.cairo(color: AppTheme.textSecondaryLight),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _collections.removeWhere((c) => c.id == collectionId);
              });
              _saveCollections();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'تم حذف المجموعة',
                    style: AppTheme.cairo(color: Colors.white),
                  ),
                  backgroundColor: AppTheme.error,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
            ),
            child: Text(
              'حذف',
              style: AppTheme.cairo(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddRecipeToCollectionDialog(String collectionId) {
    final recipes = context.read<RecipeProvider>().recipes;
    final collection = _collections.firstWhere((c) => c.id == collectionId);
    final availableRecipes =
        recipes.where((r) => !collection.recipeIds.contains(r.id)).toList();

    if (availableRecipes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'جميع الوصفات مضافة بالفعل',
            style: AppTheme.cairo(color: Colors.white),
          ),
          backgroundColor: AppTheme.warning,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade100),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    'إضافة وصفة',
                    style: AppTheme.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: availableRecipes.length,
                itemBuilder: (context, index) {
                  final recipe = availableRecipes[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          AppTheme.oliveGreen.withValues(alpha: 0.1),
                      child: const Icon(
                        Icons.restaurant_menu,
                        color: AppTheme.oliveGreen,
                      ),
                    ),
                    title: Text(
                      recipe.title,
                      style: AppTheme.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${recipe.cookingTime} دقيقة',
                      style: AppTheme.cairo(
                        fontSize: 12,
                        color: AppTheme.textSecondaryLight,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.add_circle_outline,
                      color: AppTheme.primaryOrange,
                    ),
                    onTap: () {
                      setState(() {
                        collection.recipeIds.add(recipe.id);
                      });
                      _saveCollections();
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'تمت إضافة "${recipe.title}" إلى المجموعة',
                            style: AppTheme.cairo(color: Colors.white),
                          ),
                          backgroundColor: AppTheme.success,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'مجموعات الوصفات',
            style: AppTheme.cairo(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_ios),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: RefreshIndicator(
          color: AppTheme.primaryOrange,
          onRefresh: () async {
            await context.read<RecipeProvider>().refresh();
            if (!mounted) return;
            _loadCollections();
          },
          child: Responsive.constrainWidth(
            context,
            child: _collections.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.6,
                        child: _buildEmptyState(),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.all(Responsive.padding(context)),
                    itemCount: _collections.length,
                    itemBuilder: (context, index) {
                      return _buildCollectionCard(_collections[index]);
                    },
                  ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _showAddCollectionDialog,
          backgroundColor: AppTheme.primaryOrange,
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildCollectionCard(RecipeCollection collection) {
    final recipes = context.read<RecipeProvider>().recipes;
    final collectionRecipes =
        recipes.where((r) => collection.recipeIds.contains(r.id)).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryOrange.withValues(alpha: 0.8),
                  AppTheme.primaryOrange,
                ],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.folder_outlined,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        collection.name,
                        style: AppTheme.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      if (collection.description != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          collection.description!,
                          style: AppTheme.cairo(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_vert,
                    color: Colors.white,
                  ),
                  onSelected: (value) {
                    if (value == 'delete') {
                      _showDeleteDialog(collection.id);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'حذف المجموعة',
                        style: AppTheme.cairo(
                          fontSize: 13,
                          color: AppTheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (collectionRecipes.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.folder_open,
                      size: 40,
                      color: Colors.grey.shade300,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'لا توجد وصفات بعد',
                      style: AppTheme.cairo(
                        fontSize: 13,
                        color: AppTheme.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(12),
                itemCount: collectionRecipes.length,
                itemBuilder: (context, index) {
                  final recipe = collectionRecipes[index];
                  return Container(
                    width: 100,
                    margin: const EdgeInsets.only(left: 8),
                    child: Column(
                      children: [
                        AppImage(
                          imagePath: recipe.displayImage,
                          width: 80,
                          height: 80,
                          borderRadius: BorderRadius.circular(12),
                          fit: BoxFit.cover,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          recipe.title,
                          style: AppTheme.cairo(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.grey.shade100),
              ),
            ),
            child: Row(
              children: [
                Text(
                  '${collectionRecipes.length} وصفة',
                  style: AppTheme.cairo(
                    fontSize: 12,
                    color: AppTheme.textSecondaryLight,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () =>
                      _showAddRecipeToCollectionDialog(collection.id),
                  icon: const Icon(Icons.add, size: 16),
                  label: Text(
                    'إضافة وصفة',
                    style: AppTheme.cairo(fontSize: 12),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return EmptyStatePresets.noCollections();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }
}
