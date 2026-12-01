import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../widgets/app_footer.dart';
import '../../utils/responsive.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'سياسة الخصوصية والشروط',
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
        body: RefreshIndicator(
          color: AppTheme.primaryOrange,
          onRefresh: () async {
            await Future<void>.delayed(const Duration(milliseconds: 300));
          },
          child: Responsive.constrainWidth(
            context,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(Responsive.padding(context)),
              children: [
              _buildHeader(),
              const SizedBox(height: 20),
            _buildSection(
              title: 'مقدمة',
              content: 'مرحباً بك في تطبيق "دار المأكولات". نحن نلتزم بحماية خصوصيتك وبياناتك الشخصية. تصف سياسة الخصوصية هذه كيفية جمع واستخدام وحماية معلوماتك.',
            ),
            _buildSection(
              title: 'جمع المعلومات',
              content: 'نقوم بجمع المعلومات التالية عند التسجيل:\n\n• الاسم الكامل\n• البريد الإلكتروني\n• كلمة المرور (مشفرة)\n• صورة الملف الشخصي (اختياري)\n\nكما نقوم بجمع معلومات الاستخدام مثل:\n• الوصفات التي تقوم بإنشائها\n• التعليقات والإعجابات\n• سجل الزيارات\n• معلومات الجهاز والنظام',
            ),
            _buildSection(
              title: 'استخدام المعلومات',
              content: 'نستخدم معلوماتك للأغراض التالية:\n\n• تشغيل وتحسين التطبيق\n• عرض الوصفات والمحتوى المناسب\n• التواصل معك حول تحديثات التطبيق\n• معالجة طلبات الدعم الفني\n• منع الاحتيال وإساءة الاستخدام\n• تحليل استخدام التطبيق لتحسين الخدمات',
            ),
            _buildSection(
              title: 'مشاركة المعلومات',
              content: 'لا نقوم ببيع معلوماتك الشخصية لأطراف ثالثة. قد نشارك معلوماتك في الحالات التالية:\n\n• عند موافقتك الصريحة\n• للامتثال للقانون أو الأوامر القضائية\n• لحماية حقوقنا أو سلامة المستخدمين\n• مع مزودي الخدمات الذين يساعدون في تشغيل التطبيق (مثل Firebase)',
            ),
            _buildSection(
              title: 'حماية البيانات',
              content: 'نتخذ إجراءات أمنية صارمة لحماية بياناتك:\n\n• تشفير كلمة المرور\n• استخدام اتصالات آمنة (HTTPS)\n• التحديث الدوري للأنظمة الأمنية\n• مراقبة الوصول غير المصرح به\n• النسخ الاحتياطي المنتظم للبيانات',
            ),
            _buildSection(
              title: 'حقوقك',
              content: 'لك الحق في:\n\n• الوصول إلى بياناتك الشخصية\n• تعديل بياناتك\n• حذف حسابك وبياناتك\n• تصدير بياناتك\n• الاعتراض على معالجة بياناتك\n• سحب موافقتك في أي وقت\n\nلممارسة هذه الحقوق، يرجى التواصل معنا عبر مركز المساعدة.',
            ),
            _buildSection(
              title: 'ملفات تعريف الارتباط',
              content: 'نستخدم ملفات تعريف الارتباط (Cookies) لـ:\n\n• تذكر تفضيلاتك\n• تحليل حركة المرور\n• تحسين تجربة المستخدم\n\nيمكنك التحكم في ملفات تعريف الارتباط من إعدادات جهازك.',
            ),
            _buildSection(
              title: 'الأطفال',
              content: 'التطبيق مخصص للمستخدمين الذين تبلغ أعمارهم 13 سنة فأكثر. لا نقوم بجمع معلومات من الأطفال دون سن 13. إذا علمنا أنه تم جمع معلومات من طفل، سنقوم بحذفها فوراً.',
            ),
            _buildSection(
              title: 'التعديلات على السياسة',
              content: 'قد نقوم بتحديث سياسة الخصوصية من وقت لآخر. سنقوم بإشعارك بأي تغييرات جوهرية عبر:\n\n• إشعار داخل التطبيق\n• رسالة بريد إلكتروني\n• تحديث تاريخ "آخر تحديث" أدناه',
            ),
            _buildSection(
              title: 'الشروط والأحكام',
              content: 'باستخدام التطبيق، أنت توافق على:\n\n• عدم نشر محتوى مخالف أو ضار\n• احترام المستخدمين الآخرين\n• عدم استخدام التطبيق لأغراض غير قانونية\n• عدم محاولة اختراق أمن التطبيق\n• عدم نسخ أو توزيع المحتوى بدون إذن\n• إبلاغ الإدارة عن أي إساءة',
            ),
            _buildSection(
              title: 'إنهاء الحساب',
              content: 'يحق لنا إنهاء حسابك في الحالات التالية:\n\n• انتهاك الشروط والأحكام\n• إساءة استخدام التطبيق\n• نشر محتوى مخالف\n• نشاط مشبوه أو احتيالي\n\nيمكنك إنهاء حسابك في أي من خلال الإعدادات.',
            ),
            _buildSection(
              title: 'اتصل بنا',
              content: 'إذا كانت لديك أي أسئلة حول سياسة الخصوصية هذه، يرجى التواصل معنا:\n\nالبريد الإلكتروني: privacy@daralmakulat.com\nالهاتف: +966 50 123 4567\nالعنوان: الرياض، المملكة العربية السعودية',
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.oliveGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'آخر تحديث: أكتوبر 2026',
                style: AppTheme.cairo(
                  fontSize: 12,
                  color: AppTheme.primaryOrange,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            const AppFooter(),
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
        gradient: AppTheme.oliveGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.greenButtonShadow,
      ),
      child: Column(
        children: [
          const Icon(
            Icons.security,
            size: 48,
            color: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            'خصوصيتك مهمة لنا',
            style: AppTheme.cairo(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'نلتزم بحماية بياناتك وخصوصيتك',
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

  Widget _buildSection({
    required String title,
    required String content,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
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
          const SizedBox(height: 12),
          Text(
            content,
            style: AppTheme.cairo(
              fontSize: 13,
              color: AppTheme.textPrimaryLight,
              height: 1.8,
            ),
          ),
        ],
      ),
    );
  }
}
