# -*- coding: utf-8 -*-
"""توليد عرض دار المأكولات بصيغة PowerPoint من النسخة ثنائية النغمة.

ال运行: python scripts/build_investor_pptx.py
المخرج: docs/investor_pitch_deck.pptx
"""
from pathlib import Path

from pptx import Presentation
from pptx.dml.color import RGBColor
from pptx.enum.shapes import MSO_SHAPE
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.oxml.ns import qn
from pptx.oxml.xmlchemy import OxmlElement
from pptx.util import Inches, Pt

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "investor_pitch_deck.pptx"
FONT = "Tahoma"  # الخط العربي المتاح على Windows دون تبعية خارجية
W, H = 13.333, 7.5

# درجات لونية مشتقة من لونين فقط: العميق والفاتح
TONES = {
    "deep": {
        "bg1": "080807", "bg2": "1D1A16", "fg": "F1EDE5",
        "muted": "A9A296", "line": "39342C", "accent": "C8B28A", "panel": "17140F",
    },
    "deepish": {
        "bg1": "141310", "bg2": "302B24", "fg": "F1EDE5",
        "muted": "B0A99C", "line": "474035", "accent": "C8B28A", "panel": "1E1B16",
    },
    "mid": {
        "bg1": "39342C", "bg2": "5D5548", "fg": "F7F3EB",
        "muted": "D6CFC1", "line": "6E6556", "accent": "DCC79E", "panel": "4A443A",
    },
    "lightish": {
        "bg1": "CFC7B8", "bg2": "E8E2D7", "fg": "171512",
        "muted": "5D574C", "line": "B3A998", "accent": "7A653E", "panel": "DED7CA",
    },
    "light": {
        "bg1": "EAE5DB", "bg2": "F7F4EE", "fg": "171512",
        "muted": "5D574C", "line": "C4BCAE", "accent": "7A653E", "panel": "F1EDE5",
    },
}


def rgb(value):
    return RGBColor.from_string(value)


def set_cs_font(run, typeface=FONT):
    """خط Complex Script للعربية حتى لا يستبدله PowerPoint بخط لاتيني."""
    rPr = run._r.get_or_add_rPr()
    rPr.set("lang", "ar-SA")
    cs = rPr.find(qn("a:cs"))
    if cs is None:
        cs = OxmlElement("a:cs")
        rPr.append(cs)
    cs.set("typeface", typeface)


def add_text(slide, x, y, w, h, text, size, color, bold=False,
             align=PP_ALIGN.RIGHT, valign=MSO_ANCHOR.TOP, spacing=1.15):
    box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = box.text_frame
    tf.clear()
    tf.word_wrap = True
    tf.margin_left = tf.margin_right = tf.margin_top = tf.margin_bottom = 0
    tf.vertical_anchor = valign
    for i, line in enumerate(text.split("\n")):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.alignment = align
        p.line_spacing = spacing
        pPr = p._p.get_or_add_pPr()
        pPr.set("rtl", "1")
        run = p.add_run()
        run.text = line
        f = run.font
        f.name = FONT
        f.size = Pt(size)
        f.bold = bold
        f.color.rgb = rgb(color)
        set_cs_font(run)
    return box


def add_bar(slide, x, y, w, h, color):
    shape = slide.shapes.add_shape(
        MSO_SHAPE.RECTANGLE, Inches(x), Inches(y), Inches(w), Inches(h)
    )
    shape.fill.solid()
    shape.fill.fore_color.rgb = rgb(color)
    shape.line.fill.background()
    return shape


def add_box(slide, x, y, w, h, fill=None, line=None, line_pt=0.75):
    shape = slide.shapes.add_shape(
        MSO_SHAPE.RECTANGLE, Inches(x), Inches(y), Inches(w), Inches(h)
    )
    if fill:
        shape.fill.solid()
        shape.fill.fore_color.rgb = rgb(fill)
    else:
        shape.fill.background()
    if line:
        shape.line.color.rgb = rgb(line)
        shape.line.width = Pt(line_pt)
    else:
        shape.line.fill.background()
    return shape


