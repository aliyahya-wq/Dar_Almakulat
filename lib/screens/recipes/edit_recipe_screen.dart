import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/theme.dart';
import '../../models/recipe.dart';
import '../../providers/auth_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../services/supabase_service.dart';
import '../../services/currency_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/placeholder_image.dart';
import 'package:provider/provider.dart';

class EditRecipeScreen extends StatefulWidget {
  const EditRecipeScreen({super.key});

  @override
  State<EditRecipeScreen> createState() => _EditRecipeScreenState();
}

class _EditRecipeScreenState extends State<EditRecipeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _cookingTimeController = TextEditingController();
  final _servingsController = TextEditingController();
  final _tagsController = TextEditingController();
  final _priceController = TextEditingController();
  String? _selectedCategoryId;
  String? _selectedDifficulty;
  bool _isForSale = false;
  bool _showIngredientsAndSteps = false;
  String _currency = CurrencyService.defaultCurrencyCode;

  /// روابط الصور المحفوظة مسبقاً على الخادم
  List<String> _existingImageUrls = [];

  /// مسارات الصور الجديدة المختارة محلياً (لم تُرفع بعد)
  final List<String> _newImagePaths = [];

  List<Map<String, String>> _ingredients = [];
  List<Map<String, String>> _steps = [];
  bool _isLoading = false;
  RecipeModel? _recipe;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRecipe());
  }

  void _loadRecipe() {
    final args = ModalRoute.of(context)?.settings.arguments;
    String recipeId = '';

    if (args is Map<String, dynamic> && args.containsKey('recipeId')) {
      recipeId = args['recipeId'] as String;
    } else if (args is String) {
      recipeId = args;
    }

    final recipes = context.read<RecipeProvider>().recipes;
    final matching = recipes.where((r) => r.id == recipeId).toList();
    if (!mounted) return;
    if (matching.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الوصفة غير موجودة'),
          backgroundColor: Colors.red,
        ),
      );
      Navigator.pop(context);
      return;
    }
    final recipe = matching.first;
    final currentUser = context.read<AuthProvider>().currentUser;

    // فحص الصلاحية: التعديل متاح فقط للناشر الأصلي للوصفة!
    if (currentUser == null || recipe.chefId != currentUser.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'عذراً، صلاحية تعديل الوصفة متاحة للناشر الأصلي للوصفة فقط',
            style: AppTheme.cairo(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          backgroundColor: AppTheme.error,
        ),
      );
      Navigator.pop(context);
      return;
    }

    setState(() {
      _recipe = recipe;
      _titleController.text = recipe.title;
      _descriptionController.text = recipe.description;
      _cookingTimeController.text = recipe.cookingTime.toString();
      _servingsController.text = recipe.servings.toString();
      _selectedCategoryId = recipe.categoryId;
      _selectedDifficulty =
          recipe.difficulty.isNotEmpty ? recipe.difficulty : null;
      _isForSale = recipe.isForSale;
      _showIngredientsAndSteps = recipe.showIngredientsAndSteps;
      _currency = recipe.currency;
      _priceController.text =
          recipe.price > 0 ? recipe.price.toStringAsFixed(0) : '';
      _existingImageUrls = List<String>.from(recipe.allImages);

      _ingredients = recipe.ingredients
          .map((i) {
            final parts = i.split(' ');
            final quantity = parts.isNotEmpty ? parts.first : '';
            final name = parts.length > 1 ? parts.sublist(1).join(' ') : i;
            return {'name': name, 'quantity': quantity};
          })
          .toList();

      if (_ingredients.isEmpty) {
        _ingredients = [{'name': '', 'quantity': ''}];
      }

      _steps = recipe.steps
          .map((s) => {'text': s, 'duration': ''})
          .toList();

      if (_steps.isEmpty) {
        _steps = [{'text': '', 'duration': ''}];
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _cookingTimeController.dispose();
    _servingsController.dispose();
    _tagsController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  /// اختيار صور إضافية (متعددة من المعرض أو صورة واحدة بالكاميرا)
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'إضافة صور للوصفة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'يمكنك إضافة أكثر من صورة للوصفة الواحدة',
                style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: AppTheme.primaryGreen),
                title: const Text('التقاط بالكاميرا'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: AppTheme.primaryGreen),
                title: const Text('اختيار متعدد من المعرض'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    if (!mounted) return;

    if (source == ImageSource.gallery) {
      final picked = await picker.pickMultiImage(imageQuality: 75, maxWidth: 1024);
      if (picked.isEmpty) return;
      if (!mounted) return;
      setState(() => _newImagePaths.addAll(picked.map((f) => f.path)));
    } else {
      final picked = await picker.pickImage(source: source, imageQuality: 75, maxWidth: 1024);
      if (picked == null) return;
      if (!mounted) return;
      setState(() => _newImagePaths.add(picked.path));
    }
  }

  void _removeExistingImage(int index) {
    setState(() => _existingImageUrls.removeAt(index));
  }

  void _removeNewImage(int index) {
    setState(() => _newImagePaths.removeAt(index));
  }

  void _addIngredient() {
    setState(() => _ingredients.add({'name': '', 'quantity': ''}));
  }

  void _removeIngredient(int index) {
    if (_ingredients.length > 1) {
      setState(() => _ingredients.removeAt(index));
    }
  }

  void _addStep() {
    setState(() => _steps.add({'text': '', 'duration': ''}));
  }

  void _removeStep(int index) {
    if (_steps.length > 1) {
      setState(() => _steps.removeAt(index));
    }
  }

  Future<void> _saveRecipe() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الرجاء اختيار التصنيف'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_recipe == null) return;

    final price = double.tryParse(_priceController.text.trim()) ?? 0;
    if (_isForSale && price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الرجاء إدخال سعر صحيح للوصفة المعروضة للبيع'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    if (!mounted) return;
    final recipeProvider = context.read<RecipeProvider>();
    final user = context.read<AuthProvider>().currentUser;
    final messenger = ScaffoldMessenger.of(context);

    // 1) الاحتفاظ بالصور القديمة المتبقية
    final List<String> finalImages = List<String>.from(_existingImageUrls);

    // 2) رفع جميع الصور الجديدة
    for (int i = 0; i < _newImagePaths.length; i++) {
      try {
        final imgPath = _newImagePaths[i];
        final bytes = await XFile(imgPath).readAsBytes();
        final ext = imgPath.split('.').last;
        final path =
            'recipes/${user?.id ?? 'unknown'}_${DateTime.now().millisecondsSinceEpoch}_$i.$ext';
        final url = await recipeProvider.uploadImage(bytes, path);
        if (url.isNotEmpty) finalImages.add(url);
      } catch (e) {
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(
              content:
                  Text('فشل رفع الصورة ${i + 1}: $e'.replaceAll('Exception: ', '')),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }
    }

    final String? imageUrl =
        finalImages.isNotEmpty ? finalImages.first : null;

    final ingredientList = _ingredients
        .where((i) => i['name']!.isNotEmpty)
        .map((i) => '${i['quantity']} ${i['name']}'.trim())
        .toList();

    final stepList = _steps
        .where((s) => s['text']!.isNotEmpty)
        .map((s) => s['duration']!.isNotEmpty
            ? '${s['text']} (${s['duration']})'
            : s['text']!)
        .toList();

    final updatedRecipe = _recipe!.copyWith(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      categoryId: _selectedCategoryId!,
      image: imageUrl,
      images: finalImages,
      difficulty: _selectedDifficulty ?? _recipe!.difficulty,
      ingredients: ingredientList,
      steps: stepList,
      cookingTime: int.tryParse(_cookingTimeController.text) ?? 30,
      servings: int.tryParse(_servingsController.text) ?? 4,
      isForSale: _isForSale,
      showIngredientsAndSteps: _isForSale ? _showIngredientsAndSteps : true,
      price: _isForSale ? price : 0,
      currency: _currency,
    );

    try {
      await recipeProvider.updateRecipe(updatedRecipe);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() => _isLoading = false);
      return;
    }

    setState(() => _isLoading = false);

    if (mounted) {
      final saleDropped = SupabaseService.lastSaleDataDropped && _isForSale;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saleDropped
                ? 'تم تحديث الوصفة، لكن حقول البيع لم تُحفظ. شغّل ملف SQL المرفق في Supabase.'
                : 'تم تحديث الوصفة بنجاح',
          ),
          backgroundColor:
              saleDropped ? const Color(0xFFFF8F00) : AppTheme.primaryGreen,
          duration: Duration(seconds: saleDropped ? 6 : 3),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.read<RecipeProvider>().categories;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تعديل الوصفة'),
        centerTitle: true,
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: _recipe == null
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryGreen),
            )
          : Responsive.constrainWidth(
              context,
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: EdgeInsets.all(Responsive.padding(context)),
                  children: [
                    _buildImagePicker(),
                    const SizedBox(height: 20),
                    _buildTextField(
                      controller: _titleController,
                      label: 'عنوان الوصفة',
                      icon: Icons.title,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'الرجاء إدخال عنوان الوصفة';
                        }
                        if (v.trim().length < 3) return 'العنوان قصير جداً';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _descriptionController,
                      label: 'وصف الوصفة',
                      icon: Icons.description,
                      maxLines: 3,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'الرجاء إدخال وصف الوصفة';
                        }
                        if (v.trim().length < 10) return 'الوصف قصير جداً';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildCategoryDropdown(categories),
                    const SizedBox(height: 16),
                    _buildIngredientsSection(),
                    const SizedBox(height: 16),
                    _buildStepsSection(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _cookingTimeController,
                            label: 'وقت الطبخ (دقيقة)',
                            icon: Icons.access_time,
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return 'مطلوب';
                              if (int.tryParse(v) == null) return 'أدخل رقم';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            controller: _servingsController,
                            label: 'عدد الأشخاص',
                            icon: Icons.people,
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return 'مطلوب';
                              if (int.tryParse(v) == null) return 'أدخل رقم';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildDifficultyDropdown(),
                    const SizedBox(height: 16),
                    _buildSaleSection(),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _tagsController,
                      label: 'الوسوم (مفصولة بفاصلة)',
                      icon: Icons.tag,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _saveRecipe,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text(
                              'حفظ التغييرات',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  /// منتقي صور الوصفة المتعدد: معرض أفقي + بطاقة إضافة
  Widget _buildImagePicker() {
    final totalImages = _existingImageUrls.length + _newImagePaths.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.photo_library_rounded,
                color: AppTheme.primaryGreen, size: 20),
            const SizedBox(width: 8),
            const Text(
              'صور الوصفة',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$totalImages صورة',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryGreen,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 120,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              // الصور المحفوظة مسبقاً
              for (int i = 0; i < _existingImageUrls.length; i++)
                _buildImageTile(
                  child: Image.network(
                    _existingImageUrls[i],
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const PlaceholderImage.recipe(width: 104, height: 104),
                  ),
                  badge: i == 0 ? 'رئيسية' : null,
                  onRemove: () => _removeExistingImage(i),
                ),
              // الصور الجديدة المختارة
              for (int i = 0; i < _newImagePaths.length; i++)
                _buildImageTile(
                  child: kIsWeb
                      ? Image.network(
                          _newImagePaths[i],
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const PlaceholderImage.recipe(
                              width: 104, height: 104),
                        )
                      : Image.file(
                          File(_newImagePaths[i]),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const PlaceholderImage.recipe(
                              width: 104, height: 104),
                        ),
                  badge: 'جديدة',
                  onRemove: () => _removeNewImage(i),
                ),
              // بطاقة الإضافة
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: 104,
                  height: 104,
                  margin: const EdgeInsets.only(left: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_a_photo_rounded,
                          color: AppTheme.primaryGreen, size: 28),
                      const SizedBox(height: 6),
                      Text(
                        'إضافة صورة',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// مربع صورة واحد مع زر حذف وشارة اختيارية
  Widget _buildImageTile({
    required Widget child,
    required VoidCallback onRemove,
    String? badge,
  }) {
    return Container(
      width: 104,
      height: 104,
      margin: const EdgeInsets.only(left: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (badge != null)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          Positioned(
            top: 2,
            left: 2,
            child: InkWell(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close_rounded,
                    color: Colors.white, size: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryDropdown(List categories) {
    return DropdownButtonFormField<String>(
      value: _selectedCategoryId, // ignore: deprecated_member_use
      decoration: InputDecoration(
        labelText: 'التصنيف',
        prefixIcon: const Icon(Icons.category, color: AppTheme.primaryGreen),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryGreen, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.borderColor(context)),
        ),
        filled: true,
        fillColor: AppTheme.inputFill(context),
      ),
      items: categories
          .map<DropdownMenuItem<String>>((cat) => DropdownMenuItem(
                value: cat.id,
                child: Text(cat.name),
              ))
          .toList(),
      onChanged: (value) => setState(() => _selectedCategoryId = value),
      validator: (v) => v == null ? 'الرجاء اختيار التصنيف' : null,
    );
  }

  Widget _buildDifficultyDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedDifficulty, // ignore: deprecated_member_use
      decoration: InputDecoration(
        labelText: 'مستوى الصعوبة',
        prefixIcon: const Icon(Icons.signal_cellular_alt,
            color: AppTheme.primaryGreen),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryGreen, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.borderColor(context)),
        ),
        filled: true,
        fillColor: AppTheme.inputFill(context),
      ),
      items: const [
        DropdownMenuItem(value: 'سهل', child: Text('سهل')),
        DropdownMenuItem(value: 'متوسط', child: Text('متوسط')),
        DropdownMenuItem(value: 'صعب', child: Text('صعب')),
      ],
      onChanged: (value) => setState(() => _selectedDifficulty = value),
      validator: (v) => v == null ? 'الرجاء اختيار مستوى الصعوبة' : null,
    );
  }

  Widget _buildIngredientsSection() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.list_alt,
                    color: AppTheme.primaryGreen, size: 22),
                const SizedBox(width: 8),
                const Text('المكونات',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  onPressed: _addIngredient,
                  icon: const Icon(Icons.add_circle,
                      color: AppTheme.primaryGreen, size: 28),
                ),
              ],
            ),
            const Divider(),
            ..._ingredients.asMap().entries.map((entry) {
              final index = entry.key;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        initialValue: entry.value['name'],
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppTheme.inputFill(context),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: AppTheme.borderColor(context)),
                          ),
                          hintText: 'اسم المكون',
                          hintStyle: TextStyle(color: Colors.grey[400]),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          isDense: true,
                        ),
                        textDirection: TextDirection.rtl,
                        onChanged: (v) => _ingredients[index]['name'] = v,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        initialValue: entry.value['quantity'],
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppTheme.inputFill(context),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: AppTheme.borderColor(context)),
                          ),
                          hintText: 'الكمية',
                          hintStyle: TextStyle(color: Colors.grey[400]),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          isDense: true,
                        ),
                        textDirection: TextDirection.rtl,
                        onChanged: (v) => _ingredients[index]['quantity'] = v,
                      ),
                    ),
                    if (_ingredients.length > 1)
                      IconButton(
                        onPressed: () => _removeIngredient(index),
                        icon: const Icon(Icons.remove_circle,
                            color: Colors.red, size: 24),
                      ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildStepsSection() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.format_list_numbered,
                    color: Color(0xFFFF8F00), size: 22),
                const SizedBox(width: 8),
                const Text('خطوات التحضير',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  onPressed: _addStep,
                  icon: const Icon(Icons.add_circle,
                      color: Color(0xFFFF8F00), size: 28),
                ),
              ],
            ),
            const Divider(),
            ..._steps.asMap().entries.map((entry) {
              final index = entry.key;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFF8F00),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (_steps.length > 1)
                          IconButton(
                            onPressed: () => _removeStep(index),
                            icon: const Icon(Icons.remove_circle,
                                color: Colors.red, size: 22),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      initialValue: entry.value['text'],
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppTheme.inputFill(context),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: AppTheme.borderColor(context)),
                        ),
                        hintText: 'خطوة ${index + 1}',
                        hintStyle: TextStyle(color: Colors.grey[400]),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        isDense: true,
                      ),
                      textDirection: TextDirection.rtl,
                      onChanged: (v) => _steps[index]['text'] = v,
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      initialValue: entry.value['duration'],
                      decoration: InputDecoration(
                        hintText: 'المدة (اختياري)',
                        hintStyle: TextStyle(color: Colors.grey[400]),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        isDense: true,
                        prefixIcon: const Icon(Icons.timer, size: 18),
                      ),
                      textDirection: TextDirection.rtl,
                      onChanged: (v) => _steps[index]['duration'] = v,
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSaleSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isForSale ? (AppTheme.isDark(context) ? const Color(0xFF2E2218) : AppTheme.primaryOrangeSoft) : AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isForSale ? AppTheme.primaryOrange : AppTheme.borderColor(context),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.storefront_outlined,
                color:
                    _isForSale ? AppTheme.primaryOrange : Colors.grey.shade500,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'عرض الوصفة للبيع',
                      style: AppTheme.cairo(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'اجعل الوصفة سرية واعرضها للبيع للعملاء',
                      style: AppTheme.cairo(
                        fontSize: 11,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _isForSale,
                activeThumbColor: AppTheme.primaryOrange,
                onChanged: (value) => setState(() {
                  _isForSale = value;
                  if (!value) _showIngredientsAndSteps = false;
                }),
              ),
            ],
          ),
          if (_isForSale) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'السعر',
                      hintText: 'مثال: 25',
                      prefixIcon: const Icon(Icons.payments_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _currency,
                    decoration: InputDecoration(
                      labelText: 'العملة',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: CurrencyService.currencies.map((c) {
                      return DropdownMenuItem(
                        value: c.code,
                        child: Text(
                          '${c.flag} ${c.symbol}',
                          style: AppTheme.cairo(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) =>
                        setState(() => _currency = value ?? CurrencyService.defaultCurrencyCode),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _showIngredientsAndSteps,
              activeThumbColor: AppTheme.primaryOrange,
              title: Text(
                'إظهار المكونات وخطوات التحضير',
                style: AppTheme.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary(context),
                ),
              ),
              subtitle: Text(
                'إن أُغلقت، لن يرى المشتري تفاصيل الوصفة',
                style: AppTheme.cairo(
                  fontSize: 11,
                  color: AppTheme.textSecondary(context),
                ),
              ),
              onChanged: (value) =>
                  setState(() => _showIngredientsAndSteps = value),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      textAlign: TextAlign.right,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppTheme.primaryGreen),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryGreen, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.borderColor(context)),
        ),
        filled: true,
        fillColor: AppTheme.inputFill(context),
      ),
    );
  }
}
