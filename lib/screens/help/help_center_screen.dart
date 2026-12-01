import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/recipe.dart';
import '../../providers/recipe_provider.dart';
import '../../services/platform_intelligence_service.dart';
import '../../widgets/app_footer.dart';
import '../../widgets/app_image.dart';
import '../../utils/responsive.dart';

class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();
  final TextEditingController _reportController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  String _selectedIssue = '';
  bool _isAITyping = false;

  // ─── رسائل محادثة مساعد الذكاء الاصطناعي ───
  final List<_ChatMessage> _messages = [];

  // ─── اقتراحات الأسئلة السريعة ───
  final List<String> _quickPrompts = [
    '💡 اقترح لي وجبة سريعة ولذيذة',
    '👨‍🍳 كيف أصبح طاهياً معتمداً؟',
    '🥦 عندي مكونات بالثلاجة وأريد وصفة',
    '📖 كيف أحمّل كتب الطبخ PDF؟',
    '🥛 ما هو أفضل بديل لكريمة الطبخ؟',
    '📅 كيف أستخدم مخطط الوجبات الأسبوعي؟',
    '🔒 كيف أضمن أمان حسابي والجلسات؟',
  ];

  final List<Map<String, dynamic>> _faqItems = [
    {
      'question': 'كيف أضيف وصفة جديدة إلى المنصة؟',
      'answer':
          'يمكنك إضافة وصفة جديدة بالضغط على الزر العائم (+) في الصفحة الرئيسية أو من قائمة حسابك الشخصي. لإضافة وصفات مميزة ونشرها للمجتمع، يتطلب أن تكون طاهياً معتمداً. يمكنك تقديم طلب من "طلب الانضمام كطاهٍ" في الإعدادات.',
      'icon': Icons.restaurant_menu,
    },
    {
      'question': 'كيف أصبح طاهياً معتمداً وأبيع كتبي ووصفاتي؟',
      'answer':
          'من صفحة الإعدادات، اختر "طلب الانضمام كطاهٍ"، ثم املأ استمارة الخبرة والتخصص. بمجرد المراجعة والاعتماد، ستحصل على شارة الشيف الموثق وستتمكن من إنشاء ونشر كتب الطبخ PDF وتحقيق عوائد مجزية.',
      'icon': Icons.verified_user_rounded,
    },
    {
      'question': 'كيف أستخدم مخطط الوجبات الأسبوعي؟',
      'answer':
          'من الشريط السفلي، اضغط على أيقونة التقويم للدخول إلى "مخطط الوجبات". يمكنك جدولة وجبات الفطور والغداء والعشاء لكل يوم من السبت حتى الجمعة بضغطة زر واحدة لتنظيم جدولك العائلي.',
      'icon': Icons.calendar_month_rounded,
    },
    {
      'question': 'كيف أحفظ وصفة في مجموعاتي الخاصة؟',
      'answer':
          'من صفحة أي وصفة، اضغط على زر حفظ في المجموعة، أو ادخل على "مجموعات الوصفات" في الإعدادات لإنشاء مجلدات مخصصة مثل (حلويات العيد، أطباق حمية، أكلات سريعة).',
      'icon': Icons.bookmark_added_rounded,
    },
    {
      'question': 'ما هو مركز التحقيق الأمني (SOC)؟',
      'answer':
          'هو نظام أمني متقدم مفصول تماماً عن لوحة التحكم العامة، مخصص للرصد الجنائي الرقمي وحماية المنصة من التهديدات السيبرانية وتشفير كافة الجلسات بتشفير عالي المستوى TLS 1.3.',
      'icon': Icons.security_rounded,
    },
    {
      'question': 'كيف أسجل الخروج من جميع الأجهزة النشطة؟',
      'answer':
          'لحماية خصوصيتك في حال استخدام جهاز عام، توجّه إلى الإعدادات > تسجيل الخروج من جميع الأجهزة. سيتم فوراً إنهاء كافة الجلسات النشطة باستثناء جلستك الحالية.',
      'icon': Icons.devices_other_rounded,
    },
  ];

  final List<String> _issueTypes = [
    'مشكلة تقنية في التطبيق',
    'محتوى أو وصفة غير لائقة',
    'مشكلة في حساب الطاهي أو الدخول',
    'اقتراح لتطوير المنصة',
    'استفسار عن كتب الطبخ أو الفيديوهات',
    'أخرى',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // إضافة رسالة ترحيبية ذكية أولى من الشيف الذكي
    _messages.add(
      _ChatMessage(
        text: 'مرحباً بك في مركز المساعدة الذكي لمنصة **دار المأكولات**! 👨‍🍳✨\n\n'
            'أنا مساعد الذكاء الاصطناعي المتخصص في محتوى المنصة وفنون الطبخ. '
            'يمكنك سؤالي عن أي شيء: اقتراح أطباق من مكونات ثلاجتك، بدائل المكونات، خطوات الانضمام كطاهٍ، أو كيفية استخدام مميزات الموقع.',
        isAI: true,
        timestamp: DateTime.now(),
        quickPrompts: [
          '💡 اقترح لي وجبة غداء',
          '👨‍🍳 كيف أنضم كطاهٍ معتمد؟',
          '📖 كتب الطبخ PDF',
          '🥦 بدائل كريمة الطبخ',
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _chatController.dispose();
    _reportController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _handleUserSendMessage([String? directText]) {
    final query = directText ?? _chatController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _messages.add(_ChatMessage(
        text: query,
        isAI: false,
        timestamp: DateTime.now(),
      ));
      _isAITyping = true;
    });

    _chatController.clear();
    _scrollToBottom();

    // استدعاء محرك الذكاء الاصطناعي الفوري
    Future.delayed(const Duration(milliseconds: 550), () {
      if (!mounted) return;
      final recipeProvider = context.read<RecipeProvider>();
      final response = recipeProvider.askAIAssistant(query);

      setState(() {
        _isAITyping = false;
        _messages.add(_ChatMessage(
          text: response.text,
          isAI: true,
          timestamp: DateTime.now(),
          matchedRecipes: response.matchedRecipes,
          actionType: response.actionType,
          actionLabel: response.actionLabel,
          quickPrompts: response.quickPrompts,
        ));
      });
      _scrollToBottom();
    });
  }

  void _handleAIAction(AIActionType actionType) {
    switch (actionType) {
      case AIActionType.navigateChefApplication:
        Navigator.pushNamed(context, AppRoutes.chefApplication);
        break;
      case AIActionType.navigateMealPlanner:
        Navigator.pushNamed(context, AppRoutes.mealPlanner);
        break;
      case AIActionType.navigateCookbooks:
        Navigator.pushNamed(context, AppRoutes.cookbooks);
        break;
      case AIActionType.navigateSettings:
        Navigator.pushNamed(context, AppRoutes.settings);
        break;
      case AIActionType.openRecipe:
      case AIActionType.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_awesome_rounded, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Text(
                'مركز المساعدة والذكاء الاصطناعي',
                style: AppTheme.cairo(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          centerTitle: true,
          backgroundColor: AppTheme.isDark(context) ? AppTheme.surfaceDark : AppTheme.primaryOrange,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            indicatorWeight: 3.5,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            labelStyle: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800),
            unselectedLabelStyle: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w600),
            tabs: const [
              Tab(
                icon: Icon(Icons.smart_toy_rounded, size: 20),
                text: 'مساعد الذكاء الاصطناعي',
              ),
              Tab(
                icon: Icon(Icons.menu_book_rounded, size: 20),
                text: 'دليل المنصة والأسئلة الشائعة',
              ),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildAIChatView(),
            _buildFAQAndGuidesView(),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 1. واجهة محادثة مساعد الذكاء الاصطناعي (AI Interactive Chat)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildAIChatView() {
    return Column(
      children: [
        // شريط حالة المساعد الذكي
        _buildAIAssistantStatusBar(),

        // قائمة الرسائل
        Expanded(
          child: ListView.builder(
            controller: _chatScrollController,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            itemCount: _messages.length + (_isAITyping ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == _messages.length && _isAITyping) {
                return _buildTypingIndicatorBubble();
              }
              final msg = _messages[index];
              return _buildMessageBubble(msg);
            },
          ),
        ),

        // شريط الاقتراحات السريعة القابلة للنقر
        _buildQuickPromptsBar(),

        // حقل إدخال الرسالة
        _buildChatInputField(),
      ],
    );
  }

  Widget _buildAIAssistantStatusBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        border: Border(
          bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppTheme.primaryOrange.withValues(alpha: 0.12),
                child: const Icon(Icons.psychology_rounded,
                    color: AppTheme.primaryOrange, size: 20),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    Text(
                      'شيف المعرفة الذكي',
                      style: AppTheme.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'AI متصل فائق السرعة',
                        style: AppTheme.cairo(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF10B981),
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  'مدرب على كامل وصفات المنصة، بدائل المكونات، والدعم الفني',
                  style: AppTheme.cairo(
                    fontSize: 10.5,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'مسح المحادثة',
            icon: const Icon(Icons.refresh_rounded, size: 20, color: Colors.grey),
            onPressed: () {
              setState(() {
                _messages.clear();
                _messages.add(
                  _ChatMessage(
                    text: 'تمت إعادة ضبط المحادثة بنجاح. كيف يمكنني مساعدتك في عالم الطهي والمنصة الآن؟ 🍽️',
                    isAI: true,
                    timestamp: DateTime.now(),
                    quickPrompts: [
                      '💡 اقترح لي وجبة غداء',
                      '👨‍🍳 كيف أنضم كطاهٍ معتمد؟',
                      '📖 كتب الطبخ PDF',
                    ],
                  ),
                );
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(_ChatMessage message) {
    final isAI = message.isAI;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: isAI ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isAI) ...[
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: AppTheme.orangeGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryOrange.withValues(alpha: 0.25),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 15),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isAI ? CrossAxisAlignment.start : CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isAI ? (AppTheme.isDark(context) ? const Color(0xFF222228) : Colors.white) : AppTheme.primaryOrange,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isAI ? 4 : 16),
                      bottomRight: Radius.circular(isAI ? 16 : 4),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isAI ? 0.04 : 0.12),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                    border: isAI
                        ? Border.all(color: AppTheme.borderColor(context))
                        : null,
                  ),
                  child: Text(
                    message.text,
                    style: AppTheme.cairo(
                      fontSize: 13,
                      color: isAI ? AppTheme.textPrimary(context) : Colors.white,
                      height: 1.55,
                      fontWeight: isAI ? FontWeight.w500 : FontWeight.w600,
                    ),
                  ),
                ),

                // بطاقات الوصفات المطابقة المضمنة في الرد
                if (message.matchedRecipes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 175,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      shrinkWrap: true,
                      itemCount: message.matchedRecipes.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, i) {
                        return _buildChatRecipeCard(message.matchedRecipes[i]);
                      },
                    ),
                  ),
                ],

                // زر الإجراء السريع إن وجد
                if (message.actionType != AIActionType.none &&
                    message.actionLabel != null) ...[
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => _handleAIAction(message.actionType),
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: Text(
                      message.actionLabel!,
                      style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryOrange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                  ),
                ],

                // اقتراحات المتابعة السريعة الخاصة بالرد
                if (message.quickPrompts.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: message.quickPrompts.map((p) {
                      return ActionChip(
                        label: Text(
                          p,
                          style: AppTheme.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryOrange,
                          ),
                        ),
                        backgroundColor: AppTheme.primaryOrange.withValues(alpha: 0.08),
                        side: BorderSide(
                          color: AppTheme.primaryOrange.withValues(alpha: 0.3),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        onPressed: () => _handleUserSendMessage(p),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          if (!isAI) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person, color: Colors.black54, size: 16),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChatRecipeCard(RecipeModel recipe) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.recipeDetail,
          arguments: recipe.id,
        );
      },
      child: Container(
        width: 155,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEAEAEA)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              child: SizedBox(
                height: 85,
                width: double.infinity,
                child: AppImage(
                  imagePath: recipe.image,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 12, color: Colors.grey),
                      const SizedBox(width: 3),
                      Text(
                        '${recipe.cookingTime} دقيقة',
                        style: AppTheme.cairo(fontSize: 10.5, color: Colors.grey),
                      ),
                      const Spacer(),
                      const Icon(Icons.star_rounded, size: 13, color: Color(0xFFF59E0B)),
                      Text(
                        recipe.averageRating.toStringAsFixed(1),
                        style: AppTheme.cairo(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicatorBubble() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: AppTheme.orangeGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 15),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.isDark(context) ? const Color(0xFF222228) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderColor(context)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.primaryOrange,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'الذكاء الاصطناعي يبحث ويحلل الوصفات...',
                  style: AppTheme.cairo(
                    fontSize: 12,
                    color: AppTheme.textSecondary(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickPromptsBar() {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      color: AppTheme.cardColor(context),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _quickPrompts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final prompt = _quickPrompts[index];
          return ActionChip(
            label: Text(
              prompt,
              style: AppTheme.cairo(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary(context),
              ),
            ),
            backgroundColor: AppTheme.inputFill(context),
            side: BorderSide(color: AppTheme.borderColor(context)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            onPressed: () => _handleUserSendMessage(prompt),
          );
        },
      ),
    );
  }

  Widget _buildChatInputField() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        8,
        12,
        MediaQuery.of(context).padding.bottom + 8,
      ),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        border: Border(
          top: BorderSide(color: AppTheme.borderColor(context)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.inputFill(context),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.borderColor(context)),
              ),
              child: TextField(
                controller: _chatController,
                textInputAction: TextInputAction.send,
                onSubmitted: (v) => _handleUserSendMessage(),
                style: AppTheme.cairo(fontSize: 13.5, color: AppTheme.textPrimary(context)),
                decoration: InputDecoration(
                  hintText: 'اسأل عن أي وصفة، مكون، أو ميزة بالمنصة...',
                  hintStyle: AppTheme.cairo(
                    fontSize: 12.5,
                    color: Colors.grey.shade500,
                  ),
                  prefixIcon: const Icon(Icons.auto_awesome, color: AppTheme.primaryOrange, size: 20),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _handleUserSendMessage(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: AppTheme.orangeGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryOrange.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.send_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 2. دليل المنصة والأسئلة الشائعة
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildFAQAndGuidesView() {
    return Responsive.constrainWidth(
      context,
      child: ListView(
        padding: EdgeInsets.all(Responsive.padding(context)),
        children: [
          _buildAIIntroductionBanner(),
          const SizedBox(height: 18),
          _buildQuickActionCards(),
          const SizedBox(height: 20),
          _buildFAQSection(),
          const SizedBox(height: 20),
          _buildContactSection(),
          const SizedBox(height: 20),
          const AppFooter(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildAIIntroductionBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.orangeGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.greenButtonShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.psychology_rounded, size: 28, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'المساعد الذكي حاضر لخدمتك دائماً',
                      style: AppTheme.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'خوارزميات تنبؤية للوصفات، بدائل المكونات، والدعم الفوري',
                      style: AppTheme.cairo(
                        fontSize: 11.5,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'هل تبحث عن إجابة سريعة أو ترغب في اقتراح طبق عشاء حسب المكونات المتوفرة لديك؟ تحدث مع الشيف الذكي بضغطة زر واحدة!',
            style: AppTheme.cairo(
              fontSize: 12.5,
              color: Colors.white,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () => _tabController.animateTo(0),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
            label: Text(
              'بدء المحادثة مع المساعد الذكي الآن',
              style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppTheme.primaryOrange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'إجراءات سريعة ودعم مباشر',
          style: AppTheme.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionTile(
                icon: Icons.bug_report_outlined,
                title: 'الإبلاغ عن مشكلة',
                subtitle: 'فريق الدعم الفني',
                color: AppTheme.error,
                onTap: _showReportDialog,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionTile(
                icon: Icons.support_agent_rounded,
                title: 'تواصل مع الإدارة',
                subtitle: 'خدمة العملاء',
                color: AppTheme.primaryOrange,
                onTap: _showContactDialog,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderColor(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.cairo(fontSize: 11, color: AppTheme.textSecondary(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFAQSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'الأسئلة الأكثر شيوعاً',
              style: AppTheme.cairo(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            Text(
              '${_faqItems.length} إجابة معتمدة',
              style: AppTheme.cairo(fontSize: 11.5, color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._faqItems.map((item) => _buildFAQCard(item)),
      ],
    );
  }

  Widget _buildFAQCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primaryOrange.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(item['icon'] as IconData, color: AppTheme.primaryOrange, size: 20),
        ),
        title: Text(
          item['question'] as String,
          style: AppTheme.cairo(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            item['answer'] as String,
            style: AppTheme.cairo(
              fontSize: 12.5,
              color: AppTheme.textSecondary(context),
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'قنوات الدعم والتواصل المباشر',
          style: AppTheme.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
        ),
        const SizedBox(height: 12),
        _buildContactTile(
          icon: Icons.mail_outline_rounded,
          title: 'البريد الإلكتروني المعتمد',
          subtitle: 'support@daralmakulat.com',
        ),
        const SizedBox(height: 8),
        _buildContactTile(
          icon: Icons.phone_in_talk_rounded,
          title: 'هاتف الدعم والاستفسارات',
          subtitle: '+966 50 123 4567',
        ),
      ],
    );
  }

  Widget _buildContactTile({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppTheme.primaryOrange.withValues(alpha: 0.1),
            child: Icon(icon, color: AppTheme.primaryOrange, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                ),
                Text(
                  subtitle,
                  style: AppTheme.cairo(fontSize: 11.5, color: AppTheme.textSecondary(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showReportDialog() {
    _reportController.clear();
    _selectedIssue = '';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'الإبلاغ عن مشكلة فنية',
          style: AppTheme.cairo(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              hint: Text('نوع المشكلة', style: AppTheme.cairo(fontSize: 13)),
              items: _issueTypes.map((t) {
                return DropdownMenuItem(value: t, child: Text(t, style: AppTheme.cairo(fontSize: 13)));
              }).toList(),
              onChanged: (v) => _selectedIssue = v ?? '',
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reportController,
              maxLines: 4,
              style: AppTheme.cairo(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'اشرح تفاصيل المشكلة أو المقترح...',
                hintStyle: AppTheme.cairo(fontSize: 12, color: Colors.grey),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: AppTheme.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (_reportController.text.trim().isNotEmpty) {
                final issue = _selectedIssue.isNotEmpty ? _selectedIssue : 'عام';
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('تم استلام بلاغك ($issue) وسيقوم فريق الدعم بمتابعته. شكراً لمساهمتك!', style: AppTheme.cairo()),
                    backgroundColor: AppTheme.freshGreen,
                  ),
                );
              }
            },
            child: Text('إرسال البلاغ', style: AppTheme.cairo(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showContactDialog() {
    _emailController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('تواصل مع فريق المنصة', style: AppTheme.cairo(fontWeight: FontWeight.w800, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _emailController,
              style: AppTheme.cairo(fontSize: 13),
              decoration: InputDecoration(
                labelText: 'بريدك الإلكتروني للتواصل',
                labelStyle: AppTheme.cairo(fontSize: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: AppTheme.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('تم إرسال رسالتك وسنرد عليك عبر البريد قريباً!', style: AppTheme.cairo()),
                  backgroundColor: AppTheme.freshGreen,
                ),
              );
            },
            child: Text('إرسال', style: AppTheme.cairo(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

// ─── نموذج رسالة الشات ───
class _ChatMessage {
  final String text;
  final bool isAI;
  final DateTime timestamp;
  final List<RecipeModel> matchedRecipes;
  final AIActionType actionType;
  final String? actionLabel;
  final List<String> quickPrompts;

  _ChatMessage({
    required this.text,
    required this.isAI,
    required this.timestamp,
    this.matchedRecipes = const [],
    this.actionType = AIActionType.none,
    this.actionLabel,
    this.quickPrompts = const [],
  });
}
