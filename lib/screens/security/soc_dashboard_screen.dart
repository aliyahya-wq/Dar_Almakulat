import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/soc_navigation.dart';
import '../../config/theme.dart';
import '../../models/security_models.dart';
import '../../providers/security_provider.dart';
import '../../services/security_monitoring_service.dart';
import '../../widgets/soc/soc_shell.dart';
import '../../widgets/soc/soc_widgets.dart';

/// مركز عمليات الأمن والتحقيق الجنائي الرقمي (SOC & DFIR Center)
/// واجهة احترافية متكاملة بـ 15 قسماً وظيفياً متخصصاً
class SocDashboardScreen extends StatefulWidget {
  const SocDashboardScreen({super.key});

  @override
  State<SocDashboardScreen> createState() => _SocDashboardScreenState();
}

class _SocDashboardScreenState extends State<SocDashboardScreen> {
  // الفهرس النشط من الـ 15 واجهة وظيفية (0 إلى 14)
  int _currentSection = 0;

  // العنصر المحدد حالياً للمعاينة العميقة
  SecurityEventModel? _inspectedEvent;

  // فلاتر البحث
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedSeverityFilter = 'الكل';

  // ═══ الألوان المتكيفة مع الأوضاع الثلاثة عبر AppTheme / SocColors ═══
  bool get _isDark => AppTheme.isDark(context);

  Color get _bg => AppTheme.scaffoldBackground(context);
  Color get _surface => AppTheme.cardColor(context);
  Color get _surfaceRaised => AppTheme.surfaceRaised(context);
  Color get _border => AppTheme.borderColor(context);

  Color get _textPrimary => AppTheme.textPrimary(context);
  Color get _textSecondary => AppTheme.textSecondary(context);
  Color get _textMuted => SocColors.muted(context);
  Color get _textFaint => SocColors.faint(context);

