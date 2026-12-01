import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../config/app_brand.dart';
import '../models/recipe.dart';

/// خدمة توليد وتنزيل بروشور الوصفة الاحترافي على ورقة A4
class RecipeBrochureService {
  /// توليد وتنزيل البروشور بصيغة PDF
  static Future<void> downloadRecipeBrochure({
    required RecipeModel recipe,
    String? chefName,
    String? categoryName,
  }) async {
    final doc = pw.Document();

    final regularFont = await PdfGoogleFonts.cairoRegular();
    final boldFont = await PdfGoogleFonts.cairoBold();
    pw.MemoryImage? brandLogo;
    try {
      final logoBytes = await rootBundle.load(AppBrand.logoAsset);
      brandLogo = pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (_) {}

    final chefDisplay = chefName ?? 'شيف المنصة المعتمد';
    final categoryDisplay = categoryName ?? recipe.dishType;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
        build: (pw.Context context) {
          return pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.orange900, width: 2),
              borderRadius: pw.BorderRadius.circular(14),
            ),
            padding: const pw.EdgeInsets.all(20),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                // ─── ترويسة البروشور ───
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.brown900,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Row(
                        children: [
                          if (brandLogo != null) ...[
                            pw.ClipOval(
                              child: pw.Image(brandLogo, width: 38, height: 38),
                            ),
                            pw.SizedBox(width: 10),
                          ],
                          pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                '${AppBrand.name} 🍲',
                                style: pw.TextStyle(
                                  font: boldFont,
                                  fontSize: 18,
                                  color: PdfColors.orange400,
                                ),
                              ),
                              pw.Text(
                                'بطاقة الوصفة الرسمية • ${AppBrand.tagline}',
                                style: pw.TextStyle(
                                  font: regularFont,
                                  fontSize: 9,
                                  color: PdfColors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: pw.BoxDecoration(
                          color: PdfColors.orange800,
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        child: pw.Text(
                          'وصفة مجانية معتمدة',
                          style: pw.TextStyle(
                            font: boldFont,
                            fontSize: 10,
                            color: PdfColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(height: 14),

                // ─── عنوان الوصفة وبيانات الشيف ───
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            recipe.title,
                            style: pw.TextStyle(
                              font: boldFont,
                              fontSize: 20,
                              color: PdfColors.brown900,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            'إعداد الشيف: $chefDisplay • تصنيف: $categoryDisplay',
                            style: pw.TextStyle(
                              font: boldFont,
                              fontSize: 11,
                              color: PdfColors.orange900,
                            ),
                          ),
                          if (recipe.description.isNotEmpty) ...[
                            pw.SizedBox(height: 6),
                            pw.Text(
                              recipe.description,
                              maxLines: 3,
                              style: pw.TextStyle(
                                font: regularFont,
                                fontSize: 9.5,
                                color: PdfColors.grey700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                pw.SizedBox(height: 10),

                // ─── شريط المؤشرات (الوقت، الأشخاص، الصعوبة، التقييم) ───
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.orange50,
                    borderRadius: pw.BorderRadius.circular(8),
                    border: pw.Border.all(color: PdfColors.orange200),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                    children: [
                      _buildMetric(
                          'وقت التحضير', '${recipe.cookingTime} دقيقة', boldFont, regularFont),
                      _buildMetric(
                          'عدد الحصص', '${recipe.servings} أشخاص', boldFont, regularFont),
                      _buildMetric(
                          'مستوى الصعوبة', recipe.difficulty, boldFont, regularFont),
                      _buildMetric('التقييم',
                          '★ ${recipe.averageRating.toStringAsFixed(1)}', boldFont, regularFont),
                    ],
                  ),
                ),

                pw.SizedBox(height: 14),

                // ─── محتوى الوصفة في عمودين (المكونات والخطوات) ───
                pw.Expanded(
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // عمود المقادير (عرض 38%)
                      pw.Container(
                        width: 175,
                        padding: const pw.EdgeInsets.all(12),
                        decoration: pw.BoxDecoration(
                          color: PdfColors.grey100,
                          borderRadius: pw.BorderRadius.circular(8),
                          border: pw.Border.all(color: PdfColors.grey300),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              '🛒 المقادير والمكونات:',
                              style: pw.TextStyle(
                                font: boldFont,
                                fontSize: 12,
                                color: PdfColors.brown900,
                              ),
                            ),
                            pw.Divider(color: PdfColors.grey300),
                            pw.SizedBox(height: 4),
                            ...recipe.ingredients.map(
                              (ing) => pw.Padding(
                                padding: const pw.EdgeInsets.only(bottom: 5),
                                child: pw.Row(
                                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                                  children: [
                                    pw.Text('• ',
                                        style: pw.TextStyle(
                                            font: boldFont,
                                            color: PdfColors.orange800,
                                            fontSize: 11)),
                                    pw.Expanded(
                                      child: pw.Text(
                                        ing,
                                        style: pw.TextStyle(
                                          font: regularFont,
                                          fontSize: 9.5,
                                          color: PdfColors.grey900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      pw.SizedBox(width: 14),

                      // عمود الخطوات (عرض باقي المساحة)
                      pw.Expanded(
                        child: pw.Container(
                          padding: const pw.EdgeInsets.all(12),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.white,
                            borderRadius: pw.BorderRadius.circular(8),
                            border: pw.Border.all(color: PdfColors.orange200),
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                '👩‍🍳 خطوات التحضير خطوة بخطوة:',
                                style: pw.TextStyle(
                                  font: boldFont,
                                  fontSize: 12,
                                  color: PdfColors.brown900,
                                ),
                              ),
                              pw.Divider(color: PdfColors.orange100),
                              pw.SizedBox(height: 4),
                              ...List.generate(
                                recipe.steps.length,
                                (idx) => pw.Padding(
                                  padding: const pw.EdgeInsets.only(bottom: 7),
                                  child: pw.Row(
                                    crossAxisAlignment:
                                        pw.CrossAxisAlignment.start,
                                    children: [
                                      pw.Container(
                                        width: 16,
                                        height: 16,
                                        decoration: pw.BoxDecoration(
                                          color: PdfColors.orange800,
                                          shape: pw.BoxShape.circle,
                                        ),
                                        alignment: pw.Alignment.center,
                                        child: pw.Text(
                                          '${idx + 1}',
                                          style: pw.TextStyle(
                                            font: boldFont,
                                            fontSize: 8.5,
                                            color: PdfColors.white,
                                          ),
                                        ),
                                      ),
                                      pw.SizedBox(width: 8),
                                      pw.Expanded(
                                        child: pw.Text(
                                          recipe.steps[idx],
                                          style: pw.TextStyle(
                                            font: regularFont,
                                            fontSize: 9.5,
                                            lineSpacing: 2,
                                            color: PdfColors.grey900,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(height: 10),

                // ─── تذييل البروشور ومعلومات التواصل ورمز QR ───
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.brown900,
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Row(
                    children: [
                      // رمز الاستجابة السريعة QR Code
                      pw.Container(
                        padding: const pw.EdgeInsets.all(4),
                        decoration: pw.BoxDecoration(
                          color: PdfColors.white,
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        child: pw.BarcodeWidget(
                          barcode: pw.Barcode.qrCode(),
                          data: 'https://daralmakulat.com/recipes/${recipe.id}',
                          width: 48,
                          height: 48,
                        ),
                      ),
                      pw.SizedBox(width: 12),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'حمّل تطبيق "${AppBrand.name}" الآن عبر مسح الرمز 📲',
                              style: pw.TextStyle(
                                font: boldFont,
                                fontSize: 10,
                                color: PdfColors.orange400,
                              ),
                            ),
                            pw.SizedBox(height: 2),
                            pw.Text(
                              'الموقع الإلكتروني: www.daralmakulat.com | البريد: support@daralmakulat.com | هاتف: 770000000 967+',
                              style: pw.TextStyle(
                                font: regularFont,
                                fontSize: 8,
                                color: PdfColors.white,
                              ),
                            ),
                            pw.Text(
                              'جميع الحقوق محفوظة لمنصة ${AppBrand.name} © 2026 • تذوّق أطيب اللحظات',
                              style: pw.TextStyle(
                                font: regularFont,
                                fontSize: 7.5,
                                color: PdfColors.grey400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: 'بروشور_${recipe.title.replaceAll(RegExp(r'\s+'), '_')}.pdf',
    );
  }

  static pw.Widget _buildMetric(
      String label, String value, pw.Font boldFont, pw.Font regularFont) {
    return pw.Column(
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            font: regularFont,
            fontSize: 8.5,
            color: PdfColors.grey700,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            font: boldFont,
            fontSize: 10.5,
            color: PdfColors.brown900,
          ),
        ),
      ],
    );
  }
}