def add_circle(slide, x, y, d, fill, line, text, color):
    shape = slide.shapes.add_shape(
        MSO_SHAPE.OVAL, Inches(x), Inches(y), Inches(d), Inches(d)
    )
    shape.fill.solid()
    shape.fill.fore_color.rgb = rgb(fill)
    shape.line.color.rgb = rgb(line)
    shape.line.width = Pt(1)
    tf = shape.text_frame
    tf.clear()
    tf.margin_left = tf.margin_right = tf.margin_top = tf.margin_bottom = 0
    tf.vertical_anchor = MSO_ANCHOR.MIDDLE
    p = tf.paragraphs[0]
    p.alignment = PP_ALIGN.CENTER
    p._p.get_or_add_pPr().set("rtl", "1")
    run = p.add_run()
    run.text = text
    run.font.name = FONT
    run.font.size = Pt(12)
    run.font.bold = True
    run.font.color.rgb = rgb(color)
    set_cs_font(run)
    return shape


def add_gradient(slide, c1, c2):
    shape = slide.shapes.add_shape(
        MSO_SHAPE.RECTANGLE, 0, 0, Inches(W), Inches(H)
    )
    shape.line.fill.background()
    spPr = shape._element.spPr
    for tag in ("a:solidFill", "a:gradFill", "a:noFill", "a:blipFill", "a:pattFill"):
        el = spPr.find(qn(tag))
        if el is not None:
            spPr.remove(el)
    grad = OxmlElement("a:gradFill")
    grad.set("rotWithShape", "1")
    stops = OxmlElement("a:gsLst")
    for pos, color in ((0, c1), (100000, c2)):
        gs = OxmlElement("a:gs")
        gs.set("pos", str(pos))
        srgb = OxmlElement("a:srgbClr")
        srgb.set("val", color)
        gs.append(srgb)
        stops.append(gs)
    grad.append(stops)
    lin = OxmlElement("a:lin")
    lin.set("ang", str(45 * 60000))
    lin.set("scaled", "1")
    grad.append(lin)
    ln = spPr.find(qn("a:ln"))
    if ln is not None:
        spPr.insert(list(spPr).index(ln), grad)
    else:
        spPr.append(grad)
    tree = slide.shapes._spTree
    tree.remove(shape._element)
    tree.insert(2, shape._element)
    return shape


def speaker_notes(slide, text):
    tf = slide.notes_slide.notes_text_frame
    tf.text = text
    for p in tf.paragraphs:
        p._p.get_or_add_pPr().set("rtl", "1")


