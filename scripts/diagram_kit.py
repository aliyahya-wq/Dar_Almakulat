# -*- coding: utf-8 -*-
"""أدوات رسم المخططات الهندسية في PowerPoint."""
import math
from pathlib import Path

from PIL import ImageFont
from pptx import Presentation
from pptx.dml.color import RGBColor
from pptx.enum.shapes import MSO_CONNECTOR, MSO_SHAPE
from pptx.enum.text import MSO_ANCHOR, PP_ALIGN
from pptx.oxml.ns import qn
from pptx.oxml.xmlchemy import OxmlElement
from pptx.util import Inches, Pt

SW, SH = 13.333, 9.43
FONT = "Arial"
FONT_REG = "C:/Windows/Fonts/arial.ttf"
FONT_BOLD = "C:/Windows/Fonts/arialbd.ttf"

NAVY = "1F3864"
BLUE = "2E5C8A"
TEAL = "1F6F7A"
GOLD = "B08D3F"
INK = "1F2937"
MUTED = "5B6B7C"
LINE = "B7C6D8"
LIGHT = "EEF3F8"
PALE = "F7F9FC"
WHITE = "FFFFFF"
RED = "9B2C2C"
GREEN = "2F6B4F"
SLATE = "4A5A6A"

_FONT_CACHE = {}
_WARNINGS = []


def rgb(value):
    return RGBColor.from_string(value)


def _font(size_pt, bold=False):
    key = (round(size_pt * 2) / 2, bold)
    if key not in _FONT_CACHE:
        _FONT_CACHE[key] = ImageFont.truetype(
            FONT_BOLD if bold else FONT_REG, max(8, int(round(size_pt * 96 / 72)))
        )
    return _FONT_CACHE[key]


def fit_size(text, width_in, height_in, max_size, bold=False, min_size=7.0):
    """أقصى حجم خط لا يتجاوز أبعاد الصندوق (تقدير متحفظ)."""
    size = max_size
    while size >= min_size:
        font = _font(size, bold)
        lines = str(text).split("\n")
        widest = max(font.getlength(line) for line in lines) / 96.0
        height = len(lines) * size * 1.28 / 72.0
        if widest <= width_in * 0.94 and height <= height_in * 0.92:
            return size
        size -= 0.5
    _WARNINGS.append((round(width_in, 2), round(height_in, 2), max_size, str(text)[:45]))
    return min_size


def set_run(run, size, color, bold=False, font=FONT):
    run.font.name = font
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.color.rgb = rgb(color)
    rPr = run._r.get_or_add_rPr()
    rPr.set("lang", "en-US")
    cs = rPr.find(qn("a:cs"))
    if cs is None:
        cs = OxmlElement("a:cs")
        rPr.append(cs)
    cs.set("typeface", font)


def add_text(slide, x, y, w, h, text, size=12, color=INK, bold=False,
             align=PP_ALIGN.RIGHT, anchor=MSO_ANCHOR.TOP, rtl=True,
             fit=False, spacing=1.0, font=FONT):
    if fit:
        size = fit_size(text, w, h, size, bold)
    box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = box.text_frame
    tf.clear()
    tf.word_wrap = True
    tf.margin_left = tf.margin_right = Inches(0.03)
    tf.margin_top = tf.margin_bottom = Inches(0.01)
    tf.vertical_anchor = anchor
    for i, line in enumerate(str(text).split("\n")):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.alignment = align
        p.line_spacing = spacing
        pPr = p._p.get_or_add_pPr()
        pPr.set("rtl", "1" if rtl else "0")
        run = p.add_run()
        run.text = line
        set_run(run, size, color, bold, font)
    return box


