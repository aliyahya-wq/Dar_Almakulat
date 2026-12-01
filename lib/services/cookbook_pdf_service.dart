import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../config/app_brand.dart';
import '../models/cookbook.dart';

/// خدمة تصدير وتنزيل كتب الطبخ كملف PDF احترافي
class CookbookPdfService {
  /// توليد وتنزيل كتاب الطبخ بصيغة PDF
  static Future<void> downloadCookbookPdf(CookbookModel book) async {
    final doc = pw.Document();

    // تحميل خط القاهرة العربي والشعار الرسمي
    final regularFont = await PdfGoogleFonts.cairoRegular();
    final boldFont = await PdfGoogleFonts.cairoBold();
    pw.MemoryImage? brandLogo;
    try {
      final logoBytes = await rootBundle.load(AppBrand.logoAsset);
      brandLogo = pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (_) {}

    // ─── صفحة الغلاف ───
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
        build: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(32),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.brown900, width: 3),
              borderRadius: pw.BorderRadius.circular(16),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  children: [
                    if (brandLogo != null) ...[
                      pw.ClipOval(
                        child: pw.Image(brandLogo, width: 72, height: 72),
                      ),
                      pw.SizedBox(height: 8),
                    ],
                    pw.Text(
                      'منصة ${AppBrand.name}',
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 16,
                        color: PdfColors.orange900,
                      ),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Container(
                      height: 2,
                      width: 120,
                      color: PdfColors.orange700,
                    ),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Text(
                      book.title,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 28,
                        color: PdfColors.brown900,
                      ),
                    ),
                    pw.SizedBox(height: 16),
                    pw.Text(
                      'تأليف: الشيف ${book.authorName}',
                      style: pw.TextStyle(
                        font: regularFont,
                        fontSize: 18,
                        color: PdfColors.grey800,
                      ),
                    ),
                    pw.SizedBox(height: 12),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.orange50,
                        borderRadius: pw.BorderRadius.circular(12),
                        border: pw.Border.all(color: PdfColors.orange300),
                      ),
                      child: pw.Text(
                        'تصنيف: ${book.category}',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 12,
                          color: PdfColors.orange900,
                        ),
                      ),
                    ),
                    pw.SizedBox(height: 20),
                    pw.Text(
                      book.description,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        font: regularFont,
                        fontSize: 13,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: 'https://daralmakulat.com/cookbooks/${book.id}',
                      width: 70,
                      height: 70,
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'امسح الرمز لتصفح المزيد من الكتب على المنصة',
                      style: pw.TextStyle(
                        font: regularFont,
                        fontSize: 10,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'جميع الحقوق محفوظة © ${AppBrand.name}',
                      style: pw.TextStyle(
                        font: regularFont,
                        fontSize: 9,
                        color: PdfColors.grey500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );

    // ─── صفحات الفصول ───
    for (int i = 0; i < book.chapters.length; i++) {
      final chapter = book.chapters[i];
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          textDirection: pw.TextDirection.rtl,
          theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
          build: (pw.Context context) {
            return pw.Container(
              padding: const pw.EdgeInsets.all(24),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // رأس الفصل
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        book.title,
                        style: pw.TextStyle(
                          font: regularFont,
                          fontSize: 10,
                          color: PdfColors.grey600,
                        ),
                      ),
                      pw.Text(
                        'الفصل ${i + 1} من ${book.chapters.length}',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 10,
                          color: PdfColors.orange800,
                        ),
                      ),
                    ],
                  ),
                  pw.Divider(color: PdfColors.grey300, thickness: 1),
                  pw.SizedBox(height: 14),

                  // عنوان الفصل
                  pw.Text(
                    chapter.title,
                    style: pw.TextStyle(
                      font: boldFont,
                      fontSize: 20,
                      color: PdfColors.brown900,
                    ),
                  ),
                  pw.SizedBox(height: 16),

                  // نص المحتوى
                  pw.Text(
                    chapter.content,
                    style: pw.TextStyle(
                      font: regularFont,
                      fontSize: 13.5,
                      lineSpacing: 5,
                      color: PdfColors.grey900,
                    ),
                  ),
                  pw.SizedBox(height: 20),

                  // نصائح الشيف إن وجدت
                  if (chapter.tips.isNotEmpty) ...[
                    pw.Container(
                      padding: const pw.EdgeInsets.all(12),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.amber50,
                        borderRadius: pw.BorderRadius.circular(8),
                        border: pw.Border.all(color: PdfColors.amber300),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            '💡 نصائح وتوجيهات الشيف:',
                            style: pw.TextStyle(
                              font: boldFont,
                              fontSize: 12,
                              color: PdfColors.brown800,
                            ),
                          ),
                          pw.SizedBox(height: 6),
                          ...chapter.tips.map(
                            (tip) => pw.Padding(
                              padding: const pw.EdgeInsets.only(bottom: 4),
                              child: pw.Text(
                                '• $tip',
                                style: pw.TextStyle(
                                  font: regularFont,
                                  fontSize: 11,
                                  color: PdfColors.grey800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  pw.Spacer(),

                  // تذييل الصفحة
                  pw.Divider(color: PdfColors.grey300, thickness: 0.5),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        '${AppBrand.name} - www.daralmakulat.com',
                        style: pw.TextStyle(
                          font: regularFont,
                          fontSize: 9,
                          color: PdfColors.grey500,
                        ),
                      ),
                      pw.Text(
                        'صفحة ${context.pageNumber}',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 9,
                          color: PdfColors.grey600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    // تنزيل أو طباعة الملف
    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: '${book.title.replaceAll(RegExp(r'\s+'), '_')}.pdf',
    );
  }
}