def slide_base(prs, tone, kicker, page):
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    t = TONES[tone]
    add_gradient(slide, t["bg1"], t["bg2"])

    add_box(slide, 0.62, 0.39, 0.34, 0.34, line=t["accent"])
    add_text(slide, 0.62, 0.38, 0.34, 0.34, "د", 12, t["accent"], True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    add_text(slide, 1.05, 0.35, 3.6, 0.28, "دار المأكولات", 11.5, t["fg"], True)
    add_text(slide, 1.05, 0.64, 3.6, 0.22, "عرض المستثمرين", 7.5, t["muted"])
    add_text(slide, 10.2, 0.41, 2.5, 0.28, kicker, 9.5, t["accent"], True)

    add_bar(slide, 0.62, 0.97, 12.1, 0.012, t["line"])
    add_bar(slide, 0.62, 6.82, 12.1, 0.012, t["line"])
    add_text(slide, 9.0, 6.9, 3.72, 0.24, "دار المأكولات © 2026", 8, t["muted"])
    add_text(slide, 0.62, 6.9, 2.0, 0.24, page, 8, t["muted"], align=PP_ALIGN.LEFT)
    return slide, t


def section_head(slide, t, eyebrow, title):
    add_text(slide, 0.62, 1.13, 12.1, 0.26, eyebrow, 9.5, t["accent"], True)
    add_text(slide, 0.62, 1.44, 12.1, 0.65, title, 27, t["fg"], True, spacing=1.0)


def card(slide, x, y, w, h, num, title, body, t, size=10.5):
    add_bar(slide, x, y, w, 0.014, t["line"])
    add_text(slide, x, y + 0.14, w, 0.22, num, 8, t["accent"], True)
    add_text(slide, x, y + 0.41, w, 0.34, title, 13, t["fg"], True)
    add_text(slide, x, y + 0.86, w, h - 0.9, body, size, t["muted"], spacing=1.25)


def metric_card(slide, x, y, w, h, value, label, t):
    add_bar(slide, x, y, w, 0.014, t["line"])
    add_text(slide, x, y + 0.18, w, 0.62, value, 26, t["accent"], True,
             PP_ALIGN.CENTER)
    add_text(slide, x + 0.12, y + 0.88, w - 0.24, h - 0.94, label, 9.5,
             t["muted"], align=PP_ALIGN.CENTER, spacing=1.3)


def note_line(slide, y, text, t):
    add_bar(slide, 0.62, y, 12.1, 0.012, t["line"])
    add_text(slide, 0.62, y + 0.14, 12.1, 0.55, text, 11, t["fg"], True)


def build():
    prs = Presentation()
    prs.slide_width = Inches(W)
    prs.slide_height = Inches(H)

    # ١ — الغلاف
    s, t = slide_base(prs, "deep", "عرض تقديمي للمستثمرين · 2026", "١ / ١٠")
    add_box(s, 0.92, 1.28, 0.7, 0.7, line=t["accent"])
    add_text(s, 0.92, 1.27, 0.7, 0.7, "د", 28, t["accent"], True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    add_text(s, 0.92, 2.25, 11.5, 0.3, "عرض تقديمي للمستثمرين · 2026", 10, t["accent"], True)
    add_text(s, 0.9, 2.62, 11.6, 1.0, "دار المأكولات", 46, t["fg"], True, spacing=1.0)
    add_bar(s, 0.94, 3.78, 0.8, 0.03, t["accent"])
    add_text(s, 0.92, 4.02, 11.4, 0.32, "وصفات · كتب · فيديوهات · مجتمع الطهاة", 13, t["accent"], True)
    add_text(s, 0.92, 4.48, 11.0, 0.9,
             "منصة طبخ عربية موثوقة تُحوّل المعرفة الغذائية إلى مجتمع حيّ، وتحمي الثقة بمركز أمن وتحقيق جنائي رقمي مدمج.",
             14, t["fg"], spacing=1.4)
    chips = ["هوية موحّدة", "عربي RTL", "ويب + جوال", "ثقة قابلة للتدقيق"]
    for i, label in enumerate(chips):
        x = 5.65 + i * 1.8
        add_box(s, x, 5.68, 1.65, 0.36, line=t["line"])
        add_text(s, x, 5.68, 1.65, 0.36, label, 8.5, t["muted"],
                 align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)
    add_text(s, 7.0, 6.9, 5.72, 0.24, "سرّي · للاستخدام التقديمي فقط",
             8, t["muted"])
    speaker_notes(s, "افتح بجملة واحدة: «نبني طبقة ثقة حول الطعام العربي». لا تبدأ بالتقنية؛ ابدأ بالمستخدم والشيف.")

    # ٢ — المشكلة
    s, t = slide_base(prs, "deepish", "المشكلة", "٢ / ١٠")
    section_head(s, t, "لماذا يجب أن يوجد هذا المنتج؟", "الوصفات كثيرة… لكن الثقة نادرة")
    data = [
        ("01", "مصدر مجهول", "وصفات منسوخة بلا توثيق\nلا يعرف المستخدم من طبخها فعلاً\nلا سجل موثوق للتعديلات"),
        ("02", "محتوى متفرق", "بين منصات ومجموعات وسوشيال ميديا\nبحث بطيء ونتائج غير مصنّفة\nلا رصيد دائم للشيف"),
        ("03", "حقوق بلا حيازة", "الشيف لا يملك أرشيفاً موثقاً\nلا بصمة رقمية للمحتوى\nلا تدقيق عند النزاع"),
    ]
    for i, (n, title, body) in enumerate(data):
        card(s, [8.94, 4.79, 0.64][i], 2.3, 3.75, 3.2, n, title, body, t)
    note_line(s, 5.75, "النتيجة: المستخدم يتردد، والشيف لا يبني رصيداً، والسوق يفتقر إلى مرجع عربي موثوق.", t)
    speaker_notes(s, "اجعل المستثمر يشعر بالمشكلة: اطلب منه أن يتذكّر آخر وصفة طبخها من الإنترنت وهل يعرف صاحبها؟ ثم اربط ذلك بنقطة الثقة.")

    # ٣ — الحل
    s, t = slide_base(prs, "deepish", "الحل", "٣ / ١٠")
    section_head(s, t, "منصة واحدة، طبقتان متكاملتان", "مجتمع طبخ حيّ + طبقة ثقة صلبة")
    card(s, 6.89, 2.3, 5.8, 3.35, "المنصة", "تجربة الطهي اليومية",
         "وصفات مُصنّفة وقابلة للبحث\nكتب وفيديوهات ومجتمع شيفات\nتقييم، متابعة، ومفضلة شخصية\nهوية موحّدة عبر الويب والجوال", t)
    card(s, 0.64, 2.3, 5.8, 3.35, "الثقة", "بنية أمنية من اليوم الأول",
         "مصادقة مشددة وMFA للأدوار الحساسة\nصلاحيات دقيقة على مستوى الصفوف\nبصمات SHA-256 وسلسلة حيازة للأدلة\nمركز SOC للمراقبة والتحقيق الجنائي الرقمي", t)
    note_line(s, 5.85, "لا نبيع وصفات فقط؛ نبيع اليقين: من قالها، ومتى، وهل تغيّرت.", t)
    speaker_notes(s, "اعرض شاشتين فقط: الرئيسية ثم لوحة التحقيق. قل: «الأمن ليس قسماً منفصلاً، هو طريقة بناء المنتج».")

    # ٤ — السوق والتوقيت
    s, t = slide_base(prs, "mid", "السوق والتوقيت", "٤ / ١٠")
    section_head(s, t, "لماذا الآن؟", "جمهور عربي يبحث يومياً عن «وصفة صحيحة»")
    for i, label in enumerate(["مستخدمون نشطون شهرياً", "شيفات مسجّلون", "وصفات موثّقة"]):
        metric_card(s, [8.94, 4.79, 0.64][i], 2.25, 3.75, 1.4, "[رقم]",
                    label + "\nحدّث من Supabase", t)
    card(s, 0.64, 3.85, 12.05, 1.55, "الرؤية", "الاتجاه الذي نستثمر فيه",
         "المحتوى الغذائي العربي ينمو، لكن الثقة والمصدر واللغة وتجربة الجوال ما زالت غير محسومة. نحن نبني المرجع الذي يجمعها في مكان واحد.", t)
    note_line(s, 5.65, "أضف حجم السوق من مصدر موثوق قبل الاجتماع؛ لا تستخدم أرقاماً تقديرية غير موثقة.", t)
    speaker_notes(s, "هذه الشريحة تحتاج بحثاً: مصدر حجم سوق المحتوى الغذائي في المنطقة، ومعدل نمو استخدام الجوال. ضع الرقم ومصدره بجانب البطاقات.")

    # ٥ — رحلة المستخدم
    s, t = slide_base(prs, "lightish", "تجربة المستخدم", "٥ / ١٠")
    section_head(s, t, "رحلة بسيطة تُبقي المستخدم", "اكتشف → جرّب → احفظ → شارك")
    add_bar(s, 1.05, 2.66, 11.3, 0.012, t["line"])
    steps = [
        ("١", "اكتشف", "بحث سريع وتصفية حسب المطبخ والوقت والمكوّنات."),
        ("٢", "جرّب", "خطوات واضحة، صور، وكتاب وفيديو يرافقان الوصفة."),
        ("٣", "احفظ", "مفضلة، تاريخ مشاهدة، ومتابعة للشيف المفضل."),
        ("٤", "شارك", "تقييم وتعليق ونسخة موثقة تحفظ حق صاحبها."),
    ]
    for i, (n, title, body) in enumerate(steps):
        col = [9.7, 6.68, 3.66, 0.64][i]
        add_circle(s, col + 1.22, 2.45, 0.44, t["panel"], t["accent"], n, t["accent"])
        add_text(s, col, 3.18, 2.9, 0.32, title, 13, t["fg"], True)
        add_text(s, col, 3.62, 2.9, 1.5, body, 10.5, t["muted"], spacing=1.3)
    note_line(s, 5.8, "كل تفاعل يغذّي التوصية، وكل وصفة تبني سجلاً موثقاً للشيف.", t)
    speaker_notes(s, "اربط الرحلة بالاحتفاظ: كلما زاد الحفظ والمتابعة، زاد عودة المستخدم. إن توفر لديك معدل الاحتفاظ ضعه هنا.")

    # ٦ — الميزة التنافسية
    s, t = slide_base(prs, "light", "الميزة التنافسية", "٦ / ١٠")
    section_head(s, t, "الأمن كـ«خندق» تنافسي", "مركز عمليات وتحقيق جنائي رقمي داخل المنصة")
    data = [
        ("مراقبة", "رؤية لحظية", "أحداث أمنية وتنبيهات تُعرض للمخولين فقط حسب الصلاحية."),
        ("تحريز", "أدلة ببصمة", "SHA-256 وسجل حيازة يوثّق من لمس الدليل ومتى."),
        ("عزل", "أقل صلاحية", "MFA وRLS وسياسات منفصلة لكل عملية حساسة."),
        ("استجابة", "أثر حقيقي", "حظر جلسات وحسابات وتسجيل تدقيق كامل عند الحادث."),
    ]
    for i, (n, title, body) in enumerate(data):
        card(s, [9.94, 6.84, 3.74, 0.64][i], 2.3, 2.75, 3.25, n, title, body, t, 10)
    note_line(s, 5.85, "نقول «ضوابط قابلة للتدقيق»، ولا نقول «حماية مطلقة». الصدق هنا جزء من الثقة.", t)
    speaker_notes(s, "هذه الشريحة للمستثمر التقني أو الجاد. إن كان المستثمر غير تقني، قل جملة واحدة: «منصتنا لا تُخترق بسهولة لأنها صُممت للتحقيق قبل أن تُصمَّم للعرض».")

    # ٧ — نموذج العمل
    s, t = slide_base(prs, "lightish", "نموذج العمل", "٧ / ١٠")
    section_head(s, t, "أربعة مسارات إيراد", "المجتمع يجلب الجمهور… والثقة تجلب العقود")
    data = [
        ("B2C", "اشتراك الشيفات", "أدوات نشر، أرشيف موثق، وإحصاءات للشيف المحترف."),
        ("B2B", "محتوى برعاية", "حملات وصفات مع علامات تجارية مرتبطة بالمطبخ."),
        ("Marketplace", "مكوّنات وأدوات", "ربط الوصفة بشراء المكوّنات وأدوات الطبخ."),
        ("Licensing", "ترخيص الأمن", "مركز التحقيق للجهات التي تحتاج تدقيقاً رقمياً."),
    ]
    for i, (n, title, body) in enumerate(data):
        card(s, [9.94, 6.84, 3.74, 0.64][i], 2.3, 2.75, 3.25, n, title, body, t, 10)
    note_line(s, 5.85, "الترتيب المقترح: مجتمع أولاً، ثم اشتراكات، ثم رعاية، ثم ترخيص الأمن.", t)
    speaker_notes(s, "لا تعطِ أرقام إيرادات متوقعة قبل بيانات حقيقية. اشرح المنطق: الثقة ترفع التحويل، والتحويل يرفع الإيراد.")

    # ٨ — الإنجازات
    s, t = slide_base(prs, "mid", "الإنجازات", "٨ / ١٠")
    section_head(s, t, "ما أنجزناه فعلياً", "منصة مبنية… لا فكرة على الورق")
    vals = [
        ("١٥", "قسماً في مركز العمليات الأمني"),
        ("٧", "دوال طرفية للتحقق والاستجابة"),
        ("١٨/١٨", "اختبار RLS سلبي ناجح محلياً"),
        ("٢٥/٢٥", "اختبار Flutter ناجح"),
        ("[—]", "أضف مستخدمين حقيقيين"),
        ("[—]", "أضف شيفات حقيقيين"),
    ]
    for i, (v, label) in enumerate(vals):
        row, col = divmod(i, 3)
        metric_card(s, [8.94, 4.79, 0.64][col], 2.3 + row * 1.55, 3.75, 1.4, v, label, t)
    note_line(s, 5.65, "إن سُئلت عن النشر الحي: قل بوضوح «البناء والاختبارات مكتملة، والنشر على Supabase بانتظار بيانات الوصول».", t)
    speaker_notes(s, "هذه أقوى شريحة لك: أنت لا تطلب تمويلاً لتبني الفكرة، بل لتوسيع منتج قائم. حدّث الخانتين الفارغتين بأرقام حقيقية قبل الاجتماع.")

    # ٩ — المنافسة
    s, t = slide_base(prs, "deepish", "المنافسة", "٩ / ١٠")
    section_head(s, t, "لماذا لا تكفي المنصات العامة؟", "نحن لا ننافس على الوصفة… ننافس على الثقة")
    cols = [(9.99, 3.0), (6.24, 3.6), (0.64, 5.45)]
    headers = ["البُعد", "المنصات العامة", "دار المأكولات"]
    for (x, w), htxt in zip(cols, headers):
        add_text(s, x, 2.28, w, 0.3, htxt, 10.5, t["accent"], True)
    add_bar(s, 0.64, 2.66, 12.05, 0.014, t["line"])
    rows = [
        ("مصدر الوصفة", "غالباً غير موثق", "شيف معروف + سجل محفوظ"),
        ("اللغة والتجربة", "عامّة أو مترجمة", "عربية RTL مصممة أولاً"),
        ("رصيد الشيف", "داخل منصة خارجية", "أرشيف وبصمة رقمية دائمة"),
        ("الأمان والتدقيق", "غير مرئي للمستخدم", "صلاحيات مشددة وسجل حيازة"),
        ("الهوية", "متعددة ومشتتة", "دار المأكولات موحّدة"),
    ]
    for i, row in enumerate(rows):
        y = 2.78 + i * 0.54
        for (x, w), txt in zip(cols, row):
            add_text(s, x, y, w, 0.4, txt, 9.8,
                     t["fg"] if x < 1 else t["muted"], x < 1)
        add_bar(s, 0.64, y + 0.47, 12.05, 0.008, t["line"])
    note_line(s, 5.7, "الرسالة: أي منصة تستطيع نشر وصفة؛ قلة تستطيع إثبات مصدرها وحمايتها.", t)
    speaker_notes(s, "لا تذكر أسماء منافسين بالتفصيل إلا إن سُئلت. اذكر الفئة فقط: مواقع الوصفات العامة ومجموعات السوشيال ميديا.")

    # ١٠ — الطلب
    s, t = slide_base(prs, "deep", "الطلب", "١٠ / ١٠")
    section_head(s, t, "ما نطلبه وما سننجزه", "ندعوك لتكون جزءاً من طبقة الثقة")
    add_box(s, 6.75, 2.25, 5.94, 3.85, fill=t["panel"], line=t["line"])
    add_text(s, 7.05, 2.6, 5.3, 0.3, "التمويل المطلوب", 9.5, t["accent"], True)
    add_text(s, 7.05, 3.05, 5.3, 0.8, "[المبلغ]", 34, t["accent"], True)
    add_text(s, 7.05, 4.0, 5.3, 1.5,
             "مقابل [النسبة] لمدة ١٢ شهراً. يُستخدم لتوسيع المحتوى، جذب الشيفات، وتحويل البنية الأمنية إلى ميزة منتج.",
             10.5, t["muted"], spacing=1.35)
    minis = [
        ("خلال ٦ أشهر", "إطلاق النسخة الحية، تفعيل MFA لكل الأدوار الحساسة، و[عدد] وصفة موثقة."),
        ("خلال ١٢ شهراً", "وصول إلى [عدد] مستخدم و[عدد] شيف، وتوقيع أول عقد ترخيص للمركز الأمني."),
        ("مقياس النجاح", "الاحتفاظ، عدد الوصفات الموثقة، ومعدل عودة الشيفات للنشر."),
    ]
    for i, (title, body) in enumerate(minis):
        y = 2.3 + i * 1.28
        add_bar(s, 0.64, y, 5.8, 0.014, t["line"])
        add_text(s, 0.64, y + 0.14, 5.8, 0.3, title, 12, t["fg"], True)
        add_text(s, 0.64, y + 0.52, 5.8, 0.7, body, 9.5, t["muted"], spacing=1.25)
    note_line(s, 6.28, "اجعل الرقم واضحاً: المبلغ + النسبة + مدة الاستخدام + ثلاثة مؤشرات قابلة للقياس.", t)
    speaker_notes(s, "اختم بسؤال مباشر: «هل ترغب أن نرسل لك نسخة من الهجرة الأمنية وعرضاً تجريبياً حياً خلال أسبوع؟» ولا تنه بـ«شكراً» فقط.")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    prs.save(OUT)
    print(f"OK: {OUT} | slides={len(prs.slides)} | bytes={OUT.stat().st_size}")


if __name__ == "__main__":
    build()
