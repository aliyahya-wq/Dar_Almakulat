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
import 'package:provider/provider.dart';

class AddRecipeScreen extends StatefulWidget {
  const AddRecipeScreen({super.key});

  @override
  State<AddRecipeScreen> createState() => _AddRecipeScreenState();
}

class _AddRecipeScreenState extends State<AddRecipeScreen> {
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
  final List<String> _selectedImages = [];
  final List<Map<String, String>> _ingredients = [
    {'name': '', 'quantity': ''},
  ];
  final List<Map<String, String>> _steps = [
    {'text': '', 'duration': ''},
  ];
  bool _isLoading = false;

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

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'إضافة صورة للوصفة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryOrange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.camera_alt_rounded, color: AppTheme.primaryOrange),
                ),
                title: const Text('التقاط بالكاميرا'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.photo_library_rounded, color: AppTheme.primaryGreen),
                ),
                title: const Text('اختيار من المعرض'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    if (source == ImageSource.gallery) {
      // Allow picking multiple from gallery
      final picked = await picker.pickMultiImage(imageQuality: 75, maxWidth: 1024);
      if (picked.isEmpty) return;
      if (!mounted) return;
      setState(() => _selectedImages.addAll(picked.map((f) => f.path)));
    } else {
      final picked = await picker.pickImage(source: source, imageQuality: 75, maxWidth: 1024);
      if (picked == null) return;
      if (!mounted) return;
      setState(() => _selectedImages.add(picked.path));
    }
  }

  void _removeImage(int index) {
    setState(() => _selectedImages.removeAt(index));
  }

  void _addIngredient() {
    setState(() {
      _ingredients.add({'name': '', 'quantity': ''});
    });
  }

  void _removeIngredient(int index) {
    if (_ingredients.length > 1) {
      setState(() {
        _ingredients.removeAt(index);
      });
    }
  }

  void _addStep() {
    setState(() {
      _steps.add({'text': '', 'duration': ''});
    });
  }

  void _removeStep(int index) {
    if (_steps.length > 1) {
      setState(() {
        _steps.removeAt(index);
      });
    }
  }

  Future<void> _publishRecipe() async {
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
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    final List<String> uploadedUrls = [];
    for (int i = 0; i < _selectedImages.length; i++) {
      try {
        final imgPath = _selectedImages[i];
        final bytes = await XFile(imgPath).readAsBytes();
        final ext = imgPath.split('.').last;
        final path = 'recipes/${user.id}_${DateTime.now().millisecondsSinceEpoch}_$i.$ext';
        final url = await recipeProvider.uploadImage(bytes, path);
        if (url.isNotEmpty) uploadedUrls.add(url);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('فشل رفع الصورة ${i + 1}: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
    final String? imageUrl = uploadedUrls.isNotEmpty ? uploadedUrls.first : null;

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

    final recipe = RecipeModel(
      id: 'recipe_${DateTime.now().millisecondsSinceEpoch}',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      chefId: user.id,
      categoryId: _selectedCategoryId!,
      image: imageUrl,
      images: uploadedUrls.isNotEmpty ? uploadedUrls : (imageUrl != null ? [imageUrl] : []),
      ingredients: ingredientList,
      steps: stepList,
      cookingTime: int.tryParse(_cookingTimeController.text) ?? 30,
      servings: int.tryParse(_servingsController.text) ?? 4,
      difficulty: _selectedDifficulty ?? 'متوسط',
      isForSale: _isForSale,
      showIngredientsAndSteps: _isForSale ? _showIngredientsAndSteps : true,
      price: _isForSale ? price : 0,
      currency: _currency,
    );

    try {
      await recipeProvider.addRecipe(recipe);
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
                ? 'تم نشر الوصفة، لكن حقول البيع لم تُحفظ. شغّل ملف SQL المرفق في Supabase.'
                : 'تم نشر الوصفة بنجاح',
          ),
          backgroundColor:
              saleDropped ? const Color(0xFFFF8F00) : AppTheme.primaryGreen,
          duration: Duration(seconds: saleDropped ? 6 : 3),
        ),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _saveDraft() async {
    if (!_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم حفظ المسودة'),
        backgroundColor: Color(0xFFFF8F00),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.read<RecipeProvider>().categories;

    return Scaffold(
      appBar: AppBar(
        title: const Text('إنشاء وصفة جديدة'),
        centerTitle: true,
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Responsive.constrainWidth(
        context,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.all(Responsive.padding(context)),
            children: [
              _buildMultiImagePicker(),
              const SizedBox(height: 20),
              _buildTextField(
                controller: _titleController,
                label: 'عنوان الوصفة',
                icon: Icons.title,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'الرجاء إدخال عنوان الوصفة';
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
                  if (v == null || v.trim().isEmpty) return 'الرجاء إدخال وصف الوصفة';
                  if (v.trim().length < 10) return 'الوصف قصير جداً، أضف تفاصيل أكثر';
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
                      label: 'وقت الطبخ بالدقائق',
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
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _saveDraft,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('حفظ كمسودة'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        foregroundColor: const Color(0xFFFF8F00),
                        side: const BorderSide(color: Color(0xFFFF8F00)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _publishRecipe,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 50),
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
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.publish),
                                SizedBox(width: 8),
                                Text('نشر الوصفة'),
                              ],
                            ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ],
          ),
        ),
      ),
    );
  }

  Widget _buildMultiImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row
        Row(
          children: [
            const Icon(Icons.photo_library_rounded, color: AppTheme.primaryGreen, size: 22),
            const SizedBox(width: 8),
            const Text(
              'صور الوصفة',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            if (_selectedImages.length < 8)
              TextButton.icon(
                onPressed: _pickImages,
                icon: const Icon(Icons.add_photo_alternate_rounded, size: 20),
                label: const Text('إضافة صورة'),
                style: TextButton.styleFrom(foregroundColor: AppTheme.primaryGreen),
              ),
          ],
        ),
        const SizedBox(height: 8),
        // Images horizontal scroll
        if (_selectedImages.isEmpty)
          GestureDetector(
            onTap: _pickImages,
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                color: AppTheme.isDark(context) ? AppTheme.cardColor(context) : Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.borderColor(context), width: 1.5, style: BorderStyle.solid),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add_photo_alternate_rounded, size: 40, color: AppTheme.primaryGreen),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'أضف صور للوصفة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.primaryGreen),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'يمكنك إضافة حتى 8 صور',
                    style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
          )
        else
          SizedBox(
            height: 180,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _selectedImages.length + (_selectedImages.length < 8 ? 1 : 0),
              itemBuilder: (ctx, index) {
                if (index == _selectedImages.length) {
                  // Add more button
                  return GestureDetector(
                    onTap: _pickImages,
                    child: Container(
                      width: 140,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.isDark(context) ? AppTheme.cardColor(context) : Colors.grey[100],
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.5), width: 1.5),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_circle_rounded, color: AppTheme.primaryGreen, size: 36),
                          const SizedBox(height: 8),
                          Text(
                            'إضافة المزيد',
                            style: TextStyle(fontSize: 13, color: AppTheme.primaryGreen, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final imgPath = _selectedImages[index];
                return Stack(
                  children: [
                    Container(
                      width: 140,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 6, offset: const Offset(0, 2))],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: imgPath.startsWith('http') || kIsWeb
                            ? Image.network(imgPath, fit: BoxFit.cover, width: 140, height: 180)
                            : Image.file(File(imgPath), fit: BoxFit.cover, width: 140, height: 180),
                      ),
                    ),
                    if (index == 0)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen.withValues(alpha: 0.85),
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(14),
                              bottomRight: Radius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'الصورة الرئيسية',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 6,
                      right: 16,
                      child: GestureDetector(
                        onTap: () => _removeImage(index),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        if (_selectedImages.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '${_selectedImages.length}/8 صور • اسحب لرؤية الكل',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
          ),
      ],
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
        prefixIcon: const Icon(Icons.signal_cellular_alt, color: AppTheme.primaryGreen),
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
                const Icon(Icons.list_alt, color: AppTheme.primaryGreen, size: 22),
                const SizedBox(width: 8),
                const Text('المكونات',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  onPressed: _addIngredient,
                  icon: const Icon(Icons.add_circle, color: AppTheme.primaryGreen, size: 28),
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
                        validator: (v) {
                          if (index == 0 && (v == null || v.isEmpty)) {
                            return 'مطلوب';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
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
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
                      validator: (v) {
                        if (index == 0 && (v == null || v.isEmpty)) {
                          return 'مطلوب';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppTheme.inputFill(context),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: AppTheme.borderColor(context)),
                        ),
                        hintText: 'المدة (اختياري، مثال: 10 دقائق)',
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
    final isDark = AppTheme.isDark(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isForSale
            ? (isDark ? const Color(0xFF2E2218) : AppTheme.primaryOrangeSoft)
            : AppTheme.cardColor(context),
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
                      filled: true,
                      fillColor: AppTheme.inputFill(context),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppTheme.borderColor(context)),
                      ),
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
                      filled: true,
                      fillColor: AppTheme.inputFill(context),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppTheme.borderColor(context)),
                      ),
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
