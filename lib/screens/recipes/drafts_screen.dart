import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/recipe_provider.dart';
import '../../services/local_storage_service.dart';
import '../../widgets/empty_state_widget.dart';
import '../../utils/responsive.dart';

class RecipeDraft {
  final String id;
  final String title;
  final String? description;
  final List<String> ingredients;
  final List<String> steps;
  final int cookingTime;
  final int servings;
  final DateTime createdAt;
  final DateTime updatedAt;

  RecipeDraft({
    required this.id,
    required this.title,
    this.description,
    required this.ingredients,
    required this.steps,
    this.cookingTime = 0,
    this.servings = 1,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'description': description,
        'ingredients': ingredients,
        'steps': steps,
        'cookingTime': cookingTime,
        'servings': servings,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory RecipeDraft.fromMap(Map<String, dynamic> map) => RecipeDraft(
        id: map['id'] ?? '',
        title: map['title'] ?? '',
        description: map['description'],
        ingredients: List<String>.from(map['ingredients'] ?? []),
        steps: List<String>.from(map['steps'] ?? []),
        cookingTime: map['cookingTime'] ?? 0,
        servings: map['servings'] ?? 1,
        createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(map['updatedAt'] ?? '') ?? DateTime.now(),
      );

  RecipeDraft copyWith({
    String? title,
    String? description,
    List<String>? ingredients,
    List<String>? steps,
    int? cookingTime,
    int? servings,
  }) {
    return RecipeDraft(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      cookingTime: cookingTime ?? this.cookingTime,
      servings: servings ?? this.servings,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

class DraftsScreen extends StatefulWidget {
  const DraftsScreen({super.key});

  @override
  State<DraftsScreen> createState() => _DraftsScreenState();
}

class _DraftsScreenState extends State<DraftsScreen> {
  final List<RecipeDraft> _drafts = [
    RecipeDraft(
      id: '1',
      title: 'كنافة نابلسية',
      description: 'كنافة بالجبنة والقشطة',
      ingredients: ['كيلو كنافة', 'جبنة بيضاء', 'قشطة', 'سكر', 'ماء زهر'],
      steps: [
        'تقطيع الكنافة',
        'إضافة الزبدة والسكر',
        'الفرز على النار',
        'الفرن لمدة 20 دقيقة',
      ],
      cookingTime: 45,
      servings: 8,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
      updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    RecipeDraft(
      id: '2',
      title: 'فتة حمص',
      description: null,
      ingredients: ['حمص مسلوق', 'لبن رائب', 'ثوم', 'ملح'],
      steps: ['سلق الحمص', 'تحضير اللبن', 'التقديم'],
      cookingTime: 20,
      servings: 4,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      updatedAt: DateTime.now().subtract(const Duration(hours: 5)),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadDrafts();
  }

  void _loadDrafts() {
    final saved = LocalStorageService.getString('recipe_drafts');
    if (saved != null && saved.isNotEmpty) {
      try {
        final decoded = jsonDecode(saved) as List;
        final loaded = decoded
            .map((e) => RecipeDraft.fromMap(Map<String, dynamic>.from(e)))
            .toList();
        if (loaded.isNotEmpty) {
          setState(() {
            _drafts.clear();
            _drafts.addAll(loaded);
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _saveDrafts() async {
    final encoded = jsonEncode(_drafts.map((d) => d.toMap()).toList());
    await LocalStorageService.saveString('recipe_drafts', encoded);
  }

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _ingredientController = TextEditingController();
  final TextEditingController _stepController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _servingsController = TextEditingController();

  void _showCreateDraftDialog() {
    _titleController.clear();
    _descController.clear();
    _ingredientController.clear();
    _stepController.clear();
    _timeController.clear();
    _servingsController.clear();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'مسودة جديدة',
          style: AppTheme.cairo(fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                decoration: InputDecoration(
                  hintText: 'اسم الوصفة *',
                  hintStyle: AppTheme.cairo(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descController,
                decoration: InputDecoration(
                  hintText: 'الوصف (اختياري)',
                  hintStyle: AppTheme.cairo(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _timeController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'الوقت (دقيقة)',
                        hintStyle: AppTheme.cairo(
                            fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _servingsController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'الأشخاص',
                        hintStyle: AppTheme.cairo(
                            fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
              if (_titleController.text.trim().isNotEmpty) {
                setState(() {
                  _drafts.add(RecipeDraft(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    title: _titleController.text.trim(),
                    description: _descController.text.trim().isNotEmpty
                        ? _descController.text.trim()
                        : null,
                    ingredients: [],
                    steps: [],
                    cookingTime:
                        int.tryParse(_timeController.text) ?? 0,
                    servings:
                        int.tryParse(_servingsController.text) ?? 1,
                    createdAt: DateTime.now(),
                    updatedAt: DateTime.now(),
                  ));
                });
                _saveDrafts();
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'تم إنشاء المسودة بنجاح',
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

  void _showEditDraftDialog(RecipeDraft draft) {
    _titleController.text = draft.title;
    _descController.text = draft.description ?? '';
    _timeController.text = draft.cookingTime.toString();
    _servingsController.text = draft.servings.toString();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'تعديل المسودة',
          style: AppTheme.cairo(fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                decoration: InputDecoration(
                  hintText: 'اسم الوصفة',
                  hintStyle: AppTheme.cairo(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descController,
                decoration: InputDecoration(
                  hintText: 'الوصف',
                  hintStyle: AppTheme.cairo(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _timeController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'الوقت (دقيقة)',
                        hintStyle: AppTheme.cairo(
                            fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _servingsController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'الأشخاص',
                        hintStyle: AppTheme.cairo(
                            fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
                final index = _drafts.indexWhere((d) => d.id == draft.id);
                if (index != -1) {
                  _drafts[index] = draft.copyWith(
                    title: _titleController.text.trim(),
                    description: _descController.text.trim().isNotEmpty
                        ? _descController.text.trim()
                        : null,
                    cookingTime:
                        int.tryParse(_timeController.text) ?? 0,
                    servings:
                        int.tryParse(_servingsController.text) ?? 1,
                  );
                }
              });
              _saveDrafts();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'تم حفظ التعديلات',
                    style: AppTheme.cairo(color: Colors.white),
                  ),
                  backgroundColor: AppTheme.success,
                ),
              );
            },
            child: Text(
              'حفظ',
              style: AppTheme.cairo(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showPublishDialog(RecipeDraft draft) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'نشر الوصفة',
          style: AppTheme.cairo(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'هل تريد نشر "${draft.title}"؟ سيتم نشرها للمراجعة من الإدارة.',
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
                _drafts.removeWhere((d) => d.id == draft.id);
              });
              _saveDrafts();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'تم إرسال "${draft.title}" للمراجعة',
                    style: AppTheme.cairo(color: Colors.white),
                  ),
                  backgroundColor: AppTheme.success,
                ),
              );
            },
            child: Text(
              'نشر',
              style: AppTheme.cairo(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDraftDialog(RecipeDraft draft) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'حذف المسودة',
          style: AppTheme.cairo(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'هل تريد حذف "${draft.title}" نهائياً؟',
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
                _drafts.removeWhere((d) => d.id == draft.id);
              });
              _saveDrafts();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'تم حذف المسودة',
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

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'مسودات الوصفات',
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
          actions: [
            if (_drafts.isNotEmpty)
              Text(
                '${_drafts.length} مسودة',
                style: AppTheme.cairo(
                  fontSize: 14,
                  color: Colors.white70,
                ),
              ),
            const SizedBox(width: 16),
          ],
        ),
        body: RefreshIndicator(
          color: AppTheme.primaryOrange,
          onRefresh: () async {
            await context.read<RecipeProvider>().refresh();
            if (!mounted) return;
            _loadDrafts();
          },
          child: Responsive.constrainWidth(
            context,
            child: _drafts.isEmpty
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
                    itemCount: _drafts.length,
                    itemBuilder: (context, index) {
                      return _buildDraftCard(_drafts[index]);
                    },
                  ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _showCreateDraftDialog,
          backgroundColor: AppTheme.primaryOrange,
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildDraftCard(RecipeDraft draft) {
    final timeAgo = _getTimeAgo(draft.updatedAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.edit_note,
                    color: AppTheme.warning,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        draft.title,
                        style: AppTheme.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (draft.description != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          draft.description!,
                          style: AppTheme.cairo(
                            fontSize: 12,
                            color: AppTheme.textSecondaryLight,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showEditDraftDialog(draft);
                    } else if (value == 'publish') {
                      _showPublishDialog(draft);
                    } else if (value == 'delete') {
                      _showDeleteDraftDialog(draft);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit, size: 16, color: AppTheme.primaryOrange),
                          const SizedBox(width: 8),
                          Text(
                            'تعديل',
                            style: AppTheme.cairo(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'publish',
                      child: Row(
                        children: [
                          const Icon(Icons.publish, size: 16, color: AppTheme.success),
                          const SizedBox(width: 8),
                          Text(
                            'نشر',
                            style: AppTheme.cairo(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(Icons.delete, size: 16, color: AppTheme.error),
                          const SizedBox(width: 8),
                          Text(
                            'حذف',
                            style: AppTheme.cairo(
                              fontSize: 13,
                              color: AppTheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                _buildInfoChip(
                  Icons.access_time,
                  '${draft.cookingTime} دقيقة',
                ),
                const SizedBox(width: 12),
                _buildInfoChip(
                  Icons.people_outline,
                  '${draft.servings} أشخاص',
                ),
                const SizedBox(width: 12),
                _buildInfoChip(
                  Icons.list_alt,
                  '${draft.ingredients.length} مكونات',
                ),
                const Spacer(),
                Text(
                  'تعديل $timeAgo',
                  style: AppTheme.cairo(
                    fontSize: 11,
                    color: AppTheme.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.oliveGreen),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTheme.cairo(
            fontSize: 11,
            color: AppTheme.textSecondaryLight,
          ),
        ),
      ],
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inMinutes < 60) {
      return 'منذ ${difference.inMinutes} دقيقة';
    } else if (difference.inHours < 24) {
      return 'منذ ${difference.inHours} ساعة';
    } else {
      return 'منذ ${difference.inDays} يوم';
    }
  }

  Widget _buildEmptyState() {
    return EmptyStatePresets.noDrafts();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _ingredientController.dispose();
    _stepController.dispose();
    _timeController.dispose();
    _servingsController.dispose();
    super.dispose();
  }
}
