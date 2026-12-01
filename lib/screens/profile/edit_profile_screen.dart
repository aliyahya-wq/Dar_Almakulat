import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_image.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _bioController;
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;

  bool _isLoading = false;
  bool _obscureNewPass = true;
  bool _obscureConfirmPass = true;
  bool _showPasswordSection = false;

  String? _selectedImage;
  Uint8List? _newImageBytes;
  String? _newImageFileName;

  static const Color _espresso = Color(0xFF1C1310);
  static const Color _cardBorder = Color(0xFFF1E7DF);

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;
    _nameController = TextEditingController(text: user?.name ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _bioController = TextEditingController(text: user?.bio ?? '');
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _selectedImage = user?.profileImage;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _pickImage() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
              Text(
                'اختيار صورة الملف الشخصي',
                style: AppTheme.cairo(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _espresso,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryOrange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.camera_alt_rounded,
                      color: AppTheme.primaryOrange),
                ),
                title: Text(
                  'التقاط بالكاميرا',
                  style: AppTheme.cairo(
                      fontWeight: FontWeight.w700, color: _espresso),
                ),
                subtitle: Text(
                  'التقط صورة شخصية جديدة الآن',
                  style: AppTheme.cairo(
                      fontSize: 12, color: AppTheme.textSecondaryLight),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickSource(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.photo_library_rounded,
                      color: AppTheme.primaryGreen),
                ),
                title: Text(
                  'اختيار من الاستوديو',
                  style: AppTheme.cairo(
                      fontWeight: FontWeight.w700, color: _espresso),
                ),
                subtitle: Text(
                  'اختر من الصور المحفوظة في جهازك',
                  style: AppTheme.cairo(
                      fontSize: 12, color: AppTheme.textSecondaryLight),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickSource(ImageSource.gallery);
                },
              ),
              if (_selectedImage != null || _newImageBytes != null)
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: Colors.red),
                  ),
                  title: Text(
                    'إزالة الصورة الحالية',
                    style: AppTheme.cairo(
                        fontWeight: FontWeight.w700, color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _selectedImage = null;
                      _newImageBytes = null;
                      _newImageFileName = null;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickSource(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 82,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final ext = picked.name.split('.').last;
      setState(() {
        _newImageBytes = bytes;
        _newImageFileName =
            'profile_${DateTime.now().millisecondsSinceEpoch}.$ext';
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ أثناء اختيار الصورة: $e',
                style: AppTheme.cairo(color: Colors.white)),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    // رفع الصورة الجديدة إن وجدت
    String? finalImageUrl = _selectedImage;
    if (_newImageBytes != null && _newImageFileName != null) {
      try {
        final uploadedUrl = await authProvider.uploadProfileImage(
          _newImageBytes!,
          _newImageFileName!,
        );
        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
          finalImageUrl = uploadedUrl;
        } else {
          setState(() => _isLoading = false);
          messenger.showSnackBar(
            SnackBar(
              content: Text('تعذر رفع الصورة، يرجى المحاولة مرة أخرى',
                  style: AppTheme.cairo(color: Colors.white)),
              backgroundColor: AppTheme.error,
            ),
          );
          return;
        }
      } catch (e) {
        setState(() => _isLoading = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text('فشل رفع الصورة: $e'.replaceAll('Exception: ', ''),
                style: AppTheme.cairo(color: Colors.white)),
            backgroundColor: AppTheme.error,
          ),
        );
        return;
      }
    }

    final updatedUser = user.copyWith(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      bio: _bioController.text.trim(),
      profileImage: finalImageUrl,
      clearProfileImage: finalImageUrl == null,
    );

    try {
      await authProvider.updateProfile(updatedUser);

      // تحديث كلمة المرور إن تم إدخالها
      final newPass = _newPasswordController.text.trim();
      if (newPass.isNotEmpty) {
        await authProvider.updatePassword(newPass);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('فشل حفظ البيانات: $e'.replaceAll('Exception: ', ''),
              style: AppTheme.cairo(color: Colors.white)),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = false);

    messenger.showSnackBar(
      SnackBar(
        content: Text('تم حفظ البيانات الشخصية بنجاح!',
            style: AppTheme.cairo(
                color: Colors.white, fontWeight: FontWeight.w700)),
        backgroundColor: AppTheme.primaryGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text(
          'تعديل البيانات الشخصية',
          style: AppTheme.cairo(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: _espresso,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'حفظ',
            icon: const Icon(Icons.check_rounded, color: Colors.white),
            onPressed: _isLoading ? null : _saveProfile,
          ),
        ],
      ),
      body: Responsive.constrainWidth(
        context,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.padding(context, mobile: 18),
            vertical: 20,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildAvatarSection(),
                const SizedBox(height: 24),
                _buildCardSection(
                  title: 'المعلومات الشخصية',
                  icon: Icons.person_outline_rounded,
                  children: [
                    _buildTextField(
                      controller: _nameController,
                      label: 'الاسم الكامل',
                      icon: Icons.badge_outlined,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'الرجاء إدخال الاسم';
                        }
                        if (v.trim().length < 3) {
                          return 'الاسم يجب أن يكون 3 أحرف على الأقل';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    _buildTextField(
                      controller: _emailController,
                      label: 'البريد الإلكتروني',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'الرجاء إدخال البريد الإلكتروني';
                        }
                        if (!v.contains('@') || !v.contains('.')) {
                          return 'البريد الإلكتروني غير صحيح';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    _buildTextField(
                      controller: _phoneController,
                      label: 'رقم الجوال',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'الرجاء إدخال رقم الجوال';
                        }
                        if (v.trim().length < 8) {
                          return 'رقم الجوال غير صحيح';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    _buildTextField(
                      controller: _bioController,
                      label: 'نبذة عني / التخصص',
                      icon: Icons.menu_book_outlined,
                      maxLines: 3,
                      validator: (v) {
                        if (v != null && v.length > 250) {
                          return 'النبذة يجب ألا تتجاوز 250 حرف';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _buildPasswordCard(),
                const SizedBox(height: 28),
                _buildActionButtons(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection() {
    return Center(
      child: GestureDetector(
        onTap: _pickImage,
        child: Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryOrange, Color(0xFFFFB25E)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryOrange.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: _newImageBytes != null
                  ? CircleAvatar(
                      radius: 56,
                      backgroundImage: MemoryImage(_newImageBytes!),
                    )
                  : AppAvatar(
                      imageUrl: _selectedImage,
                      name: _nameController.text,
                      radius: 56,
                    ),
            ),
            Positioned(
              bottom: 2,
              right: 2,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.primaryOrange, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTheme.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _espresso,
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

  Widget _buildPasswordCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () =>
                setState(() => _showPasswordSection = !_showPasswordSection),
            borderRadius: BorderRadius.circular(12),
            child: Row(
              children: [
                const Icon(Icons.lock_reset_rounded,
                    color: AppTheme.primaryOrange, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تغيير كلمة المرور',
                        style: AppTheme.cairo(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _espresso,
                        ),
                      ),
                      Text(
                        'اترك الحقول فارغة إذا كنت لا ترغب بتغييرها',
                        style: AppTheme.cairo(
                          fontSize: 11.5,
                          color: AppTheme.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  _showPasswordSection
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppTheme.primaryOrange,
                ),
              ],
            ),
          ),
          if (_showPasswordSection) ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: _newPasswordController,
              obscureText: _obscureNewPass,
              style: AppTheme.cairo(fontSize: 14, color: _espresso),
              validator: (v) {
                if (v != null && v.isNotEmpty && v.length < 6) {
                  return 'كلمة المرور يجب أن تتكون من 6 خانات على الأقل';
                }
                return null;
              },
              decoration: _inputDecoration(
                label: 'كلمة المرور الجديدة',
                icon: Icons.lock_outline_rounded,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureNewPass
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppTheme.textSecondaryLight,
                    size: 20,
                  ),
                  onPressed: () =>
                      setState(() => _obscureNewPass = !_obscureNewPass),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: _obscureConfirmPass,
              style: AppTheme.cairo(fontSize: 14, color: _espresso),
              validator: (v) {
                if (_newPasswordController.text.isNotEmpty) {
                  if (v == null || v.isEmpty) {
                    return 'الرجاء تأكيد كلمة المرور';
                  }
                  if (v != _newPasswordController.text) {
                    return 'كلمتا المرور غير متطابقتين';
                  }
                }
                return null;
              },
              decoration: _inputDecoration(
                label: 'تأكيد كلمة المرور الجديدة',
                icon: Icons.lock_clock_outlined,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirmPass
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppTheme.textSecondaryLight,
                    size: 20,
                  ),
                  onPressed: () => setState(
                      () => _obscureConfirmPass = !_obscureConfirmPass),
                ),
              ),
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
      style: AppTheme.cairo(fontSize: 14, color: _espresso),
      decoration: _inputDecoration(label: label, icon: icon),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: AppTheme.cairo(
        color: AppTheme.textSecondaryLight,
        fontSize: 13,
      ),
      prefixIcon: Icon(icon, color: AppTheme.primaryOrange, size: 20),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppTheme.primaryOrange, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppTheme.error),
      ),
      filled: true,
      fillColor: const Color(0xFFFAFAFA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _isLoading ? null : () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: _cardBorder, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'إلغاء',
              style: AppTheme.cairo(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondaryLight,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _saveProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              elevation: 4,
              shadowColor: AppTheme.primaryOrange.withValues(alpha: 0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.save_rounded, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'حفظ التغييرات',
                        style: AppTheme.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
