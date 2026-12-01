import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/app_brand.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/brand_logo.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _bioController = TextEditingController();

  Uint8List? _selectedImageBytes;
  String? _imageFileName;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isChef = false;
  bool _isLoading = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _animController.forward();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _bioController.dispose();
    _animController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'الرجاء إدخال الاسم الكامل';
    }
    if (value.trim().length < 3) {
      return 'الاسم يجب أن يكون 3 أحرف على الأقل';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'الرجاء إدخال البريد الإلكتروني';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'الرجاء إدخال بريد إلكتروني صحيح';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'الرجاء إدخال رقم الهاتف';
    }
    final phoneRegex = RegExp(r'^(00|\+)?\d{8,15}$');
    if (!phoneRegex.hasMatch(value.trim())) {
      return 'الرجاء إدخال رقم هاتف صحيح';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'الرجاء إدخال كلمة المرور';
    }
    if (value.length < 6) {
      return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'الرجاء تأكيد كلمة المرور';
    }
    if (value != _passwordController.text) {
      return 'كلمتا المرور غير متطابقتين';
    }
    return null;
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, maxWidth: 512, maxHeight: 512);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _selectedImageBytes = bytes;
        _imageFileName = picked.name;
      });
    }
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'اختر صورة الملف الشخصي',
                style: AppTheme.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppTheme.primaryGreen),
                title: Text('التقاط صورة', style: AppTheme.cairo(fontSize: 15)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppTheme.primaryGreen),
                title: Text('اختيار من المعرض', style: AppTheme.cairo(fontSize: 15)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (_selectedImageBytes != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: AppTheme.error),
                  title: Text('إزالة الصورة', style: AppTheme.cairo(fontSize: 15)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _selectedImageBytes = null;
                      _imageFileName = null;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final role = _isChef ? 'chef' : 'user';
      final defaultImagePath = _selectedImageBytes == null
          ? (role == 'chef' ? 'assets/images/chef1.webp' : 'assets/images/user1.webp')
          : null;

      final user = await context.read<AuthProvider>().register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        phone: _phoneController.text.trim(),
        role: role,
        bio: _bioController.text.trim().isEmpty ? null : _bioController.text.trim(),
        imageBytes: _selectedImageBytes,
        imageFileName: _imageFileName,
        defaultImagePath: defaultImagePath,
      );

      if (user == null) return;

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم إنشاء الحساب بنجاح! مرحباً ${user.name}',
            textAlign: TextAlign.center,
            style: AppTheme.cairo(fontSize: 14, color: Colors.white),
          ),
          backgroundColor: AppTheme.oliveGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        ),
      );

      AppRoutes.navigateToHome(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            textAlign: TextAlign.center,
            style: AppTheme.cairo(fontSize: 14, color: Colors.white),
          ),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDark = AppTheme.isDark(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(
          children: [
            Container(
              height: size.height,
              decoration: BoxDecoration(
                gradient: AppTheme.backgroundGradientAdaptive(context),
              ),
            ),
            Positioned(
              top: -size.width * 0.25,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: size.width * 1.1,
                    height: size.width * 0.9,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppBrand.goldPrimary.withValues(alpha: isDark ? 0.14 : 0.08),
                          AppBrand.goldPrimary.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (isDark)
              Positioned(
                top: 18,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: ShaderMask(
                      shaderCallback: (rect) => const RadialGradient(
                        colors: [
                          Color(0x14FFFFFF),
                          Color(0x00FFFFFF),
                        ],
                        stops: [0.2, 0.9],
                      ).createShader(rect),
                      blendMode: BlendMode.dstIn,
                      child: ClipOval(
                        child: Image.asset(
                          AppBrand.logoAssetWebp,
                          width: 260,
                          height: 260,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            SizedBox(
              height: size.height,
              child: SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                        minHeight: size.height - MediaQuery.of(context).padding.top),
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: Responsive.padding(context, mobile: 20, tablet: 40),
                          ),
                          child: Column(
                            children: [
                              SizedBox(height: size.height * 0.04),
                              _buildHeader(),
                              SizedBox(height: size.height * 0.03),
                              _buildFormCard(),
                              SizedBox(height: size.height * 0.05),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final avatarSize = Responsive.screenWidth(context) < 400 ? 78.0 : 96.0;
    return Column(
      children: [
        BrandLogo(
          size: avatarSize,
          showGoldBorder: true,
          borderWidth: 2.0,
          showGlow: true,
          glowColor: AppBrand.goldPrimary,
        ),
        const SizedBox(height: 12),
        Text(
          AppBrand.name,
          style: AppTheme.cairo(
            fontSize: Responsive.fontSize(context, mobile: 26, tablet: 30),
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary(context),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'انضم لمجتمعنا من محبي الطبخ',
          style: AppTheme.cairo(
            fontSize: Responsive.fontSize(context, mobile: 15, tablet: 16),
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard() {
    final cardPadding = Responsive.padding(context, mobile: 20, tablet: 32);
    final formWidth = Responsive.maxContentWidth(context);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: formWidth),
        child: Container(
          padding: EdgeInsets.all(cardPadding),
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.borderColor(context)),
            boxShadow: AppTheme.isDark(context)
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    )
                  ]
                : AppTheme.cardShadow,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'إنشاء حساب جديد',
                  textAlign: TextAlign.center,
                  style: AppTheme.cairo(
                    fontSize: Responsive.fontSize(context, mobile: 22, tablet: 24),
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 24),
                Center(child: _buildProfileImagePicker()),
                const SizedBox(height: 20),
                _buildTextField(
                  controller: _nameController,
                  label: 'الاسم الكامل',
                  icon: Icons.person_outline,
                  validator: _validateName,
                ),
                const SizedBox(height: 14),
                _buildTextField(
                  controller: _emailController,
                  label: 'البريد الإلكتروني',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                ),
                const SizedBox(height: 14),
                _buildTextField(
                  controller: _phoneController,
                  label: 'رقم الهاتف',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: _validatePhone,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                ),
                const SizedBox(height: 14),
                _buildPasswordField(
                  controller: _passwordController,
                  label: 'كلمة المرور',
                  obscure: _obscurePassword,
                  onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
                  validator: _validatePassword,
                ),
                const SizedBox(height: 14),
                _buildPasswordField(
                  controller: _confirmPasswordController,
                  label: 'تأكيد كلمة المرور',
                  obscure: _obscureConfirmPassword,
                  onToggle: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                  validator: _validateConfirmPassword,
                ),
                const SizedBox(height: 18),
                _buildChefCheckbox(),
                const SizedBox(height: 14),
                _buildBioField(),
                const SizedBox(height: 26),
                _buildRegisterButton(),
                const SizedBox(height: 20),
                _buildLoginLink(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileImagePicker() {
    final size = 100.0;
    return GestureDetector(
      onTap: _showImagePickerOptions,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primaryGreen.withValues(alpha: 0.08),
              border: Border.all(
                color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(size / 2),
              child: _selectedImageBytes != null
                  ? Image.memory(
                      _selectedImageBytes!,
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                    )
                  : Icon(
                      Icons.person,
                      size: size * 0.45,
                      color: AppTheme.primaryGreen,
                    ),
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primaryOrange,
            ),
            child: const Icon(
              Icons.camera_alt,
              size: 18,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    TextDirection? textDirection,
    TextAlign? textAlign,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      textDirection: textDirection ?? TextDirection.rtl,
      textAlign: textAlign ?? TextAlign.right,
      style: AppTheme.cairo(fontSize: 15, color: AppTheme.textPrimary(context)),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppTheme.oliveGreen, size: 22),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      validator: validator,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
      style: AppTheme.cairo(fontSize: 15, color: AppTheme.textPrimary(context)),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(Icons.lock_outline, color: AppTheme.oliveGreen, size: 22),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: AppTheme.textSecondary(context),
            size: 22,
          ),
          onPressed: onToggle,
        ),
      ),
    );
  }

  Widget _buildChefCheckbox() {
    return Theme(
      data: Theme.of(context).copyWith(
        checkboxTheme: AppTheme.lightTheme.checkboxTheme,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _isChef ? AppTheme.primaryOrange.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _isChef ? AppTheme.primaryOrange.withValues(alpha: 0.5) : Colors.grey.shade200,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: CheckboxListTile(
                value: _isChef,
                onChanged: (val) => setState(() => _isChef = val ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'طاهٍ (شيف)',
                  style: AppTheme.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                subtitle: Text(
                  'سجل كطاهٍ لمشاركة وصفاتك مع المجتمع',
                  style: AppTheme.cairo(
                    fontSize: 12,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBioField() {
    return TextFormField(
      controller: _bioController,
      maxLines: 3,
      textDirection: TextDirection.rtl,
      style: AppTheme.cairo(fontSize: 15, color: AppTheme.textPrimary(context)),
      decoration: InputDecoration(
        labelText: 'نبذة عني (اختياري)',
        prefixIcon: Padding(
          padding: const EdgeInsets.only(bottom: 40),
          child: Icon(Icons.description_outlined, color: AppTheme.oliveGreen, size: 22),
        ),
        alignLabelWithHint: true,
      ),
    );
  }

  Widget _buildRegisterButton() {
    final btnHeight = Responsive.screenWidth(context) < 400 ? 48.0 : 54.0;
    return Container(
      height: btnHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: AppTheme.orangeGradient,
        boxShadow: AppTheme.buttonShadow,
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _register,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                'إنشاء حساب',
                style: AppTheme.cairo(
                  fontSize: Responsive.fontSize(context, mobile: 17, tablet: 18),
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'لديك حساب بالفعل؟',
          style: AppTheme.cairo(
            color: AppTheme.textSecondary(context),
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () {
            Navigator.pushReplacementNamed(context, AppRoutes.login);
          },
          child: Text(
            'تسجيل الدخول',
            style: AppTheme.cairo(
              color: AppTheme.primaryOrange,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
