import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/responsive.dart';
import 'chefs_directory_view.dart';

/// صفحة مجتمع الطهاة (مسار مستقل) — تعتمد على نفس مكوّن الدليل العصري
/// المستخدم في تبويب الطهاة بالصفحة الرئيسية، لضمان اتساق التصميم.
class ChefsListScreen extends StatelessWidget {
  const ChefsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        appBar: const PreferredSize(
          preferredSize: Size.fromHeight(72),
          child: _ChefsListHeader(),
        ),
        body: Responsive.constrainWidth(
          context,
          child: const ChefsDirectoryView(),
        ),
      ),
    );
  }
}

class _ChefsListHeader extends StatelessWidget {
  const _ChefsListHeader();

  static const Color _headerBase = Color(0xFF1C1310);
  static const Color _headerAccent = Color(0xFFF06319);

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [_headerBase, Color(0xFF2A1810), _headerBase],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned(
              top: -60,
              right: -40,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _headerAccent.withValues(alpha: 0.34),
                      _headerAccent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -70,
              left: 30,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.freshGreen.withValues(alpha: 0.16),
                      AppTheme.freshGreen.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 2.5,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _headerAccent,
                      Color(0xFFFFB25E),
                      AppTheme.freshGreen,
                      _headerAccent,
                    ],
                  ),
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: SizedBox(
                  height: 72,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'رجوع',
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: AppTheme.orangeGradient,
                            boxShadow: AppTheme.buttonShadow,
                          ),
                          child: const Icon(
                            Icons.soup_kitchen_rounded,
                            color: Colors.white,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'مجتمع الطهاة',
                                style: AppTheme.cairo(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.25,
                                ),
                              ),
                              Text(
                                'اكتشف مواهب الطهي وتابع المفضّلين',
                                style: AppTheme.cairo(
                                  fontSize: 10.5,
                                  color: Colors.white.withValues(alpha: 0.62),
                                  height: 1.35,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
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
}
