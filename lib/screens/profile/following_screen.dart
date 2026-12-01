import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_image.dart';

class FollowingScreen extends StatefulWidget {
  const FollowingScreen({super.key});

  @override
  State<FollowingScreen> createState() => _FollowingScreenState();
}

class _FollowingScreenState extends State<FollowingScreen> {
  bool _initialized = false;
  UserModel? _user;
  List<UserModel> _followedChefs = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadData();
    }
  }

  Future<void> _loadData() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      if (mounted) setState(() => _user = null);
      return;
    }
    setState(() => _user = user);
    final followedChefs = <UserModel>[];
    for (final id in user.followingChefIds) {
      final chef = await context.read<AuthProvider>().getUserById(id);
      if (chef != null) followedChefs.add(chef);
    }
    if (mounted) {
      setState(() => _followedChefs = followedChefs);
    }
  }

  Future<void> _unfollowChef(String chefId, String chefName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('إلغاء المتابعة'),
        content: Text('هل أنت متأكد من إلغاء متابعة $chefName؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;
    try {
      await context.read<AuthProvider>().unfollowChef(chefId);
      if (mounted) {
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null && _initialized) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('الطهاة المتابعون'),
          backgroundColor: AppTheme.primaryGreen,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: Text('يجب تسجيل الدخول أولاً')),
      );
    }

    final followedChefs = _followedChefs;

    return Scaffold(
      appBar: AppBar(
        title: Text('الطهاة المتابعون (${followedChefs.length})'),
        centerTitle: true,
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: followedChefs.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline,
                      size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text('لا تتابع أي شيف بعد',
                      style:
                          TextStyle(fontSize: 18, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Text('استكشف الطهاة وتابع المفضل منهم',
                      style:
                          TextStyle(fontSize: 14, color: Colors.grey[500])),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppTheme.primaryGreen,
              child: ListView.builder(
              padding: EdgeInsets.all(Responsive.padding(context, mobile: 12)),
              itemCount: followedChefs.length,
              itemBuilder: (context, index) {
                final chef = followedChefs[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.userProfile,
                      arguments: {'userId': chef.id},
                    ),
                    leading: AppAvatar(
                      imageUrl: chef.profileImage,
                      name: chef.name,
                      radius: 24,
                    ),
                    title: Text(chef.name,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(chef.bio ?? '',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: TextButton(
                      onPressed: () => _unfollowChef(chef.id, chef.name),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.grey[600],
                        side: BorderSide(color: Colors.grey[300]!),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text('إلغاء المتابعة'),
                    ),
                  ),
                );
              },
            ),
          ),
    );
  }
}
