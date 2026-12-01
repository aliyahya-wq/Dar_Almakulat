import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../services/supabase_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/app_image.dart';

class ChatRequestsScreen extends StatefulWidget {
  const ChatRequestsScreen({super.key});

  @override
  State<ChatRequestsScreen> createState() => _ChatRequestsScreenState();
}

class _ChatRequestsScreenState extends State<ChatRequestsScreen> {
  List<Map<String, dynamic>> _requestsWithSender = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() => _isLoading = true);
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final chatProvider = context.read<ChatProvider>();
    await chatProvider.loadPendingRequests(user.id);

    _requestsWithSender = [];
    for (final req in chatProvider.pendingRequests) {
      final sender = await SupabaseService.getUserById(req.senderId);
      _requestsWithSender.add({'request': req, 'sender': sender});
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _acceptRequest(String requestId) async {
    await context.read<ChatProvider>().acceptRequest(requestId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم قبول الطلب، أصبح بإمكان الطرف الآخر بدء المحادثة',
          style: AppTheme.cairo(fontSize: 13, color: Colors.white),
        ),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
    _loadRequests();
  }

  Future<void> _rejectRequest(String requestId) async {
    await context.read<ChatProvider>().rejectRequest(requestId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم رفض طلب المراسلة',
          style: AppTheme.cairo(fontSize: 13, color: Colors.white),
        ),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
    _loadRequests();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'طلبات المراسلة',
            style: AppTheme.cairo(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          backgroundColor: AppTheme.primaryGreen,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _requestsWithSender.isEmpty
                ? EmptyStatePresets.noChats()
                : RefreshIndicator(
                    onRefresh: _loadRequests,
                    child: ListView.separated(
                      padding: EdgeInsets.all(Responsive.padding(context, mobile: 16, tablet: 24)),
                      itemCount: _requestsWithSender.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = _requestsWithSender[index];
                        return _buildRequestCard(item);
                      },
                    ),
                  ),
      ),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> item) {
    final request = item['request'] as dynamic;
    final sender = item['sender'] as dynamic;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                AppAvatar(
                  imageUrl: sender?.profileImage,
                  name: sender?.name ?? '؟',
                  radius: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sender?.name ?? 'مستخدم',
                        style: AppTheme.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'يريد مراسلتك',
                        style: AppTheme.cairo(
                          fontSize: 13,
                          color: AppTheme.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _acceptRequest(request.id);
                    },
                    icon: const Icon(Icons.check, size: 18),
                    label: Text(
                      'قبول',
                      style: AppTheme.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _rejectRequest(request.id);
                    },
                    icon: const Icon(Icons.close, size: 18),
                    label: Text(
                      'رفض',
                      style: AppTheme.cairo(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.error,
                      side: const BorderSide(color: AppTheme.error),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
