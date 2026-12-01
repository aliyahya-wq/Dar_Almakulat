import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/report.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';
import '../../utils/responsive.dart';

class ChefApplicationScreen extends StatefulWidget {
  const ChefApplicationScreen({super.key});

  @override
  State<ChefApplicationScreen> createState() => _ChefApplicationScreenState();
}

class _ChefApplicationScreenState extends State<ChefApplicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _specialtyController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioController = TextEditingController();
  final _portfolioController = TextEditingController();
  String? _selectedExperience;
  XFile? _profileImage;
  bool _agreeToTerms = false;
  bool _isSubmitting = false;

  final List<String> _experienceLevels = [
    'مبتدئ (أقل من سنة)',
    'متوسط (1-3 سنوات)',
    'متمرس (3-5 سنوات)',
    'خبير (أكثر من 5 سنوات)',
  ];

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) {
      _nameController.text = user.name;
      _emailController.text = user.email;
    }
  }

  void _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _profileImage = pickedFile);
    }
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'يجب الموافقة على الشروط والأحكام',
            style: AppTheme.cairo(color: Colors.white),
          ),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final currentUser = context.read<AuthProvider>().currentUser;
      final report = ReportModel(
        id: 'app_${DateTime.now().microsecondsSinceEpoch}',
        reporterId: currentUser?.id ?? '',
        target: ReportTarget.user,
        targetId: currentUser?.id ?? '',
        reason: 'طلب ترقية إلى حساب شيف',
        description: 'الاسم: ${_nameController.text.trim()}\nالبريد: ${_emailController.text.trim()}\nالتخصص: ${_specialtyController.text.trim()}\nالمستوى: ${_selectedExperience ?? 'غير محدد'}\nالخبرة: ${_experienceController.text.trim()} سنوات\nالنبذة: ${_bioController.text.trim()}',
      );
      await SupabaseService.addReport(report);
    } catch (_) {
      // Continue gracefully even if offline
    }

    if (mounted) setState(() => _isSubmitting = false);

    if (mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            'تم إرسال طلبك',
            style: AppTheme.cairo(fontWeight: FontWeight.w700),
          ),
          content: Text(
            'تم إرسال طلب انضمامك بنجاح. سيتم مراجعته من قبل الإدارة والرد عليك خلال 24-48 ساعة.',
            style: AppTheme.cairo(fontSize: 14),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: Text(
                'حسناً',
                style: AppTheme.cairo(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'طلب انضمام كطاهٍ',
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
        body: Responsive.constrainWidth(
          context,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: EdgeInsets.all(Responsive.padding(context)),
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildProfileImagePicker(),
                const SizedBox(height: 20),
                _buildPersonalInfoSection(),
                const SizedBox(height: 20),
                _buildProfessionalInfoSection(),
                const SizedBox(height: 20),
                _buildPortfolioSection(),
                const SizedBox(height: 20),
                _buildTermsSection(),
                const SizedBox(height: 24),
                _buildSubmitButton(),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.orangeGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.buttonShadow,
      ),
      child: Column(
        children: [
          const Icon(
            Icons.restaurant_menu,
            size: 48,
            color: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            'انضم إلى فريق الطهاة',
            style: AppTheme.cairo(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'شارك وصفاتك مع الآلاف من المستخدمين',
            style: AppTheme.cairo(
              fontSize: 14,
              color: Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileImagePicker() {
    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppTheme.oliveGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(60),
                border: Border.all(
                  color: AppTheme.oliveGreen.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: _profileImage != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(60),
                      child: Image.asset(
                        _profileImage!.path,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.person,
                          size: 50,
                          color: AppTheme.oliveGreen,
                        ),
                      ),
                    )
                  : Icon(
                      Icons.camera_alt_outlined,
                      size: 40,
                      color: AppTheme.oliveGreen,
                    ),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _pickImage,
            child: Text(
              'إضافة صورة شخصية',
              style: AppTheme.cairo(
                fontSize: 13,
                color: AppTheme.primaryOrange,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoSection() {
    return _buildSection(
      title: 'المعلومات الشخصية',
      icon: Icons.person_outlined,
      children: [
        _buildTextField(
          controller: _nameController,
          label: 'الاسم الكامل',
          icon: Icons.person,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'الاسم مطلوب';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: _emailController,
          label: 'البريد الإلكتروني',
          icon: Icons.email,
          keyboardType: TextInputType.emailAddress,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'البريد الإلكتروني مطلوب';
            }
            if (!value.contains('@')) {
              return 'البريد الإلكتروني غير صحيح';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        _buildDropdownField(
          value: _selectedExperience,
          label: 'مستوى الخبرة',
          icon: Icons.work_outline,
          items: _experienceLevels,
          onChanged: (value) => setState(() => _selectedExperience = value),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'يرجى اختيار مستوى الخبرة';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildProfessionalInfoSection() {
    return _buildSection(
      title: 'المعلومات المهنية',
      icon: Icons.restaurant_menu,
      children: [
        _buildTextField(
          controller: _specialtyController,
          label: 'التخصص الرئيسي',
          icon: Icons.fastfood,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'التخصص مطلوب';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: _experienceController,
          label: 'سنوات الخبرة',
          icon: Icons.timeline,
          keyboardType: TextInputType.number,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'سنوات الخبرة مطلوبة';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: _bioController,
          label: 'نبذة عنك',
          icon: Icons.info_outline,
          maxLines: 3,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'نبذة عنك مطلوبة';
            }
            if (value.trim().length < 50) {
              return 'النبذة يجب أن تكون 50 حرف على الأقل';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildPortfolioSection() {
    return _buildSection(
      title: 'أعمالك السابقة',
      icon: Icons.work_outline,
      children: [
        _buildTextField(
          controller: _portfolioController,
          label: 'رابط معرض أعمالك (اختياري)',
          icon: Icons.link,
          keyboardType: TextInputType.url,
        ),
        const SizedBox(height: 12),
        Text(
          'يمكنك إضافة رابط لصفحتك على إنستغرام أو فيسبوك أو موقع شخصي',
          style: AppTheme.cairo(
            fontSize: 12,
            color: AppTheme.textSecondaryLight,
          ),
        ),
      ],
    );
  }

  Widget _buildTermsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: _agreeToTerms,
                onChanged: (value) {
                  setState(() => _agreeToTerms = value ?? false);
                },
                activeColor: AppTheme.primaryOrange,
              ),
              Expanded(
                child: Text(
                  'أوافق على شروط وأحكام الانضمام كطاهٍ',
                  style: AppTheme.cairo(
                    fontSize: 13,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'بتقديم هذا الطلب، أنت توافق على: '
            'الالتزام بمعايير المحتوى، عدم نشر محتوى مخالف، '
            'الاحترام بالمستخدمين، والالتزام بسياسات التطبيق.',
            style: AppTheme.cairo(
              fontSize: 11,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppTheme.primaryOrange),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTheme.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryOrange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: AppTheme.cairo(fontSize: 14, color: AppTheme.textPrimary(context)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTheme.cairo(
          color: AppTheme.textSecondary(context),
          fontSize: 13,
        ),
        prefixIcon: Icon(icon, color: AppTheme.oliveGreen, size: 20),
        filled: true,
        fillColor: AppTheme.inputFill(context),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.borderColor(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.borderColor(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppTheme.primaryOrange, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildDropdownField({
    required String? value,
    required String label,
    required IconData icon,
    required List<String> items,
    required void Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      onChanged: onChanged,
      validator: validator,
      dropdownColor: AppTheme.cardColor(context),
      style: AppTheme.cairo(fontSize: 14, color: AppTheme.textPrimary(context)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTheme.cairo(
          color: AppTheme.textSecondary(context),
          fontSize: 13,
        ),
        prefixIcon: Icon(icon, color: AppTheme.oliveGreen, size: 20),
        filled: true,
        fillColor: AppTheme.inputFill(context),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.borderColor(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.borderColor(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppTheme.primaryOrange, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      items: items.map((item) {
        return DropdownMenuItem(
          value: item,
          child: Text(
            item,
            style: AppTheme.cairo(fontSize: 14, color: AppTheme.textPrimary(context)),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _submitApplication,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryOrange,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade300,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: _isSubmitting
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Text(
                'إرسال طلب الانضمام',
                style: AppTheme.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _specialtyController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    _portfolioController.dispose();
    super.dispose();
  }
}