  Color get _neonCyan => SocColors.accent(context);
  Color get _emerald => SocColors.success(context);
  Color get _criticalRed => SocColors.critical(context);
  Color get _highOrange => SocColors.high(context);
  Color get _mediumAmber => SocColors.medium(context);
  Color get _lowGreen => SocColors.low(context);
  Color get _purpleAccent => SocColors.purple(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SecurityProvider>().init();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: color.withValues(alpha: 0.95),
        content: Text(
          msg,
          style: AppTheme.cairo(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          textDirection: TextDirection.rtl,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  /// لا تُعرض رسالة نجاح إلا بعد تأكيد الخادم للعملية.
  Future<bool> _runAction<T>(
    String successMessage,
    Future<T> Function() operation,
  ) async {
    try {
      await operation();
      _showSnack(successMessage, _emerald);
      return true;
    } on SecurityOperationException catch (e) {
      _showSnack(e.message, _criticalRed);
      return false;
    } catch (e) {
      _showSnack(
        'تعذر إكمال العملية: ${e.toString().replaceAll('Exception: ', '')}',
        _criticalRed,
      );
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // بناء الهيكل العام الرئيسي (Build Method)
  // ═══════════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final sec = context.watch<SecurityProvider>();

    return SocShell(
      currentIndex: _currentSection,
      onNavigate: (index) => setState(() => _currentSection = index),
      threatLevel: sec.overallThreatLevel,
      threatColor: sec.threatLevelColor,
      badges: {
        SocNavigation.alerts: sec.openAlertsCount,
        SocNavigation.incidents: sec.activeIncidentsCount,
      },
      onRefresh: () => sec.loadAllData(),
      onBlockIp: () => _showBlockIpDialog(),
      onDrill: _showDrillSimulationDialog,
      breadcrumb: SocNavigation.sections[_currentSection].title,
      showFloatingRefresh: true,
      child: sec.isLoading && sec.totalEvents == 0
          ? _buildLoadingState()
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _buildCurrentSectionView(sec),
            ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // موجه الواجهات الـ 15 (Section Router)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildCurrentSectionView(SecurityProvider sec) {
    switch (_currentSection) {
      case 0:
        return _buildOverviewView(sec);
      case 1:
        return _buildEventsTimelineView(sec);
      case 2:
        return _buildEventDetailsView(sec);
      case 3:
        return _buildUserSessionsView(sec);
      case 4:
        return _buildSuspiciousAccountsView(sec);
      case 5:
        return _buildIncidentIpsView(sec);
      case 6:
        return _buildRealtimeAlertsView(sec);
      case 7:
        return _buildIncidentManagementView(sec);
      case 8:
        return _buildInvestigationCasesView(sec);
      case 9:
        return _buildDigitalEvidenceView(sec);
      case 10:
        return _buildReportsExportView(sec);
      case 11:
        return _buildDetectionRulesView(sec);
      case 12:
        return _buildResponseActionsView(sec);
      case 13:
        return _buildInvestigatorAuditView(sec);
      case 14:
        return _buildSecuritySettingsView(sec);
      default:
        return _buildOverviewView(sec);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 1. الواجهة الأولى: لوحة الإحصائيات ومؤشرات التهديد (Overview & KPIs)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildOverviewView(SecurityProvider sec) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildSectionHeader(
          title: 'اللوحة الرئيسية لمركز العمليات (SOC Overview)',
          subtitle:
              'مؤشرات التهديدات اللحظية، سلامة المنظومة، ومعدل الهجمات المعترضة',
          icon: Icons.dashboard_rounded,
        ),
        const SizedBox(height: 18),

        // بطاقات المقاييس الحيوية الست
        LayoutBuilder(
          builder: (ctx, constraints) {
            final isWide = constraints.maxWidth > 800;
            return GridView.count(
              crossAxisCount: isWide ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: isWide ? 1.6 : 1.3,
              children: [
                _buildMetricCard(
                  'إجمالي الأحداث المرصودة',
                  '${sec.totalEvents}',
                  Icons.radar_rounded,
                  _neonCyan,
                ),
                _buildMetricCard(
                  'التهديدات الحرجة',
                  '${sec.criticalEventsCount}',
                  Icons.warning_rounded,
                  _criticalRed,
                ),
                _buildMetricCard(
                  'التنبيهات المفتوحة',
                  '${sec.openAlertsCount}',
                  Icons.notifications_active_rounded,
                  _highOrange,
                ),
                _buildMetricCard(
                  'الحوادث النشطة',
                  '${sec.activeIncidentsCount}',
                  Icons.crisis_alert_rounded,
                  _mediumAmber,
                ),
                _buildMetricCard(
                  'قضايا التحقيق',
                  '${sec.activeCasesCount}',
                  Icons.folder_special_rounded,
                  _purpleAccent,
                ),
                _buildMetricCard(
                  'العناوين المحظورة',
                  '${sec.activeBlockedIpsCount}',
                  Icons.block_rounded,
                  _criticalRed,
                ),
                _buildMetricCard(
                  'الأدلة الرقمية المحرزة',
                  '${sec.evidenceList.length}',
                  Icons.fingerprint_rounded,
                  _emerald,
                ),
                _buildMetricCard(
                  'قواعد الكشف المفعّلة',
                  '${sec.rules.where((r) => r.isEnabled).length}',
                  Icons.shield_rounded,
                  _neonCyan,
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 24),

        // لوحة التحذير السريع والرادار
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.flash_on_rounded,
                        color: _mediumAmber,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'إجراءات الاستجابة السريعة (Quick Incident Mitigation)',
                        style: AppTheme.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _textPrimary,
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _currentSection = 12),
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      size: 16,
                      color: _neonCyan,
                    ),
                    label: Text(
                      'إدارة العزل الكامل',
                      style: AppTheme.cairo(fontSize: 12, color: _neonCyan),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: _showBlockIpDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _criticalRed.withValues(alpha: 0.15),
                      foregroundColor: _criticalRed,
                    ),
                    icon: const Icon(Icons.block_rounded, size: 16),
                    label: const Text('حظر عنوان IP مشبوه'),
                  ),
                  ElevatedButton.icon(
                    onPressed: _showAddIncidentDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _highOrange.withValues(alpha: 0.15),
                      foregroundColor: _highOrange,
                    ),
                    icon: const Icon(Icons.crisis_alert_rounded, size: 16),
                    label: const Text('فتح حادث أمني جديد'),
                  ),
                  ElevatedButton.icon(
                    onPressed: _showAddCaseDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _purpleAccent.withValues(alpha: 0.15),
                      foregroundColor: _purpleAccent,
                    ),
                    icon: const Icon(Icons.create_new_folder_rounded, size: 16),
                    label: const Text('إنشاء قضية تحقيق جنائي'),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),
        // أحدث التنبيهات المباشرة
        Text(
          'أحدث التنبيهات المستلمة',
          style: AppTheme.cairo(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: _textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        if (sec.alerts.isEmpty)
          _buildEmptyCard('لا توجد تنبيهات أمنية مسجلة حتى الآن')
        else
          ...sec.alerts.take(4).map((a) => _buildAlertCardItem(a, sec)),
      ],
    );
  }

  Widget _buildMetricCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return SocMetricCard(label: label, value: value, icon: icon, color: color);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 2. الواجهة الثانية: السجل الزمني للأحداث (Security Events Timeline)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildEventsTimelineView(SecurityProvider sec) {
    final events = sec.events;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildSectionHeader(
          title: 'السجل الزمني للأحداث الأمنية (Security Events Timeline)',
          subtitle:
              'مراقبة كافة استدعاءات API، محاولات التسلل، وعمليات المصادقة',
          icon: Icons.timeline_rounded,
        ),
        const SizedBox(height: 16),

        // شريط البحث والتصفية
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onChanged: sec.setSearchQuery,
                style: AppTheme.cairo(color: _textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  hintText:
                      'بحث بعنوان IP، نوع الهجوم، مسار الطلب، أو القاعدة...',
                  hintStyle: AppTheme.cairo(color: _textFaint, fontSize: 12),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: _neonCyan,
                    size: 20,
                  ),
                  filled: true,
                  fillColor: _surfaceRaised,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _border),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            DropdownButton<String>(
              value: _selectedSeverityFilter,
              dropdownColor: _surface,
              style: AppTheme.cairo(color: _textPrimary, fontSize: 12.5),
              underline: const SizedBox(),
              items: ['الكل', 'critical', 'high', 'medium', 'low']
                  .map(
                    (s) => DropdownMenuItem(
                      value: s,
                      child: Text(
                        s == 'الكل' ? 'كل المستويات' : s.toUpperCase(),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() => _selectedSeverityFilter = val ?? 'الكل');
                sec.setSeverityFilter(val == 'الكل' ? null : val);
              },
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (events.isEmpty)
          _buildEmptyCard('لا توجد أحداث مطابقة لفلاتر البحث الحالية')
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: events.length,
            itemBuilder: (ctx, idx) => _buildEventTimelineCard(events[idx]),
          ),
      ],
    );
  }

  Widget _buildEventTimelineCard(SecurityEventModel event) {
    Color col;
    switch (event.severity.toLowerCase()) {
      case 'critical':
        col = _criticalRed;
        break;
      case 'high':
        col = _highOrange;
        break;
      case 'medium':
        col = _mediumAmber;
        break;
      default:
        col = _lowGreen;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: col.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: col.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  event.severityArabic,
                  style: AppTheme.cairo(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: col,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  event.eventTypeArabic,
                  style: AppTheme.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _textPrimary,
                  ),
                ),
              ),
              Text(
                '${event.occurredAt.hour.toString().padLeft(2, '0')}:${event.occurredAt.minute.toString().padLeft(2, '0')}:${event.occurredAt.second.toString().padLeft(2, '0')}',
                style: TextStyle(
                  fontSize: 11,
                  color: _textFaint,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.language_rounded, size: 14, color: _neonCyan),
              const SizedBox(width: 4),
              Text(
                event.sourceIp,
                style: TextStyle(
                  fontSize: 12,
                  color: _textSecondary,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(width: 14),
              Icon(Icons.link_rounded, size: 14, color: _textFaint),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${event.requestMethod} ${event.requestPath ?? '/'}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: _textMuted,
                    fontFamily: 'monospace',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _inspectedEvent = event;
                    _currentSection = 2; // الانتقال لصفحة تفاصيل الحدث
                  });
                },
                child: Text(
                  'معاينة وتحليل',
                  style: AppTheme.cairo(fontSize: 11.5, color: _neonCyan),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 3. الواجهة الثالثة: تفاصيل وتحليل الحدث الأمني (Event Deep Inspection)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildEventDetailsView(SecurityProvider sec) {
    final event =
        _inspectedEvent ?? (sec.events.isNotEmpty ? sec.events.first : null);

    if (event == null) {
      return Center(
        child: Text(
          'لم يتم اختيار أي حدث لمعاينته بعد',
          style: AppTheme.cairo(color: _textMuted),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            IconButton(
              icon: Icon(
                Icons.arrow_forward_ios_rounded,
                color: _neonCyan,
                size: 18,
              ),
              onPressed: () => setState(() => _currentSection = 1),
            ),
            const SizedBox(width: 6),
            _buildSectionHeader(
              title:
                  'التحليل الجنائي للحدث الأمني (Deep Packet & Event Inspector)',
              subtitle: 'معرف الحدث: ${event.id}',
              icon: Icons.pageview_rounded,
            ),
          ],
        ),
        const SizedBox(height: 18),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('نوع التهديد', event.eventTypeArabic),
              _buildDetailRow('الخطورة', event.severityArabic),
              _buildDetailRow('عنوان IP المصدر', event.sourceIp),
              _buildDetailRow(
                'معرف الجلسة (Session ID)',
                event.sessionId ?? 'غير محدد',
              ),
              _buildDetailRow(
                'المسار والبروتوكول',
                '${event.requestMethod} ${event.requestPath ?? "/"}',
              ),
              _buildDetailRow(
                'رمز الاستجابة (Status Code)',
                '${event.statusCode}',
              ),
              _buildDetailRow(
                'قاعدة الكشف المطابقة',
                event.detectionRule ?? 'عام',
              ),
              _buildDetailRow('الإجراء المتخذ آلياً', event.actionTaken),
              _buildDetailRow(
                'نوع الجهاز / العميل',
                event.deviceType ?? 'غير معروف',
              ),
              _buildDetailRow(
                'معلومات المتصفح (User Agent)',
                event.userAgent ?? 'غير متوفر',
              ),
              _buildDetailRow(
                'توقيت الرصد بدقة',
                event.occurredAt.toIso8601String(),
              ),
              Divider(color: _border, height: 26),

              Text(
                'البيانات الوصفية للحدث (Telemetry Metadata)',
                style: AppTheme.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _neonCyan,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  const JsonEncoder.withIndent('  ').convert(event.metadata),
                  style: TextStyle(
                    fontSize: 12,
                    color: _emerald,
                    fontFamily: 'monospace',
                  ),
                ),
              ),

              const SizedBox(height: 20),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      _showBlockIpDialog(
                        prefillIp: event.sourceIp,
                        reason: event.eventTypeArabic,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _criticalRed,
                    ),
                    icon: const Icon(Icons.block_rounded, size: 16),
                    label: const Text('حظر هذا العنوان فوراً'),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await _runAction(
                        'تم تحريز الحدث كدليل رقمي وحساب بصمة SHA-256',
                        () => sec.addDigitalEvidence(
                          evidenceType: 'log_snippet',
                          source: 'Event Ingestion Pipeline (${event.sourceIp})',
                          description:
                              'دليل رقمي مستخرج من الحدث: ${event.eventTypeArabic}',
                          rawEvidenceContent: jsonEncode(event.toMap()),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _neonCyan,
                      side: BorderSide(color: _neonCyan),
                    ),
                    icon: const Icon(Icons.fingerprint_rounded, size: 16),
                    label: const Text('تحريز كدليل جنائي رقمي'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(
              label,
              style: AppTheme.cairo(fontSize: 12, color: _textMuted),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: AppTheme.cairo(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: _textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 4. الواجهة الرابعة: جلسات المستخدمين (User Sessions)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildUserSessionsView(SecurityProvider sec) {
    // تجميع الجلسات الفريدة من الأحداث المسجلة
    final sessions = <String, SecurityEventModel>{};
    for (final e in sec.events) {
      if (e.sessionId != null && !sessions.containsKey(e.sessionId)) {
        sessions[e.sessionId!] = e;
      }
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildSectionHeader(
          title: 'مراقبة جلسات المستخدمين (Active Sessions & Token Health)',
          subtitle:
              'تتبع المعرفات الجلسية غير الحساسة، التوزيع الجغرافي، وإمكانية الإبطال الفوري',
          icon: Icons.devices_rounded,
        ),
        const SizedBox(height: 18),

        if (sessions.isEmpty)
          _buildEmptyCard('لا توجد جلسات مفهرسة حالياً')
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sessions.length,
            itemBuilder: (ctx, idx) {
              final sessId = sessions.keys.elementAt(idx);
              final ev = sessions[sessId]!;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _neonCyan.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.laptop_chromebook_rounded,
                        color: _neonCyan,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'معرف الجلسة: $sessId',
                            style: TextStyle(
                              color: _textPrimary,
                              fontFamily: 'monospace',
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            'عنوان IP: ${ev.sourceIp} · الجهاز: ${ev.deviceType ?? "غير محدد"} · الدولة: ${ev.countryCode ?? "غير محدد"}',
                            style: AppTheme.cairo(
                              color: _textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () async {
                        await _runAction(
                          'تم تسجيل أمر إبطال الجلسة وتنفيذه',
                          () => sec.executeSecurityAction(
                            actionType: 'session_revoke',
                            targetIdentifier: sessId,
                            reason: 'إبطال احترازي بأمر المحقق الأمني',
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _criticalRed,
                        side: BorderSide(color: _criticalRed),
                      ),
                      child: const Text('إبطال الجلسة'),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 5. الواجهة الخامسة: الحسابات والأنشطة المشبوهة (Suspicious Accounts)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildSuspiciousAccountsView(SecurityProvider sec) {
    // استخراج الحسابات التي ارتبطت بأحداث حرجة أو مرتفعة
    final suspiciousActors = <String, List<SecurityEventModel>>{};
    for (final e in sec.events) {
      if (e.actorUserId != null &&
          (e.severity == 'critical' ||
              e.severity == 'high' ||
              e.eventType == 'idor_attempt')) {
        suspiciousActors.putIfAbsent(e.actorUserId!, () => []).add(e);
      }
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildSectionHeader(
          title:
              'الحسابات والأنشطة المشبوهة (Suspicious Accounts & Anomaly Watch)',
          subtitle:
              'المستخدمون المرتبطون بأنشطة غير اعتيادية أو محاولات تجاوز الصلاحيات IDOR',
          icon: Icons.person_search_rounded,
        ),
        const SizedBox(height: 18),

        if (suspiciousActors.isEmpty)
          _buildEmptyCard('لم يتم رصد حسابات متورطة بأنشطة مشبوهة حرجة حالياً')
        else
          ...suspiciousActors.entries.map((entry) {
            final userId = entry.key;
            final acts = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _highOrange.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.person_off_rounded,
                            color: _highOrange,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'معرف الحساب: $userId',
                            style: TextStyle(
                              color: _textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _highOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${acts.length} أحداث مشبوهة',
                          style: TextStyle(color: _highOrange, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'الأنشطة المسجلة: ${acts.map((a) => a.eventTypeArabic).toSet().join("، ")}',
                    style: AppTheme.cairo(color: _textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: () async {
                          await _runAction(
                            'تم تجميد الحساب وتسجيل الإجراء الأمني',
                            () => sec.executeSecurityAction(
                              actionType: 'account_suspend',
                              targetIdentifier: userId,
                              reason: 'تجميد احترازي بسبب نشاط مشبوه متكرر',
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _criticalRed,
                        ),
                        child: const Text('تجميد الحساب فوراً'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 6. الواجهة السادسة: استخبارات عناوين IP المرتبطة بالحوادث (Incident IPs)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildIncidentIpsView(SecurityProvider sec) {
    // تجميع العناوين ومعدل الهجمات
    final ipStats = <String, int>{};
    for (final e in sec.events) {
      ipStats[e.sourceIp] = (ipStats[e.sourceIp] ?? 0) + 1;
    }

    final blockedIps = sec.actions
        .where(
          (a) =>
              a.actionType == 'ip_block' &&
              a.status == 'active' &&
              !a.isExpired,
        )
        .map((a) => a.targetIdentifier)
        .toSet();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionHeader(
              title: 'استخبارات عناوين IP (Incident IP Threat Intelligence)',
              subtitle:
                  'تحليل مصادر التهديد، درجات الخطورة، وإدارة قائمة الحظر',
              icon: Icons.language_rounded,
            ),
            ElevatedButton.icon(
              onPressed: _showBlockIpDialog,
              style: ElevatedButton.styleFrom(backgroundColor: _criticalRed),
              icon: const Icon(Icons.add_moderator_rounded, size: 16),
              label: const Text('إضافة حظر يدوي'),
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (ipStats.isEmpty)
          _buildEmptyCard('لا توجد عناوين IP مفهرسة في السجلات')
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: ipStats.length,
            itemBuilder: (ctx, idx) {
              final ip = ipStats.keys.elementAt(idx);
              final count = ipStats[ip]!;
              final isBlocked = blockedIps.contains(ip);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isBlocked
                        ? _criticalRed.withValues(alpha: 0.4)
                        : _border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isBlocked ? Icons.block_rounded : Icons.public_rounded,
                      color: isBlocked ? _criticalRed : _neonCyan,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ip,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: _textPrimary,
                              fontFamily: 'monospace',
                            ),
                          ),
                          Text(
                            'عدد الطلبات المرصودة: $count · الحالة: ${isBlocked ? "إجراء حظر نشط" : "لا يوجد إجراء حظر نشط"}',
                            style: AppTheme.cairo(
                              fontSize: 11,
                              color: isBlocked ? _criticalRed : _textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isBlocked)
                      TextButton(
                        onPressed: () async {
                          final activeActions = sec.actions.where(
                            (a) =>
                                a.targetIdentifier == ip &&
                                a.actionType == 'ip_block' &&
                                a.status == 'active',
                          );
                          if (activeActions.isEmpty) {
                            _showSnack('لم يُعثر على إجراء حظر نشط', _highOrange);
                            return;
                          }
                          await _runAction(
                            'تم إلغاء إجراء الحظر وتسجيل التدقيق',
                            () => sec.revokeSecurityAction(activeActions.first.id),
                          );
                        },
                        child: Text(
                          'رفع الحظر',
                          style: AppTheme.cairo(color: _emerald),
                        ),
                      )
                    else
                      OutlinedButton(
                        onPressed: () => _showBlockIpDialog(
                          prefillIp: ip,
                          reason: 'حظر استباقي لكثرة الطلبات المشبوهة',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _criticalRed,
                          side: BorderSide(color: _criticalRed),
                        ),
                        child: const Text('حظر'),
                      ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 7. الواجهة السابعة: التنبيهات الفورية (Real-time Alerts)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildRealtimeAlertsView(SecurityProvider sec) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildSectionHeader(
          title: 'التنبيهات الأمنية الفورية (Real-time Security Alerts)',
          subtitle:
              'تنبيهات استباقية عند تجاوز عتبات التهديد، محاولات التسلل، وعمليات التخمين',
          icon: Icons.notifications_active_rounded,
        ),
        const SizedBox(height: 18),

        if (sec.alerts.isEmpty)
          _buildEmptyCard('لا توجد تنبيهات أمنية حالياً')
        else
          ...sec.alerts.map((alert) => _buildAlertCardItem(alert, sec)),
      ],
    );
  }

  Widget _buildAlertCardItem(SecurityAlertModel alert, SecurityProvider sec) {
    Color col = alert.severity == 'critical'
        ? _criticalRed
        : (alert.severity == 'high' ? _highOrange : _mediumAmber);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: col.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: col, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  alert.title,
                  style: AppTheme.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: col.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  alert.statusArabic,
                  style: TextStyle(
                    color: col,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            alert.description,
            style: AppTheme.cairo(fontSize: 12.5, color: _textSecondary),
          ),
          if (alert.suggestedAction != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    color: _neonCyan,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'الإجراء المقترح: ${alert.suggestedAction}',
                      style: AppTheme.cairo(fontSize: 11.5, color: _neonCyan),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (alert.status != 'resolved') ...[
                TextButton(
                  onPressed: () async {
                    await _runAction(
                      'تم نقل التنبيه إلى قيد التحقيق',
                      () => sec.updateAlertStatus(alert.id, 'investigating'),
                    );
                  },
                  child: Text(
                    'بدء التحقيق',
                    style: AppTheme.cairo(color: _mediumAmber),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    await _runAction(
                      'تم إغلاق التنبيه بعد تأكيد الخادم',
                      () => sec.updateAlertStatus(alert.id, 'resolved'),
                    );
                  },
                  child: Text(
                    'تم الحل',
                    style: AppTheme.cairo(color: _emerald),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 8. الواجهة الثامنة: إدارة الحوادث الأمنية (Incident Management)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildIncidentManagementView(SecurityProvider sec) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionHeader(
              title: 'إدارة الحوادث الأمنية (Security Incident Management)',
              subtitle:
                  'دورة حياة الحادث الأمني (الرصد، الاحتواء، الاستئصال، التعافي)',
              icon: Icons.crisis_alert_rounded,
            ),
            ElevatedButton.icon(
              onPressed: _showAddIncidentDialog,
              style: ElevatedButton.styleFrom(backgroundColor: _highOrange),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('تسجيل حادث جديد'),
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (sec.incidents.isEmpty)
          _buildEmptyCard('لا توجد حوادث أمنية مسجلة')
        else
          ...sec.incidents.map((inc) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${inc.incidentNumber} - ${inc.title}',
                        style: AppTheme.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _neonCyan.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          inc.statusArabic,
                          style: TextStyle(color: _neonCyan, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    inc.summary,
                    style: AppTheme.cairo(
                      fontSize: 12.5,
                      color: _textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'المحقق المسؤول: ${inc.assignedInvestigatorId ?? "فريق التحقيق"} · وقت البدء: ${inc.startedAt.toLocal()}',
                    style: AppTheme.cairo(fontSize: 11, color: _textFaint),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 9. الواجهة التاسعة: ملفات وقضايا التحقيق (Investigation Cases)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildInvestigationCasesView(SecurityProvider sec) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionHeader(
              title:
                  'ملفات وقضايا التحقيق الجنائي الرقمي (Investigation Dossiers)',
              subtitle:
                  'ربط الأدلة الرقمية، عناوين IP، والحسابات المشتبه بها ضمن ملف قضائي موحد',
              icon: Icons.folder_special_rounded,
            ),
            ElevatedButton.icon(
              onPressed: _showAddCaseDialog,
              style: ElevatedButton.styleFrom(backgroundColor: _purpleAccent),
              icon: const Icon(Icons.create_new_folder_rounded, size: 16),
              label: const Text('فتح قضية جنائية'),
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (sec.cases.isEmpty)
          _buildEmptyCard('لا توجد قضايا تحقيق جنائي مفتوحة حالياً')
        else
          ...sec.cases.map((cs) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _purpleAccent.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${cs.caseNumber} - ${cs.title}',
                        style: AppTheme.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _purpleAccent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          cs.statusArabic,
                          style: TextStyle(color: _purpleAccent, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cs.description,
                    style: AppTheme.cairo(
                      fontSize: 12.5,
                      color: _textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'العناوين المستهدفة: ${cs.targetIps.isEmpty ? "لا يوجد" : cs.targetIps.join(", ")}',
                    style: TextStyle(
                      fontSize: 11,
                      color: _neonCyan,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 10. الواجهة العاشرة: الأدلة الرقمية وسلسلة الحيازة (Digital Evidence)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildDigitalEvidenceView(SecurityProvider sec) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionHeader(
              title:
                  'الأدلة الرقمية وسلسلة الحيازة (Digital Evidence & Hash Integrity)',
              subtitle:
                  'تحريز الأدلة، بصمات SHA-256، وسجل الحيازة الموثّق في قاعدة البيانات',
              icon: Icons.fingerprint_rounded,
            ),
            ElevatedButton.icon(
              onPressed: _showAddEvidenceDialog,
              style: ElevatedButton.styleFrom(backgroundColor: _emerald),
              icon: const Icon(Icons.add_photo_alternate_rounded, size: 16),
              label: const Text('تحريز دليل جديد'),
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (sec.evidenceList.isEmpty)
          _buildEmptyCard('لم يتم تحريز أي دليل رقمي بعد')
        else
          ...sec.evidenceList.map((ev) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _emerald.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${ev.evidenceNumber} · ${ev.evidenceTypeArabic}',
                        style: AppTheme.cairo(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: _textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _emerald.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          ev.status,
                          style: TextStyle(color: _emerald, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ev.description,
                    style: AppTheme.cairo(fontSize: 12, color: _textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _bg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lock_clock_rounded,
                          size: 14,
                          color: _emerald,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: SelectableText(
                            'SHA-256: ${ev.sha256Hash}',
                            style: TextStyle(
                              fontSize: 11,
                              color: _isDark ? _emerald : Color(0xFF15803D),
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _showVerifyHashDialog(ev),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _neonCyan,
                          side: BorderSide(color: _neonCyan),
                        ),
                        icon: const Icon(Icons.verified_user_rounded, size: 15),
                        label: const Text('فحص سلامة التجزئة (Hash Audit)'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 11. الواجهة الحادية عشر: التقارير الجنائية والتصدير (Forensic Reports)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildReportsExportView(SecurityProvider sec) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildSectionHeader(
          title: 'التقارير الجنائية والتصدير (Forensic Reporting Engine)',
          subtitle:
              'تُنتج التقارير من بيانات Supabase عبر دوال طرفية تتحقق من الصلاحية وتحسب بصمة SHA-256',
          icon: Icons.picture_as_pdf_rounded,
        ),
        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'خيارات إنشاء التقرير والتصدير',
                style: AppTheme.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () async {
                  await _runAction(
                    'تم إنشاء التقرير من البيانات الحقيقية ونسخه إلى الحافظة',
                    () async {
                      final report = await sec.generateReport();
                      await Clipboard.setData(
                        ClipboardData(
                          text: const JsonEncoder.withIndent('  ')
                              .convert(report),
                        ),
                      );
                    },
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _neonCyan,
                  foregroundColor: _isDark ? Colors.black : Colors.white,
                ),
                icon: const Icon(Icons.file_download_rounded),
                label: const Text('إنشاء تقرير تحقيق من قاعدة البيانات'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  await _runAction(
                    'تم تصدير الأحداث مع بصمة SHA-256 محسوبة خادمياً',
                    () async {
                      final exported = await sec.exportEvents(limit: 100);
                      await Clipboard.setData(
                        ClipboardData(
                          text: const JsonEncoder.withIndent('  ')
                              .convert(exported),
                        ),
                      );
                    },
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: _neonCyan,
                  side: BorderSide(color: _neonCyan),
                ),
                icon: const Icon(Icons.output_rounded),
                label: const Text('تصدير سجل الأحداث (JSON)'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 12. الواجهة الثانية عشر: قواعد الكشف والحماية (Detection Rules)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildDetectionRulesView(SecurityProvider sec) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildSectionHeader(
          title: 'قواعد الكشف والحماية (Detection Rules)',
          subtitle:
              'إدارة عتبات الحظر، نوافذ المراقبة بالثواني، وقواعد فحص المدخلات',
          icon: Icons.rule_rounded,
        ),
        const SizedBox(height: 18),

        ...sec.rules.map((rule) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: rule.isEnabled
                    ? _neonCyan.withValues(alpha: 0.3)
                    : _border,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            rule.ruleName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _textPrimary,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _surfaceRaised,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              rule.category,
                              style: TextStyle(fontSize: 10, color: _neonCyan),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        rule.description,
                        style: AppTheme.cairo(color: _textMuted, fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'العتبة: ${rule.thresholdCount} محاولات خلال ${rule.windowSeconds} ثانية · الإجراء: ${rule.autoAction}',
                        style: AppTheme.cairo(
                          color: _isDark ? _emerald : Color(0xFF15803D),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: rule.isEnabled,
                  activeThumbColor: _neonCyan,
                  onChanged: (val) async {
                    await _runAction(
                      'تم تحديث حالة القاعدة ${rule.ruleName}',
                      () => sec.toggleRule(rule.id, val),
                    );
                  },
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 13. الواجهة الثالثة عشر: إجراءات الاستجابة والعزل (Response Actions)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildResponseActionsView(SecurityProvider sec) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionHeader(
              title: 'إجراءات الاستجابة والعزل الأمني (Containment Actions)',
              subtitle:
                  'سجل تدابير الحظر الفعلي والمحاكاة، إبطال الجلسات، وعزل المصادر',
              icon: Icons.security_rounded,
            ),
            ElevatedButton.icon(
              onPressed: _showBlockIpDialog,
              style: ElevatedButton.styleFrom(backgroundColor: _criticalRed),
              icon: const Icon(Icons.shield_outlined, size: 16),
              label: const Text('تنفيذ إجراء جديد'),
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (sec.actions.isEmpty)
          _buildEmptyCard('لا توجد إجراءات استجابة نشطة حالياً')
        else
          ...sec.actions.map((act) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: act.isSimulation
                      ? _mediumAmber.withValues(alpha: 0.3)
                      : _border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    act.isSimulation
                        ? Icons.science_outlined
                        : Icons.gavel_rounded,
                    color: act.isSimulation ? _mediumAmber : _criticalRed,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${act.actionTypeArabic}: ${act.targetIdentifier}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _textPrimary,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'السبب: ${act.reason} · المدة: ${act.durationMinutes} دقيقة ${act.isSimulation ? "· (محاكاة)" : ""}',
                          style: AppTheme.cairo(
                            color: _textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (act.status == 'active')
                    TextButton(
                      onPressed: () async {
                        await _runAction(
                          'تم إلغاء الإجراء وتسجيل التدقيق',
                          () => sec.revokeSecurityAction(act.id),
                        );
                      },
                      child: Text(
                        'إلغاء الإجراء',
                        style: AppTheme.cairo(color: _emerald),
                      ),
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 14. الواجهة الرابعة عشر: تدقيق نشاط المحققين (Investigator Audit)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildInvestigatorAuditView(SecurityProvider sec) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildSectionHeader(
          title: 'تدقيق نشاط المحققين والمسؤولين (Investigator Audit Logs)',
          subtitle:
              'سجل شفاف وغير قابل للتعديل يوثق كافة القرارات، الاطلاع على الأدلة، وإجراءات الحظر',
          icon: Icons.history_edu_rounded,
        ),
        const SizedBox(height: 18),

        if (sec.auditLogs.isEmpty)
          _buildEmptyCard('لا توجد سجلات تدقيق للمحققين حالياً')
        else
          ...sec.auditLogs.map((log) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified_outlined, color: _neonCyan, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الإجراء: ${log.actionArabic} · المورد: ${log.resourceType}',
                          style: AppTheme.cairo(
                            color: _textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          'المحقق: ${log.investigatorId} · المعرف: ${log.resourceId}',
                          style: AppTheme.cairo(
                            color: _textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${log.occurredAt.hour}:${log.occurredAt.minute}',
                    style: TextStyle(color: _textFaint, fontSize: 11),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 15. الواجهة الخامسة عشر: إعدادات الأمان والتصليد (Security Hardening Settings)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildSecuritySettingsView(SecurityProvider sec) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildSectionHeader(
          title: 'إعدادات الأمان والتصليد (Security Hardening & Posture)',
          subtitle: 'سياسات RLS، تحديد المعدل، والتحقق من سلامة الأدلة على الخادم',
          icon: Icons.tune_rounded,
        ),
        const SizedBox(height: 20),

        // بطاقة التحكم في مظهر اللوحة (نهاري / ليلي / تلقائي)
        const SocThemeSettingsCard(),
        const SizedBox(height: 18),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSettingTile(
                title: 'سياسات RLS على جداول المنظومة الأمنية',
                desc:
                    'تُطبَّق بعد تشغيل الهجرة؛ حالة التطبيق الفعلية تُتحقق من Supabase لا من الواجهة',
                icon: Icons.lock_outline_rounded,
                active: true,
              ),
              Divider(color: _border),
              _buildSettingTile(
                title: 'التحقق الخادمي من سلامة الأدلة (SHA-256)',
                desc: 'تُحسب البصمة داخل الدالة الطرفية وتُسجَّل في سجل الحيازة',
                icon: Icons.fingerprint_rounded,
                active: true,
              ),
              Divider(color: _border),
              _buildSettingTile(
                title: 'كشف أنماط الحقن والبرمجة عبر المواقع',
                desc: 'فحص محلي للأنماط مع تسجيل الأحداث عبر security-event-ingest',
                icon: Icons.shield_rounded,
                active: true,
              ),
              Divider(color: _border),
              _buildSettingTile(
                title: 'تحديد معدل الطلبات على الدوال الطرفية',
                desc: 'الحدود قابلة للضبط عبر متغيرات البيئة في Supabase',
                icon: Icons.lock_reset_rounded,
                active: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingTile({
    required String title,
    required String desc,
    required IconData icon,
    required bool active,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: active ? _emerald : _textFaint, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.cairo(
                    color: _textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  desc,
                  style: AppTheme.cairo(color: _textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _emerald.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'مُنفَّذ في الكود',
              style: AppTheme.cairo(
                color: _emerald,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // نوافذ الحوار التفاعلية (Dialogs)
  // ═══════════════════════════════════════════════════════════════════════════

  void _showBlockIpDialog({String? prefillIp, String? reason}) {
    final ipCtrl = TextEditingController(text: prefillIp ?? '');
    final reasonCtrl = TextEditingController(text: reason ?? '');
    bool isSim = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDState) => Dialog(
          backgroundColor: _surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.block_rounded, color: _criticalRed, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'حظر عنوان IP',
                      style: AppTheme.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildDialogField(
                  controller: ipCtrl,
                  label: 'عنوان IP المستهدف',
                  hint: '192.168.1.100',
                ),
                const SizedBox(height: 12),
                _buildDialogField(
                  controller: reasonCtrl,
                  label: 'سبب الحظر الجنائي',
                  hint: 'محاولة اختراق أو تخمين كلمات مرور',
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  value: isSim,
                  onChanged: (v) => setDState(() => isSim = v ?? false),
                  title: Text(
                    'وضع المحاكاة (Simulation Mode - بدون تعطيل حقيقي)',
                    style: AppTheme.cairo(fontSize: 12, color: _textSecondary),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: _neonCyan,
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('إلغاء', style: TextStyle(color: _textMuted)),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        if (ipCtrl.text.trim().isEmpty) return;
                        final ok = await _runAction(
                          isSim
                              ? 'تم تسجيل الإجراء كمحاكاة دون تطبيق حظر'
                              : 'تم تنفيذ إجراء الحظر وتسجيل التدقيق',
                          () => context.read<SecurityProvider>().executeSecurityAction(
                            actionType: 'ip_block',
                            targetIdentifier: ipCtrl.text.trim(),
                            reason: reasonCtrl.text.trim().isEmpty
                                ? 'حظر أمني مباشر'
                                : reasonCtrl.text.trim(),
                            isSimulation: isSim,
                          ),
                        );
                        if (ok && ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _criticalRed,
                      ),
                      child: const Text('تأكيد الحظر'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddIncidentDialog() {
    final titleCtrl = TextEditingController();
    final summaryCtrl = TextEditingController();
    String sev = 'high';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDState) => Dialog(
          backgroundColor: _surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 440),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.crisis_alert_rounded,
                      color: _highOrange,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'تسجيل حادث أمني جديد',
                      style: AppTheme.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildDialogField(
                  controller: titleCtrl,
                  label: 'عنوان الحادث',
                  hint: 'اختراق مسار إداري، هجوم حقن SQL...',
                ),
                const SizedBox(height: 12),
                _buildDialogField(
                  controller: summaryCtrl,
                  label: 'الملخص والوصف الجنائي',
                  hint: 'تفاصيل ما تم رصده والإجراء الفوري...',
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('إلغاء', style: TextStyle(color: _textMuted)),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        if (titleCtrl.text.trim().isEmpty) return;
                        final ok = await _runAction(
                          'تم تسجيل الحادث الأمني في قاعدة البيانات',
                          () => context.read<SecurityProvider>().createIncident(
                            title: titleCtrl.text.trim(),
                            summary: summaryCtrl.text.trim(),
                            severity: sev,
                            priority: 'high',
                          ),
                        );
                        if (ok && ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _highOrange,
                      ),
                      child: const Text('حفظ الحادث'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddCaseDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final ipsCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.folder_special_rounded,
                    color: _purpleAccent,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'فتح قضية تحقيق جنائي رقمي',
                    style: AppTheme.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildDialogField(
                controller: titleCtrl,
                label: 'عنوان القضية الجنائية',
                hint: 'التحقيق في حملة استهداف خوادم البيانات',
              ),
              const SizedBox(height: 12),
              _buildDialogField(
                controller: descCtrl,
                label: 'وصف وتفاصيل القضية',
                hint: 'ملخص القضية الجنائية والوقائع المرصودة...',
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              _buildDialogField(
                controller: ipsCtrl,
                label: 'العناوين المشبوهة (مفصولة بفواصل)',
                hint: '198.51.100.42, 203.0.113.88',
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text('إلغاء', style: TextStyle(color: _textMuted)),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      if (titleCtrl.text.trim().isEmpty) return;
                      final ips = ipsCtrl.text
                          .split(',')
                          .map((s) => s.trim())
                          .where((s) => s.isNotEmpty)
                          .toList();
                      final ok = await _runAction(
                        'تم فتح القضية الجنائية وتسجيل رقمها المرجعي',
                        () => context.read<SecurityProvider>().createInvestigationCase(
                          title: titleCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                          targetIps: ips,
                        ),
                      );
                      if (ok && ctx.mounted) Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _purpleAccent,
                    ),
                    child: const Text('تأكيد فتح القضية'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddEvidenceDialog() {
    final descCtrl = TextEditingController();
    final sourceCtrl = TextEditingController(text: 'إدخال يدوي من المحقق');
    final contentCtrl = TextEditingController();
    String type = 'log_snippet';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDState) => Dialog(
          backgroundColor: _surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 440),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.fingerprint_rounded, color: _emerald, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'تحريز دليل جنائي رقمي',
                      style: AppTheme.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildDialogField(
                  controller: sourceCtrl,
                  label: 'مصدر الدليل',
                  hint: 'سجلات الخادم، قاعدة البيانات، الشبكة',
                ),
                const SizedBox(height: 12),
                _buildDialogField(
                  controller: descCtrl,
                  label: 'وصف الدليل',
                  hint: 'حزمة هجوم معترضة تثبت محاولة الاختراق',
                ),
                const SizedBox(height: 12),
                _buildDialogField(
                  controller: contentCtrl,
                  label: 'محتوى الدليل لحساب SHA-256',
                  hint: 'النص أو كود السجل الخام...',
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('إلغاء', style: TextStyle(color: _textMuted)),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        if (contentCtrl.text.trim().isEmpty) return;
                        final ok = await _runAction(
                          'تم تحريز الدليل وحساب بصمة SHA-256',
                          () => context.read<SecurityProvider>().addDigitalEvidence(
                            evidenceType: type,
                            source: sourceCtrl.text.trim(),
                            description: descCtrl.text.trim(),
                            rawEvidenceContent: contentCtrl.text.trim(),
                          ),
                        );
                        if (ok && ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _emerald,
                      ),
                      child: const Text('تحريز الدليل وحساب بصمته'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showVerifyHashDialog(DigitalEvidenceModel evidence) {
    final contentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.verified_user_rounded, color: _neonCyan, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'فحص سلامة التجزئة (Hash Audit)',
                    style: AppTheme.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'الدليل: ${evidence.evidenceNumber}',
                style: TextStyle(
                  color: _textSecondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              _buildDialogField(
                controller: contentCtrl,
                label: 'محتوى الدليل الحالي لإعادة حساب البصمة',
                hint: 'أدخل المحتوى النصي كما سُجِّل وقت التحريز',
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text('إغلاق', style: TextStyle(color: _textMuted)),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      if (contentCtrl.text.trim().isEmpty) return;
                      try {
                        final match = await context
                            .read<SecurityProvider>()
                            .verifyEvidenceHash(evidence, contentCtrl.text);
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showSnack(
                          match
                              ? 'نتيجة التحقق الخادمي: البصمة مطابقة للسجل المخزّن'
                              : 'نتيجة التحقق الخادمي: البصمة غير مطابقة للسجل المخزّن',
                          match ? _emerald : _criticalRed,
                        );
                      } on SecurityOperationException catch (e) {
                        _showSnack(e.message, _criticalRed);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _neonCyan,
                      foregroundColor: _isDark ? Colors.black : Colors.white,
                    ),
                    child: const Text('التحقق الخادمي من البصمة'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDrillSimulationDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.science_outlined, color: _purpleAccent, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'محاكاة هجوم تدريبي (Security Drill)',
                    style: AppTheme.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'اختبار محلي لمنطق الكشف فقط؛ لا تُنشأ أحداث أمنية في قاعدة البيانات '
                'ولا تُطبَّق إجراءات حظر من هذه الشاشة.',
                style: AppTheme.cairo(fontSize: 12, color: _textMuted),
              ),
              const SizedBox(height: 16),
              _buildDrillButton('1. فحص نمط حقن SQL', () {
                final detected = SecurityMonitoringService.detectSqlInjection(
                  "' OR '1'='1' UNION SELECT * FROM users --",
                );
                Navigator.pop(ctx);
                _showSnack(
                  detected
                      ? 'منطق الكشف تعرّف على نمط حقن SQL (اختبار محلي)'
                      : 'لم يتعرف المنطق على النمط؛ راجع القاعدة',
                  detected ? _criticalRed : _highOrange,
                );
              }),
              _buildDrillButton('2. فحص نمط برمجة عبر المواقع (XSS)', () {
                final detected = SecurityMonitoringService.detectXss(
                  "<script>alert('XSS_DRILL')</script>",
                );
                Navigator.pop(ctx);
                _showSnack(
                  detected
                      ? 'منطق الكشف تعرّف على نمط XSS (اختبار محلي)'
                      : 'لم يتعرف المنطق على النمط؛ راجع القاعدة',
                  detected ? _highOrange : _highOrange,
                );
              }),
              _buildDrillButton('3. فحص اجتياز المسارات', () {
                final detected = SecurityMonitoringService.detectPathTraversal(
                  '../../../../etc/passwd',
                );
                Navigator.pop(ctx);
                _showSnack(
                  detected
                      ? 'منطق الكشف تعرّف على اجتياز المسارات (اختبار محلي)'
                      : 'لم يتعرف المنطق على النمط؛ راجع القاعدة',
                  detected ? _mediumAmber : _highOrange,
                );
              }),
              _buildDrillButton('4. فحص عتبة تخمين كلمات المرور', () {
                SecurityMonitoringService.recordFailedLogin('drill@example.invalid');
                final count =
                    SecurityMonitoringService.recentFailedAttempts('drill@example.invalid');
                Navigator.pop(ctx);
                _showSnack(
                  'العدّاد المحلي للتجربة: $count محاولة خلال دقيقتين (لا يُرسل للخادم)',
                  _neonCyan,
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrillButton(String label, VoidCallback onTap) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: _textPrimary,
          side: BorderSide(color: _border),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          alignment: Alignment.centerRight,
        ),
        child: Text(
          label,
          style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildDialogField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.cairo(fontSize: 12, color: _textSecondary)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: AppTheme.cairo(fontSize: 13, color: _textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTheme.cairo(fontSize: 12, color: _textFaint),
            filled: true,
            fillColor: _bg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: _border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: _border),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // شاشات ومكونات فرعية (Helper Widgets)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return SocPageHeader(title: title, subtitle: subtitle, icon: icon);
  }

  Widget _buildEmptyCard(String msg) {
    return SocEmptyState(message: msg);
  }

  Widget _buildLoadingState() {
    return Center(child: CircularProgressIndicator(color: _neonCyan));
  }
}
