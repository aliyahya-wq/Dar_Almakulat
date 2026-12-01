import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/user.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<UserModel> _users = [];
  List<UserModel> _filteredUsers = [];
  String _roleFilter = 'الكل';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    try {
      _users = await context.read<AdminProvider>().getAllUsers();
    } catch (e) {
      debugPrint('خطأ في تحميل المستخدمين: $e');
    }
    _applyFilters();
    if (mounted) setState(() => _isLoading = false);
  }

  void _showUserProfile(UserModel user) async {
    final authProvider = context.read<AuthProvider>();
    UserModel? fullUser;
    try {
      fullUser = await authProvider.getUserById(user.id);
    } catch (_) {}
    final target = fullUser ?? user;

    final roleLabel = target.isAdmin
        ? 'مدير عام'
        : target.isSecurityAdmin
            ? 'المدير الأمني (SOC)'
            : target.isChef
                ? 'شيف'
                : 'مستخدم';
    final roleColor = target.isAdmin
        ? AppTheme.error
        : target.isSecurityAdmin
            ? const Color(0xFF00E5FF)
            : target.isChef
                ? const Color(0xFFFF8F00)
                : AppTheme.primaryGreen;

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _UserProfileViewer(user: target, roleLabel: roleLabel, roleColor: roleColor),
      ),
    );
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredUsers = _users.where((user) {
        final nameMatch = user.name.toLowerCase().contains(query);
        final emailMatch = user.email.toLowerCase().contains(query);
        final roleMatch = _roleFilter == 'الكل' ||
            (_roleFilter == 'مدير' && user.isAdmin) ||
            (_roleFilter == 'شيف' && user.isChef) ||
            (_roleFilter == 'مدير أمني' && user.isSecurityAdmin) ||
            (_roleFilter == 'مستخدم' && user.role == 'user');
        return (nameMatch || emailMatch) && roleMatch;
      }).toList();
    });
  }

  void _toggleBan(UserModel user) {
    if (user.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا يمكن حظر حساب مدير'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          user.isBanned ? 'إلغاء حظر المستخدم' : 'حظر المستخدم',
        ),
        content: Text(
          user.isBanned
              ? 'هل أنت متأكد من إلغاء حظر ${user.name}؟'
              : 'هل أنت متأكد من حظر ${user.name}؟ لن يتمكن من تسجيل الدخول.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await context.read<AdminProvider>().toggleUserBan(user.id, currentlyBanned: user.isBanned);
                await _loadUsers();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        user.isBanned ? 'تم إلغاء الحظر' : 'تم حظر المستخدم',
                      ),
                      backgroundColor: AppTheme.primaryGreen,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: Text(
              user.isBanned ? 'إلغاء الحظر' : 'حظر',
              style: TextStyle(
                color: user.isBanned ? AppTheme.primaryGreen : Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _changeRole(UserModel user) {
    final roles = ['user', 'chef', 'admin', 'security_admin'];
    final roleLabels = {
      'user': 'مستخدم عادي',
      'chef': 'طباخ (شيف)',
      'admin': 'مدير عام للنظام',
      'security_admin': 'المدير الأمني (SOC)',
    };
    String selectedRole = user.role;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateSB) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('تغيير صلاحية المستخدم'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${user.name} - الصلاحية الحالية: ${roleLabels[user.role]}'),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    decoration: const InputDecoration(labelText: 'الصلاحية الجديدة'),
                    items: roles.map((r) {
                      return DropdownMenuItem(
                        value: r,
                        child: Text(roleLabels[r]!),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setStateSB(() => selectedRole = val!);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (selectedRole == user.role) {
                            Navigator.pop(ctx);
                            return;
                          }
                          setStateSB(() => isSaving = true);
                          try {
                            await context.read<AdminProvider>().changeUserRole(user.id, selectedRole);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            await _loadUsers();
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text('تم تغيير الصلاحية بنجاح'),
                                  backgroundColor: AppTheme.primaryGreen,
                                ),
                              );
                            }
                          } catch (e) {
                            setStateSB(() => isSaving = false);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  child: isSaving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('حفظ'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _deleteUser(UserModel user) {
    if (user.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا يمكن حذف حساب مدير'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('حذف المستخدم'),
        content: Text('هل أنت متأكد من حذف ${user.name}؟ لا يمكن التراجع عن هذه الخطوة.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await context.read<AdminProvider>().deleteUser(user.id);
                await _loadUsers();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم حذف المستخدم'),
                      backgroundColor: AppTheme.primaryGreen,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text(
              'حذف',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddUserDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String selectedRole = 'user';
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateSB) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('إضافة مستخدم جديد'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'الاسم الكامل'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: emailCtrl,
                      decoration: const InputDecoration(labelText: 'البريد الإلكتروني'),
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      decoration: const InputDecoration(labelText: 'رقم الهاتف'),
                      keyboardType: TextInputType.phone,
                      textDirection: TextDirection.ltr,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: passCtrl,
                      decoration: const InputDecoration(labelText: 'كلمة المرور المؤقتة'),
                      obscureText: true,
                      textDirection: TextDirection.ltr,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedRole,
                      decoration: const InputDecoration(labelText: 'الصلاحية / الدور'),
                      items: const [
                        DropdownMenuItem(value: 'user', child: Text('مستخدم عادي')),
                        DropdownMenuItem(value: 'chef', child: Text('طباخ (شيف)')),
                        DropdownMenuItem(value: 'admin', child: Text('مدير')),
                      ],
                      onChanged: (val) {
                        setStateSB(() => selectedRole = val!);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty || passCtrl.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('الرجاء تعبئة جميع الحقول المطلوبة')));
                            return;
                          }
                          setStateSB(() => isSaving = true);
                          try {
                           await context.read<AuthProvider>().register(
                              name: nameCtrl.text.trim(),
                              email: emailCtrl.text.trim(),
                              password: passCtrl.text,
                              phone: phoneCtrl.text.trim(),
                              role: selectedRole,
                            );
                            if (!context.mounted) return;
                            Navigator.pop(ctx);
                            _loadUsers();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('تم إضافة المستخدم بنجاح'),
                                backgroundColor: AppTheme.primaryGreen,
                              ),
                            );
                          } catch (e) {
                            setStateSB(() => isSaving = false);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(e.toString().replaceAll('Exception: ', '')),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  child: isSaving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('إضافة'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      title: 'إدارة المستخدمين',
      subtitle: 'إدارة الحسابات والصلاحيات وحالة المستخدمين',
      titleIcon: Icons.manage_accounts_rounded,
      currentRoute: AppRoutes.manageUsers,
      breadcrumb: 'المستخدمون',
      onRefresh: _loadUsers,
      actions: [
        AdminStatusPill(
          label: '${_filteredUsers.length} مستخدم',
          status: AdminStatus.info,
          icon: Icons.people_alt_outlined,
        ),
      ],
      child: Responsive.constrainWidth(
        context,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSearchSection(),
            const SizedBox(height: 12),
            _isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(48),
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  )
                : _filteredUsers.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadUsers,
                        color: AppTheme.primaryGreen,
                        child: ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 8),
                          itemCount: _filteredUsers.length,
                          itemBuilder: (context, index) =>
                              _buildUserCard(_filteredUsers[index]),
                        ),
                      ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchSection() {
    return AdminSectionCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      child: Column(
        children: [
          AdminSearchField(
            controller: _searchController,
            hint: 'ابحث باسم أو بريد...',
            onChanged: (_) => _applyFilters(),
            onClear: () {
              _searchController.clear();
              _applyFilters();
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildFilterChip(Icons.all_inclusive, 'الكل'),
                const SizedBox(width: 8),
                _buildFilterChip(Icons.admin_panel_settings, 'مدير'),
                const SizedBox(width: 8),
                _buildFilterChip(Icons.restaurant_rounded, 'شيف'),
                const SizedBox(width: 8),
                _buildFilterChip(Icons.person, 'مستخدم'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(IconData icon, String label) {
    return AdminFilterChip(
      label: label,
      icon: icon,
      selected: _roleFilter == label,
      onTap: () {
        setState(() => _roleFilter = label);
        _applyFilters();
      },
    );
  }

  Widget _buildEmptyState() {
    return AdminEmptyState(
      icon: Icons.people_outline_rounded,
      title: 'لا يوجد مستخدمون',
      message: 'لم يتم العثور على مستخدمين مطابقين',
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _showAddUserDialog,
              icon: const Icon(Icons.person_add_rounded, size: 22),
              label: const Text(
                'إضافة مستخدم جديد',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF8F00),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserCard(UserModel user) {
    final roleLabel = user.isAdmin
        ? 'مدير'
        : user.isChef
            ? 'شيف'
            : 'مستخدم';
    final roleColor = user.isAdmin
        ? AppTheme.error
        : user.isChef
            ? const Color(0xFFFF8F00)
            : AppTheme.primaryGreen;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showUserProfile(user),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                roleColor.withValues(alpha: 0.7),
                                roleColor.withValues(alpha: 0.2),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.transparent,
                            backgroundImage: user.profileImage != null
                                ? NetworkImage(user.profileImage!)
                                : null,
                            child: user.profileImage == null
                                ? Icon(Icons.person_rounded, color: roleColor, size: 26)
                                : null,
                          ),
                        ),
                        if (user.isBanned)
                          Positioned(
                            bottom: 0, right: 0,
                            child: Container(
                              width: 18, height: 18,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.block, color: Colors.white, size: 11),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  user.name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _buildRoleBadge(roleLabel, roleColor),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Icon(Icons.email_outlined,
                                  size: 12, color: AppTheme.textSecondary(context)),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  user.email,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary(context)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Icons.calendar_today,
                                  size: 11, color: AppTheme.textSecondary(context)),
                              const SizedBox(width: 4),
                              Text(
                                '${user.createdAt.day}/${user.createdAt.month}/${user.createdAt.year}',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary(context)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_left,
                        color: AppTheme.textSecondary(context), size: 22),
                  ],
                ),
                const Divider(height: 20),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.end,
                  children: [
                    _buildActionChip(Icons.person_rounded, 'الملف الشخصي', AppTheme.primaryGreen, () => _showUserProfile(user)),
                    _buildActionChip(Icons.restaurant_menu_rounded, 'الوصفات', const Color(0xFFFF8F00), () => Navigator.pushNamed(
                      context, AppRoutes.userProfile, arguments: user.id,
                    )),
                    if (!user.isAdmin) ...[
                      _buildActionChip(Icons.swap_horiz_rounded, 'الصلاحية', Colors.blue, () => _changeRole(user)),
                      _buildActionChip(
                        user.isBanned ? Icons.check_circle_outline : Icons.block_rounded,
                        user.isBanned ? 'إلغاء الحظر' : 'حظر',
                        user.isBanned ? AppTheme.primaryGreen : Colors.red,
                        () => _toggleBan(user),
                      ),
                      _buildActionChip(Icons.delete_outline_rounded, 'حذف', Colors.red, () => _deleteUser(user)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _buildActionChip(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserProfileViewer extends StatelessWidget {
  final UserModel user;
  final String roleLabel;
  final Color roleColor;

  const _UserProfileViewer({
    required this.user,
    required this.roleLabel,
    required this.roleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        appBar: AppBar(
          title: Text(
            'الملف الشخصي: ${user.name}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          backgroundColor: AppTheme.primaryGreen,
          iconTheme: const IconThemeData(color: Colors.white),
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardColor(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderColor(context)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: roleColor.withValues(alpha: 0.15),
                      backgroundImage: user.profileImage != null
                          ? NetworkImage(user.profileImage!)
                          : null,
                      child: user.profileImage == null
                          ? Icon(Icons.person, color: roleColor, size: 48)
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.name,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: roleColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        roleLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: roleColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _profileCard(context,
                children: [
                  _profileRow(context,Icons.email, 'البريد الإلكتروني', user.email),
                  const Divider(),
                  _profileRow(context,Icons.phone, 'رقم الهاتف', user.phone.isNotEmpty ? user.phone : 'غير محدد'),
                  const Divider(),
                  _profileRow(context,Icons.calendar_today, 'تاريخ التسجيل',
                      '${user.createdAt.day}/${user.createdAt.month}/${user.createdAt.year}'),
                  const Divider(),
                  _profileRow(context,Icons.block, 'الحالة', user.isBanned ? 'محظور' : 'نشط'),
                ],
              ),
              const SizedBox(height: 12),
              _profileCard(context,
                children: [
                  _profileRow(context,Icons.favorite, 'المفضلة', '${user.favoriteRecipeIds.length} وصفة'),
                  const Divider(),
                  _profileRow(context,Icons.people, 'المتابعون', '${user.followersIds.length}'),
                  const Divider(),
                  _profileRow(context,Icons.person_add, 'يتابع', '${user.followingChefIds.length}'),
                ],
              ),
              if (user.bio != null && user.bio!.isNotEmpty) ...[
                const SizedBox(height: 12),
                _profileCard(context,
                  children: [
                    _profileRow(context,Icons.info, 'نبذة', user.bio!),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileCard(BuildContext context, {required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _profileRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppTheme.primaryGreen),
          const SizedBox(width: 12),
          Text(
            '$label: ',
            style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 14),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: AppTheme.textPrimary(context),
              ),
              textDirection: TextDirection.ltr,
            ),
          ),
        ],
      ),
    );
  }
}
