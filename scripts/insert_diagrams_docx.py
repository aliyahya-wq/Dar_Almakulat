# -*- coding: utf-8 -*-
"""إدراج المخططات الهندسية في نسخة جديدة من تقرير التخرج.

- يستبدل الأشكال النصية (جداول 1×1) داخل المتن بالصور المصدّرة.
- يستبدل صورة ERD المدمجة القديمة باللوحة الجديدة مع الحفاظ على موضعها.
- يضيف ملحقاً أفقياً يضم اللوحات الخمس عشرة كاملة بتسميات رسمية.
"""
import sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")

from docx import Document
from docx.enum.section import WD_ORIENT, WD_SECTION
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn
from docx.shared import Inches

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "docs" / "تقرير مشروع التخرج - معاً أكلنا أحلى (محدث).docx"
OUT = ROOT / "docs" / "تقرير مشروع التخرج - معاً أكلنا أحلى (مع المخططات).docx"
PNG = ROOT / "docs" / "diagrams" / "png"

# فهرس الجداول في الملف الأصلي (1-based) -> اللوحة التي تحل محلها
REPLACEMENTS = {
    6: ("slide_14.png", "الهيكل العام لطبقات المشروع", 6.30),   # شكل 1
    12: ("slide_13.png", "بنية العميل والخادم", 6.30),           # شكل 2
    22: ("slide_05.png", "مخطط تدفق البيانات — المستوى الصفري", 6.30),  # شكل 4
}

APPENDIX = [
    (1, "مخطط الكيانات والعلاقات — النطاق الوظيفي"),
    (2, "مخطط الكيانات والعلاقات — المستخدمون والإدارة"),
    (3, "مخطط الكيانات والعلاقات — الأمان والاستجابة"),
    (4, "مخطط الكيانات والعلاقات — التحقيق الجنائي الرقمي"),
    (5, "مخطط تدفق البيانات — المستوى الصفري"),
    (6, "مخطط تدفق البيانات — المستوى الأول"),
    (7, "مخطط تدفق البيانات — المستوى الثاني للوصفات والبيع"),
    (8, "مخطط تدفق البيانات — المستوى الثاني لإدارة الفيديوهات"),
    (9, "مخطط تدفق البيانات — المستوى الثاني للأمان والتحقيق"),
    (10, "مخطط حالات الاستخدام"),
    (11, "نموذج الشلال"),
    (12, "دورة حياة تطوير البرمجيات"),
    (13, "بنية العميل والخادم"),
    (14, "الهيكل العام لطبقات المشروع"),
    (15, "الخطة الزمنية لتنفيذ المشروع"),
]


def set_rtl(paragraph):
    pPr = paragraph._p.get_or_add_pPr()
    pPr.set("rtl", "1")


def set_latin(paragraph):
    """ضبط لغة الأرقام والرموز اللاتينية في التسميات."""
    for run in paragraph.runs:
        rPr = run._r.get_or_add_rPr()
        rPr.set("lang", "en-US")


def replace_table(doc, index, image, width_in):
    tbl = doc.tables[index - 1]
    parent = tbl._tbl.getparent()
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Inches(0.06)
    p.paragraph_format.space_after = Inches(0.06)
    p.add_run().add_picture(str(image), width=Inches(width_in))
    parent.insert(parent.index(tbl._tbl) + 1, p._p)
    parent.remove(tbl._tbl)


def replace_embedded_erd(doc, image):
    """يستبدل word/media/image3.png ويضبط أبعاد الشكلين اللذين يستخدمانه."""
    data = image.read_bytes()
    rid = None
    for shape in doc.inline_shapes:
        r = shape._inline.graphic.graphicData.pic.blipFill.blip.embed
        part = doc.part.related_parts[r]
        if str(part.partname) == "/word/media/image3.png":
            rid = r
            ratio = 2667 / 1886
            shape.width = Inches(6.30)
            shape.height = Inches(6.30 / ratio)
    if rid is None:
        print("WARN: لم يُعثر على صورة ERD المدمجة")
        return
    part = doc.part.related_parts[rid]
    part._blob = data
    if hasattr(part, "_image"):
        part._image = None
    print("OK: استُبدلت صورة ERD المدمجة")


def caption(doc, text, page_break_before=False):
    p = doc.add_paragraph(style="CaptionAR")
    set_rtl(p)
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.add_run(text)
    set_latin(p)
    if page_break_before:
        p.paragraph_format.page_break_before = True
    return p


def build():
    doc = Document(SRC)
    original_tables = len(doc.tables)
    original_shapes = len(doc.inline_shapes)

    # 1) استبدال الأشكال النصية داخل المتن (من الأعلى إلى الأسفل)
    for idx in sorted(REPLACEMENTS, reverse=True):
        file, _, width = REPLACEMENTS[idx]
        replace_table(doc, idx, PNG / file, width)
        print(f"OK: استُبدل الجدول {idx} بـ {file}")

    # 2) استبدال صورة ERD الحالية
    replace_embedded_erd(doc, PNG / "slide_01.png")

    # 2.1) إزالة النسخة المكرّرة من صورة ERD داخل فقرة التسمية الأصلية
    for para in doc.paragraphs:
        if not para.text.strip().startswith("شكل 3:"):
            continue
        drawing_runs = [r for r in para.runs if r._r.xpath(".//w:drawing")]
        if len(drawing_runs) > 1:
            for extra in drawing_runs[1:]:
                extra._r.getparent().remove(extra._r)
            print("OK: أُزيلت النسخة المكرّرة من صورة ERD")
            break

    # 3) الملحق الأفقي
    sec = doc.add_section(WD_SECTION.NEW_PAGE)
    sec.orientation = WD_ORIENT.LANDSCAPE
    sec.page_width = Inches(11.69)
    sec.page_height = Inches(8.27)
    sec.left_margin = sec.right_margin = Inches(0.50)
    sec.top_margin = sec.bottom_margin = Inches(0.45)

    h = doc.add_paragraph(style="Heading 1")
    set_rtl(h)
    h.add_run("الملحق هـ: المخططات الهندسية")
    set_latin(h)

    intro = doc.add_paragraph()
    set_rtl(intro)
    intro.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    intro.add_run(
        "يضم هذا الملحق المخططات الهندسية المعتمدة للمشروع بصيغة رقمية قابلة للتكبير "
        "والطباعة، بعد استبدال الرسوم النصية المبسّطة في متن التقرير. تعرض اللوحات "
        "كيانات قاعدة البيانات، وتدفقات البيانات، وحالات الاستخدام، ونماذج التطوير، "
        "والبنية التقنية، والخطة الزمنية."
    )

    for i, (n, title) in enumerate(APPENDIX):
        p = doc.add_paragraph()
        set_rtl(p)
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_after = Inches(0.04)
        if i > 0:
            p.paragraph_format.page_break_before = True
        p.add_run().add_picture(str(PNG / f"slide_{n:02d}.png"), width=Inches(9.55))
        caption(doc, f"شكل {35 + n}: {title}")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    doc.save(OUT)

    # 4) تحقق سريع
    check = Document(OUT)
    print(f"OK {OUT}")
    print(f"tables {original_tables} -> {len(check.tables)}")
    print(f"inline_shapes {original_shapes} -> {len(check.inline_shapes)}")
    print(f"sections {len(check.sections)}")
    print(f"bytes {OUT.stat().st_size}")


if __name__ == "__main__":
    build()
