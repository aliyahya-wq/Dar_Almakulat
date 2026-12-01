import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_image.dart';

class FollowersScreen extends StatefulWidget {
  const FollowersScreen({super.key});

  @override
  State<FollowersScreen> createState() => _FollowersScreenState();
}

class _FollowersScreenState extends State<FollowersScreen> {
  bool _initialized = false;
  UserModel? _user;
  List<UserModel> _followers = [];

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
    final followers = <UserModel>[];
    for (final id in user.followersIds) {
      final follower = await context.read<AuthProvider>().getUserById(id);
      if (follower != null) followers.add(follower);
    }
    if (mounted) {
      setState(() => _followers = followers);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null && _initialized) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('المتابعون'),
          backgroundColor: AppTheme.primaryGreen,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: Text('يجب تسجيل الدخول أولاً')),
      );
    }

    final followers = _followers;

    return Scaffold(
      appBar: AppBar(
        title: Text('المتابعون (${followers.length})'),
        centerTitle: true,
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: followers.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text('لا يوجد متابعون بعد',
                      style: TextStyle(fontSize: 18, color: Colors.grey[500])),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppTheme.primaryGreen,
              child: ListView.builder(
              padding: EdgeInsets.all(Responsive.padding(context, mobile: 12)),
              itemCount: followers.length,
              itemBuilder: (context, index) {
                final follower = followers[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.userProfile,
                      arguments: {'userId': follower.id},
                    ),
                    leading: AppAvatar(
                      imageUrl: follower.profileImage,
                      name: follower.name,
                      radius: 24,
                    ),
                    title: Text(follower.name,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(follower.bio ?? '',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                );
              },
            ),
          ),
    );
  }
}
