import 'package:flutter/material.dart';

/// ════════════════════════════════════════════════════════════════════════════
/// التعريف المركزي لأقسام مركز العمليات الأمنية (15 واجهة)
/// تُستخدم هذه القائمة في الشريط الجانبي، الدرج، والشرائط السريعة،
/// لضمان بقاء التنقل متطابقاً في كل أحجام الشاشات.
/// ════════════════════════════════════════════════════════════════════════════
class SocSection {
  final String title;
  final String subtitle;
  final IconData icon;
  final String category;

  const SocSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.category,
  });
}

class SocNavigation {
  SocNavigation._();

  static const overview = 0;
  static const events = 1;
  static const eventDetails = 2;
  static const sessions = 3;
  static const suspiciousAccounts = 4;
  static const ipIntel = 5;
  static const alerts = 6;
  static const incidents = 7;
  static const cases = 8;
  static const evidence = 9;
  static const reports = 10;
  static const rules = 11;
  static const response = 12;
  static const audit = 13;
  static const settings = 14;

  static const List<SocSection> sections = [
    SocSection(
      title: 'لوحة الإحصائيات ومؤشرات التهديد',
      subtitle: 'Overview & Stats',
      icon: Icons.dashboard_rounded,
      category: 'المراقبة',
    ),
    SocSection(
      title: 'السجل الزمني للأحداث الأمنية',
      subtitle: 'Security Events Timeline',
      icon: Icons.timeline_rounded,
      category: 'المراقبة',
    ),
    SocSection(
      title: 'تفاصيل وتحليل الحدث الأمني',
      subtitle: 'Event Deep Inspection',
      icon: Icons.pageview_rounded,
      category: 'المراقبة',
    ),
    SocSection(
      title: 'جلسات المستخدمين النشطة',
      subtitle: 'User Sessions Monitor',
      icon: Icons.devices_rounded,
      category: 'المراقبة',
    ),
    SocSection(
      title: 'الحسابات والأنشطة المشبوهة',
      subtitle: 'Suspicious Accounts',
      icon: Icons.person_search_rounded,
      category: 'المراقبة',
    ),
    SocSection(
      title: 'استخبارات عناوين IP المرتبطة بالحوادث',
      subtitle: 'Incident IP Threat Intel',
      icon: Icons.language_rounded,
      category: 'المراقبة',
    ),
    SocSection(
      title: 'التنبيهات الفورية والمعالجة',
      subtitle: 'Real-time Alerts',
      icon: Icons.notifications_active_rounded,
      category: 'المراقبة',
    ),
    SocSection(
      title: 'إدارة الحوادث الأمنية',
      subtitle: 'Incident Management',
      icon: Icons.crisis_alert_rounded,
      category: 'التحقيق',
    ),
    SocSection(
      title: 'ملفات وقضايا التحقيق الجنائي',
      subtitle: 'Investigation Cases',
      icon: Icons.folder_special_rounded,
      category: 'التحقيق',
    ),
    SocSection(
      title: 'الأدلة الرقمية وسلسلة الحيازة',
      subtitle: 'Digital Evidence & Chain of Custody',
      icon: Icons.fingerprint_rounded,
      category: 'التحقيق',
    ),
    SocSection(
      title: 'التقارير الجنائية والتصدير',
      subtitle: 'Forensic Reports & Export',
      icon: Icons.picture_as_pdf_rounded,
      category: 'التحقيق',
    ),
    SocSection(
      title: 'قواعد الكشف والحماية (WAF)',
      subtitle: 'Detection & Protection Rules',
      icon: Icons.rule_rounded,
      category: 'الحماية',
    ),
    SocSection(
      title: 'إجراءات الاستجابة والعزل',
      subtitle: 'Response Actions & Containment',
      icon: Icons.security_rounded,
      category: 'الحماية',
    ),
    SocSection(
      title: 'تدقيق نشاط المحققين والمسؤولين',
      subtitle: 'Investigator Audit Logs',
      icon: Icons.history_edu_rounded,
      category: 'الحماية',
    ),
    SocSection(
      title: 'إعدادات الأمان وسياسات التصليد',
      subtitle: 'Security Hardening Settings',
      icon: Icons.tune_rounded,
      category: 'الحماية',
    ),
  ];

  static const List<String> categories = ['المراقبة', 'التحقيق', 'الحماية'];

  static List<SocSection> inCategory(String category) =>
      sections.where((section) => section.category == category).toList();
}