def add_box(slide, x, y, w, h, fill=WHITE, line=LINE, line_w=1.0,
            rounded=False, dash=None):
    shape_type = MSO_SHAPE.ROUNDED_RECTANGLE if rounded else MSO_SHAPE.RECTANGLE
    shape = slide.shapes.add_shape(shape_type, Inches(x), Inches(y), Inches(w), Inches(h))
    if rounded:
        try:
            shape.adjustments[0] = 0.08
        except Exception:
            pass
    if fill:
        shape.fill.solid()
        shape.fill.fore_color.rgb = rgb(fill)
    else:
        shape.fill.background()
    if line:
        shape.line.color.rgb = rgb(line)
        shape.line.width = Pt(line_w)
        if dash:
            shape.line.dash_style = dash
    else:
        shape.line.fill.background()
    shape.shadow.inherit = False
    return shape


def add_rect_line(slide, x, y, w, h, color=LINE, width=1.0):
    shape = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(x), Inches(y), Inches(w), Inches(h))
    shape.fill.solid()
    shape.fill.fore_color.rgb = rgb(color)
    shape.line.fill.background()
    shape.shadow.inherit = False
    return shape


def _add_arrowhead(conn, both=False):
    ln = conn.line._get_or_add_ln()
    if both:
        head = OxmlElement("a:headEnd")
        head.set("type", "triangle")
        head.set("w", "med")
        head.set("len", "med")
        ln.append(head)
    tail = OxmlElement("a:tailEnd")
    tail.set("type", "triangle")
    tail.set("w", "med")
    tail.set("len", "med")
    ln.append(tail)


def add_line(slide, x1, y1, x2, y2, color=LINE, width=1.25, dash=None,
             arrow=False, both=False):
    conn = slide.shapes.add_connector(
        MSO_CONNECTOR.STRAIGHT, Inches(x1), Inches(y1), Inches(x2), Inches(y2)
    )
    conn.line.color.rgb = rgb(color)
    conn.line.width = Pt(width)
    if dash:
        conn.line.dash_style = dash
    if arrow:
        _add_arrowhead(conn, both)
    return conn


def add_elbow(slide, x1, y1, x2, y2, color=LINE, width=1.25, arrow=True):
    conn = slide.shapes.add_connector(
        MSO_CONNECTOR.ELBOW, Inches(x1), Inches(y1), Inches(x2), Inches(y2)
    )
    conn.line.color.rgb = rgb(color)
    conn.line.width = Pt(width)
    if arrow:
        _add_arrowhead(conn)
    return conn


def add_actor(slide, cx, cy, label, color=NAVY, scale=1.0):
    head = 0.24 * scale
    shape = slide.shapes.add_shape(
        MSO_SHAPE.OVAL, Inches(cx - head / 2), Inches(cy - 0.52 * scale),
        Inches(head), Inches(head)
    )
    shape.fill.solid()
    shape.fill.fore_color.rgb = rgb(color)
    shape.line.fill.background()
    shape.shadow.inherit = False
    add_line(slide, cx, cy - 0.28 * scale, cx, cy + 0.18 * scale, color, 2.0 * scale)
    add_line(slide, cx - 0.24 * scale, cy - 0.10 * scale,
             cx + 0.24 * scale, cy - 0.10 * scale, color, 2.0 * scale)
    add_line(slide, cx, cy + 0.18 * scale, cx - 0.20 * scale, cy + 0.52 * scale,
             color, 2.0 * scale)
    add_line(slide, cx, cy + 0.18 * scale, cx + 0.20 * scale, cy + 0.52 * scale,
             color, 2.0 * scale)
    add_text(slide, cx - 0.8, cy + 0.58 * scale, 1.6, 0.28, label, 10.5,
             color, True, PP_ALIGN.CENTER, MSO_ANCHOR.TOP)


def add_entity(slide, x, y, w, title, attrs, color=NAVY, row_h=0.30,
               header_h=0.42, attr_size=11.5, title_size=13.5):
    h = header_h + row_h * len(attrs)
    add_box(slide, x, y, w, h, WHITE, color, 1.0)
    add_box(slide, x, y, w, header_h, color, color, 0.5)
    add_text(slide, x + 0.08, y, w - 0.16, header_h, title, title_size,
             WHITE, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    for i, attr in enumerate(attrs):
        ry = y + header_h + i * row_h
        if i % 2 == 1:
            add_box(slide, x + 0.01, ry, w - 0.02, row_h, PALE, None, 0)
        name, key = attr
        add_text(slide, x + 0.08, ry, w - 0.55, row_h, name, attr_size,
                 INK, key in ("PK",), PP_ALIGN.LEFT, MSO_ANCHOR.MIDDLE, False, True)
        if key:
            add_text(slide, x + w - 0.48, ry, 0.40, row_h, key, attr_size - 1.5,
                     GOLD, True, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, False)
    return (x, y, w, h)


def add_process(slide, x, y, w, h, number, title, color=BLUE,
                fill=LIGHT, title_size=12.5, num_size=8.5):
    add_box(slide, x, y, w, h, fill, color, 1.2, rounded=True)
    add_text(slide, x + 0.08, y + 0.04, 0.6, 0.22, number, num_size,
             GOLD, True, PP_ALIGN.LEFT, MSO_ANCHOR.TOP, False)
    add_text(slide, x + 0.10, y + 0.22, w - 0.20, h - 0.26, title, title_size,
             NAVY, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)
    return (x, y, w, h)


def add_store(slide, x, y, w, h, number, label, color=TEAL):
    add_box(slide, x, y, w, h, WHITE, None, 0)
    add_rect_line(slide, x, y, w, 0.02, color)
    add_rect_line(slide, x, y + h - 0.02, w, 0.02, color)
    add_text(slide, x + 0.06, y, 0.42, h, number, 7.5, GOLD, True,
             PP_ALIGN.LEFT, MSO_ANCHOR.MIDDLE, False)
    add_text(slide, x + 0.40, y, w - 0.45, h, label, 9.2, INK, False,
             PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)
    return (x, y, w, h)


def add_title(slide, title, subtitle, page, total):
    add_rect_line(slide, 0, 0, SW, 0.09, NAVY)
    add_text(slide, 0.50, 0.24, 12.10, 0.50, title, 23, NAVY, True,
             PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)
    add_text(slide, 0.50, 0.76, 12.10, 0.30, subtitle, 10.6, MUTED, False,
             PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)
    add_rect_line(slide, 0.50, 1.16, 12.33, 0.015, LINE)
    add_rect_line(slide, 0.50, 9.10, 12.33, 0.012, LINE)
    add_text(slide, 0.50, 9.16, 12.33, 0.20,
             "معاً أكلنا أحلى — مخططات النظام الهندسية   ·   وثيقة مشروع التخرج 2026",
             7.6, MUTED, False, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)


def add_legend(slide, items, x, y, w=None, title="المفتاح", gap=2.15):
    """items: [(color, label)] — x هو الحد الأيمن للمفتاح."""
    cx = x - 0.15
    for color, label in items:
        add_rect_line(slide, cx - 0.22, y + 0.10, 0.18, 0.06, color)
        add_text(slide, cx - 1.80, y, 1.53, 0.25, label, 8.0, INK, False,
                 PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)
        cx -= gap
    add_text(slide, cx - 0.95, y, 0.95, 0.25, title, 8.5, MUTED, True,
             PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)


def add_flow_label(slide, x, y, text, color=MUTED, size=8.0, w=1.55):
    add_text(slide, x - w / 2, y, w, 0.26, text, size, color, False,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)


def new_deck():
    prs = Presentation()
    prs.slide_width = Inches(SW)
    prs.slide_height = Inches(SH)
    return prs


def new_slide(prs, title, subtitle, page, total):
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    slide.background.fill.solid()
    slide.background.fill.fore_color.rgb = rgb(WHITE)
    add_title(slide, title, subtitle, page, total)
    return slide


def warnings():
    return list(_WARNINGS)
