# -*- coding: utf-8 -*-
"""مخططات النظام الهندسية — بناء شرائح PowerPoint بإخراج عالي الدقة."""
import math
import sys

sys.stdout.reconfigure(encoding="utf-8")

from pathlib import Path

from pptx.enum.dml import MSO_LINE_DASH_STYLE as DASH
from pptx.enum.shapes import MSO_SHAPE
from pptx.enum.text import MSO_ANCHOR, PP_ALIGN

from diagram_kit import (
    add_box, add_entity, add_flow_label, add_legend, add_line, add_rect_line,
    add_store, add_text, new_deck, add_process, warnings,
    NAVY, BLUE, TEAL, GOLD, INK, MUTED, LINE, LIGHT, PALE, WHITE, RED,
    GREEN, SLATE,
)

OUT = Path(__file__).resolve().parent.parent / "docs" / "diagrams" / "system_diagrams.pptx"
TOTAL = 15

PALE2 = "F4F7FA"
SOFT = "E9EFF6"


def g(b):
    if hasattr(b, "left"):
        return (b.left / 914400.0, b.top / 914400.0,
                b.width / 914400.0, b.height / 914400.0)
    return b


def right(b):
    x, y, w, h = g(b)
    return (x + w, y + h / 2)


def left(b):
    x, y, w, h = g(b)
    return (x, y + h / 2)


def top(b):
    x, y, w, h = g(b)
    return (x + w / 2, y)


def bottom(b):
    x, y, w, h = g(b)
    return (x + w / 2, y + h)


def route(s, pts, color=BLUE, width=1.2, dash=None, arrow=True, start=False):
    for i in range(len(pts) - 1):
        last = i == len(pts) - 2
        add_line(s, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1],
                 color, width, dash, arrow and last, start and i == 0)


def label_at(s, p, text, dx=0.0, dy=-0.16, color=MUTED, size=9.0, w=0.9):
    add_text(s, p[0] - w / 2 + dx, p[1] + dy, w, 0.24, text, size, color, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False)


def link(s, a, b, pts=None, color=BLUE, one="1", many="N", width=1.2,
         dash=None, show=True):
    if pts is None:
        pts = [a, b]
    route(s, pts, color, width, dash)
    if show:
        p0, p1 = pts[0], pts[1]
        q0, q1 = pts[-2], pts[-1]
        # الموضع قريب من بداية الخط ونهايته
        s0 = (p0[0] + (p1[0] - p0[0]) * 0.24, p0[1] + (p1[1] - p0[1]) * 0.24)
        s1 = (q1[0] + (q0[0] - q1[0]) * 0.24, q1[1] + (q0[1] - q1[1]) * 0.24)
        d01 = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
        dl = math.hypot(q1[0] - q0[0], q1[1] - q0[1])
        label_at(s, s0, one, dx=-0.24 if d01 < 1.4 else 0.0, dy=-0.20, size=9.5)
        label_at(s, s1, many, dx=0.24 if dl < 1.4 else 0.0, dy=-0.20, size=9.5)


def card(s, x, y, w, ar, en, rows, color, row_h=0.30, attr=11.8):
    header = 0.50
    h = header + row_h * len(rows)
    add_box(s, x, y, w, h, WHITE, color, 1.1)
    add_box(s, x, y, w, header, color, color, 0.5)
    add_text(s, x + 0.06, y + 0.03, w - 0.12, 0.27, ar, 12.6, WHITE, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    add_text(s, x + 0.06, y + 0.28, w - 0.12, 0.19, en, 8.4, "D8E2EC", False,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False)
    for i, (name, key) in enumerate(rows):
        ry = y + header + i * row_h
        if i % 2 == 1:
            add_box(s, x + 0.01, ry, w - 0.02, row_h, PALE2, None, 0)
        add_text(s, x + 0.08, ry, w - 0.55, row_h, name, attr, INK,
                 key == "PK", PP_ALIGN.LEFT, MSO_ANCHOR.MIDDLE, False)
        if key:
            add_text(s, x + w - 0.46, ry, 0.38, row_h, key, attr - 1.6, GOLD,
                     True, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, False)
    return (x, y, w, h)


def store(s, x, y, w, h, num, name, sub=None, color=TEAL):
    add_box(s, x, y, w, h, WHITE, color, 1.1)
    add_rect_line(s, x + 0.10, y + 0.01, w - 0.20, 0.045, color)
    add_rect_line(s, x + 0.10, y + h - 0.055, w - 0.20, 0.045, color)
    add_text(s, x + 0.14, y + 0.05, 0.60, h - 0.10, num, 8.4, GOLD, True,
             PP_ALIGN.LEFT, MSO_ANCHOR.MIDDLE, False)
    if sub:
        add_text(s, x + 0.62, y + 0.06, w - 0.74, h * 0.52, name, 10.0, INK,
                 True, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)
        add_text(s, x + 0.62, y + h * 0.50, w - 0.74, h * 0.43, sub, 8.2,
                 MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)
    else:
        add_text(s, x + 0.62, y + 0.04, w - 0.74, h - 0.08, name, 9.4, INK,
                 False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)
    return (x, y, w, h)


def proc(s, x, y, w, h, num, title, color=BLUE, desc=None, tsize=12.0):
    add_box(s, x, y, w, h, PALE, color, 1.2, rounded=True)
    add_text(s, x + 0.10, y + 0.05, 0.70, 0.24, num, 8.6, GOLD, True,
             PP_ALIGN.LEFT, MSO_ANCHOR.MIDDLE, False)
    if desc:
        add_text(s, x + 0.08, y + 0.24, w - 0.16, 0.34, title, tsize, NAVY, True,
                 PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)
        add_text(s, x + 0.10, y + 0.58, w - 0.20, h - 0.62, desc, 8.9, MUTED,
                 False, PP_ALIGN.CENTER, MSO_ANCHOR.TOP, True, True)
    else:
        add_text(s, x + 0.08, y + 0.20, w - 0.16, h - 0.24, title, tsize, NAVY,
                 True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)
    return (x, y, w, h)


def actor(s, cx, cy, name, color=NAVY, scale=1.0, label_dy=None):
    r = 0.15 * scale
    head = s.shapes.add_shape(MSO_SHAPE.OVAL, int((cx - r) * 914400),
                              int((cy - 0.62 * scale) * 914400),
                              int(2 * r * 914400), int(2 * r * 914400))
    head.fill.solid(); head.fill.fore_color.rgb = __import__("pptx").dml.color.RGBColor.from_string(color)
    head.line.fill.background(); head.shadow.inherit = False
    body_top = cy - 0.42 * scale
    body_bot = cy + 0.02 * scale
    add_line(s, cx, body_top, cx, body_bot, color, 2.1 * scale)
    add_line(s, cx - 0.20 * scale, body_top + 0.13 * scale,
             cx + 0.20 * scale, body_top + 0.13 * scale, color, 2.1 * scale)
    add_line(s, cx, body_bot, cx - 0.18 * scale, cy + 0.44 * scale, color, 2.1 * scale)
    add_line(s, cx, body_bot, cx + 0.18 * scale, cy + 0.44 * scale, color, 2.1 * scale)
    dy = label_dy if label_dy is not None else 0.50 * scale
    add_text(s, cx - 0.95, cy + dy, 1.90, 0.26, name, 10.4, color, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.TOP, True)


# ---------------------------------------------------------------- 1..4 ERD
def erd_main(prs, page):
    s = new_deck_slide(prs, "مخطط الكيانات والعلاقات — النطاق الوظيفي · ERD",
                       "المستخدمون والوصفات والتصنيفات والفيديوهات والتفاعل والزيارات", page)
    cat = card(s, 0.40, 1.22, 2.65, "التصنيفات", "categories",
               [("id", "PK"), ("name", ""), ("isActive", "")], BLUE)
    rep = card(s, 0.40, 3.32, 2.65, "البلاغات", "reports",
               [("id", "PK"), ("reporterId", "FK"), ("targetType", ""),
                ("reason", ""), ("status", "")], SLATE)
    com = card(s, 0.40, 5.95, 2.65, "التعليقات", "comments",
               [("id", "PK"), ("recipeId", "FK"), ("userId", "FK"),
                ("text", ""), ("createdAt", "")], TEAL)
    prof = card(s, 4.30, 1.05, 3.35, "المستخدمون", "profiles",
                [("id", "PK"), ("name / email", ""), ("role", ""),
                 ("isBanned", ""), ("favoriteRecipeIds", ""),
                 ("followersIds", "")], NAVY)
    rec = card(s, 4.30, 3.85, 3.35, "الوصفات", "recipes",
               [("id", "PK"), ("chefId", "FK"), ("categoryId", "FK"),
                ("price / currency", ""), ("isForSale / isApproved", ""),
                ("cookingTime / difficulty", "")], NAVY)
    rat = card(s, 4.30, 6.65, 3.35, "التقييمات", "ratings",
               [("id", "PK"), ("recipeId", "FK"), ("userId", "FK"),
                ("taste / ease / presentation", "")], TEAL)
    vid = card(s, 8.75, 1.05, 3.35, "فيديوهات الطبخ", "cooking_videos",
               [("id", "PK"), ("chefId", "FK"), ("title", ""),
                ("sourceType / provider", ""), ("videoUrl", ""),
                ("views", "")], TEAL)
    vis = card(s, 8.75, 6.65, 3.35, "الزيارات", "visits",
               [("id", "PK"), ("recipeId", "FK"), ("userId", "FK"),
                ("createdAt", "")], TEAL)

    link(s, bottom(prof), top(rec), color=NAVY, width=1.3)
    link(s, right(cat), left(rec), [(3.05, 1.93), (4.30, 4.25)], BLUE)
    link(s, right(prof), left(vid), [(7.65, 2.18), (8.75, 2.18)], TEAL)
    link(s, left(rec), right(com),
         [(4.30, 5.45), (3.62, 5.45), (3.62, 6.42), (3.05, 6.42)], TEAL)
    link(s, bottom(rec), top(rat), color=TEAL)
    link(s, right(rec), left(vis),
         [(7.65, 5.45), (8.22, 5.45), (8.22, 7.22), (8.75, 7.22)], TEAL)

    add_text(s, 0.40, 8.42, 12.4, 0.26,
             "مفاتيح خارجية فعلية في قاعدة البيانات؛ أما علاقات userId في التعليقات والتقييمات والزيارات "
             "والبلاغات فموثقة منطقياً في جدول العلاقات (جدول 15).",
             8.7, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)


def erd_admin(prs, page):
    s = new_deck_slide(prs, "مخطط الكيانات والعلاقات — المستخدمون والإدارة · ERD",
                       "الحسابات والمحادثات والإشعارات وسجل النشاط وإصدارات التطبيق", page)
    chat = card(s, 0.35, 1.10, 2.75, "طلبات المحادثة", "chat_requests",
                [("id", "PK"), ("senderId", "FK"), ("receiverId", "FK"),
                 ("status", ""), ("createdAt", "")], BLUE)
    prof = card(s, 3.55, 1.05, 3.05, "المستخدمون", "profiles",
                [("id", "PK"), ("name / email", ""), ("role", ""),
                 ("isBanned / isVerified", ""), ("followersIds", ""),
                 ("followingChefIds", "")], NAVY)
    noti = card(s, 7.15, 1.10, 2.50, "الإشعارات", "notifications",
                [("id", "PK"), ("userId", "FK"), ("title / body", ""),
                 ("isRead", "")], SLATE)
    rel = card(s, 10.15, 1.10, 2.75, "إصدارات التطبيق", "app_releases",
               [("id", "PK"), ("version", ""), ("platform", ""),
                ("downloadUrl", "")], GOLD)
    msg = card(s, 0.35, 5.20, 2.75, "الرسائل", "messages",
               [("id", "PK"), ("requestId", "FK"), ("senderId", "FK"),
                ("text", ""), ("createdAt", "")], BLUE)
    act = card(s, 3.55, 5.20, 3.05, "سجل النشاط", "activity_logs",
               [("id", "PK"), ("userId", "FK"), ("action", ""),
                ("details", ""), ("createdAt", "")], SLATE)
    dev = card(s, 7.15, 5.20, 2.50, "أجهزة الدخول", "onboarding_devices",
               [("id", "PK"), ("deviceId", ""), ("createdAt", "")], TEAL)
    dwn = card(s, 10.15, 5.20, 2.75, "التنزيلات", "app_downloads",
               [("id", "PK"), ("releaseId", "FK"), ("deviceId", ""),
                ("createdAt", "")], GOLD)

    link(s, bottom(chat), top(msg), color=BLUE)
    link(s, bottom(prof), top(act), color=SLATE)
    link(s, bottom(rel), top(dwn), color=GOLD)
    link(s, right(prof), left(noti), [(6.60, 2.05), (7.15, 2.05)], SLATE)
    link(s, left(prof), right(chat), [(3.10, 2.30), (3.55, 2.30)], BLUE, show=True)

    add_text(s, 0.35, 7.85, 12.4, 0.26,
             "onboarding_devices يسجّل الجهاز/الجلسة لأغراض التتبع، وapp_downloads يرتبط بالإصدار؛ "
             "ولا تُخزَّن بيانات حساسة في سجل النشاط.",
             8.7, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)


def erd_security(prs, page):
    s = new_deck_slide(prs, "مخطط الكيانات والعلاقات — الأمان والاستجابة · ERD",
                       "قواعد الكشف والأحداث والتنبيهات والحوادث والإجراءات وتسليم التنبيهات", page)
    rul = card(s, 0.35, 1.10, 2.75, "قواعد الأمان", "security_rules",
               [("id", "PK"), ("rule_name", ""), ("category", ""),
                ("severity", ""), ("threshold_count", ""), ("is_enabled", "")], RED)
    ev = card(s, 3.55, 1.10, 3.05, "الأحداث الأمنية", "security_events",
              [("id", "PK"), ("event_type", ""), ("severity", ""),
               ("source_ip", ""), ("actor_user_id", ""), ("action_taken", "")], RED)
    al = card(s, 7.05, 1.10, 2.75, "التنبيهات", "security_alerts",
              [("id", "PK"), ("event_id", "FK"), ("threat_type", ""),
               ("severity / status", ""), ("resolved_by_id", "")], RED)
    dv = card(s, 10.20, 1.10, 2.70, "تسليم التنبيهات", "notification_delivery",
              [("id", "PK"), ("alert_id", "FK"), ("channel", ""),
               ("http_status", ""), ("attempt_count", "")], SLATE)
    inc = card(s, 7.05, 5.10, 2.75, "الحوادث الأمنية", "security_incidents",
               [("id", "PK"), ("incident_number", ""), ("status", ""),
                ("severity / priority", ""), ("assigned_investigator_id", "")], RED)
    act = card(s, 10.20, 5.10, 2.70, "إجراءات الاستجابة", "security_actions",
               [("id", "PK"), ("incident_id", "FK"), ("action_type", ""),
                ("status", ""), ("executed_by_id", "")], RED)

    link(s, right(rul), left(ev), [(3.10, 1.90), (3.55, 1.90)], RED)
    link(s, right(ev), left(al), [(6.60, 1.90), (7.05, 1.90)], RED)
    link(s, right(al), left(dv), [(9.80, 2.05), (10.20, 2.05)], SLATE)
    link(s, bottom(al), top(inc), color=RED, width=1.3)
    link(s, right(inc), left(act), [(9.80, 5.75), (10.20, 5.75)], RED)

    add_text(s, 0.35, 7.85, 12.4, 0.26,
             "قاعدة البيانات تمنع حذف الحدث المرتبط بتنبیه (on delete restrict)، وتُسجَّل كل إجراءات "
             "الاستجابة في security_actions مع هوية المنفّذ.",
             8.7, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)


def erd_forensic(prs, page):
    s = new_deck_slide(prs, "مخطط الكيانات والعلاقات — التحقيق الجنائي الرقمي · ERD",
                       "القضايا والأدلة الرقمية وسجل الوصول وسجل تدقيق المحقق", page)
    cas = card(s, 0.40, 2.35, 3.35, "قضايا التحقيق", "investigation_cases",
               [("id", "PK"), ("case_number", ""), ("lead_investigator_id", ""),
                ("linked_incident_ids", ""), ("status", "")], NAVY)
    evd = card(s, 4.25, 2.20, 4.20, "الأدلة الرقمية", "digital_evidence",
               [("id", "PK"), ("case_id", "FK"), ("evidence_number", ""),
                ("sha256_hash", ""), ("collected_by_id", ""), ("status", "")], TEAL)
    acc = card(s, 9.15, 2.35, 3.75, "سجل الوصول للأدلة", "evidence_access_log",
               [("id", "PK"), ("evidence_id", "FK"), ("investigator_id", ""),
                ("action / reason", ""), ("occurred_at", "")], TEAL)
    aud = card(s, 0.40, 5.55, 3.35, "سجل التدقيق", "investigator_audit_logs",
               [("id", "PK"), ("investigator_id", ""), ("action", ""),
                ("resource_type / id", ""), ("occurred_at", "")], NAVY)
    prof = card(s, 9.15, 5.45, 3.75, "المحقق", "profiles",
                [("id", "PK"), ("name / email", ""), ("role", ""),
                 ("isBanned", "")], NAVY)

    # القضية ← الأدلة ← سجل الوصول
    add_line(s, 3.75, 3.35, 4.25, 3.35, NAVY, 1.2, None, True)
    add_text(s, 3.66, 3.06, 0.68, 0.24, "1:N", 8.6, MUTED, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False)
    add_line(s, 8.45, 3.35, 9.15, 3.35, TEAL, 1.2, None, True)
    add_text(s, 8.46, 3.06, 0.68, 0.24, "1:N", 8.6, MUTED, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False)

    # المحقق ← سجل التدقيق (علاقة مباشرة أسفل اللوحة)
    add_line(s, 9.15, 6.45, 3.75, 6.45, NAVY, 1.2, None, True)
    add_text(s, 8.92, 6.17, 0.30, 0.24, "1", 8.8, MUTED, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False)
    add_text(s, 3.92, 6.17, 0.30, 0.24, "N", 8.8, MUTED, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False)

    # المحقق ← سجل الوصول (investigator_id)
    add_line(s, 11.05, 5.45, 11.05, 4.35, TEAL, 1.2, None, True)
    add_text(s, 11.18, 4.95, 0.30, 0.24, "1", 8.8, MUTED, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False)
    add_text(s, 11.18, 4.55, 0.30, 0.24, "N", 8.8, MUTED, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False)

    add_text(s, 0.40, 8.52, 12.50, 0.40,
             "كل دليل يُخزَّن مع بصمة SHA-256، وكل وصول إلى الدليل يُسجَّل في evidence_access_log "
             "مع السبب وهوية المحقق؛ وسجل التدقيق يرصد عمليات المحقق نفسها.",
             8.7, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)


# ---------------------------------------------------------------- DFD
def dfd0(prs, page):
    s = new_deck_slide(prs, "مخطط تدفق البيانات — المستوى الصفري",
                       "النظام كعملية واحدة وحدود التبادل مع الفاعلين الخارجيين", page)
    p = proc(s, 3.55, 3.40, 6.20, 2.05, "0", "منصة معاً أكلنا أحلى",
             NAVY, "منصة الوصفات والفيديوهات والتفاعل والبيع وإدارة المجتمع", 20)

    zair = add_box(s, 5.55, 1.28, 2.30, 0.78, PALE, NAVY, 1.1, True)
    add_text(s, 5.55, 1.28, 2.30, 0.78, "الزائر", 12, NAVY, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    user = add_box(s, 0.45, 2.55, 2.30, 0.78, PALE, NAVY, 1.1, True)
    add_text(s, 0.45, 2.55, 2.30, 0.78, "المستخدم", 12, NAVY, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    chef = add_box(s, 10.55, 2.55, 2.30, 0.78, PALE, NAVY, 1.1, True)
    add_text(s, 10.55, 2.55, 2.30, 0.78, "الطاهي", 12, NAVY, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    admin = add_box(s, 0.45, 5.95, 2.30, 0.78, PALE, SLATE, 1.1, True)
    add_text(s, 0.45, 5.95, 2.30, 0.78, "المدير", 12, SLATE, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    audit = add_box(s, 10.55, 5.95, 2.30, 0.78, PALE, RED, 1.1, True)
    add_text(s, 10.55, 5.95, 2.30, 0.78, "مدقق الأمان", 12, RED, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)

    flows = [
        ((6.70, 2.06), (6.70, 3.40), "تسجيل · تصفح · بحث", 6.85, 2.58, "left"),
        ((2.75, 2.94), (3.55, 4.05), "تفاعل · تقييم · بلاغ", 2.80, 3.46, "right"),
        ((10.55, 2.94), (9.75, 4.05), "وصفات · فيديوهات · بيع", 10.50, 3.46, "left"),
        ((2.75, 6.34), (3.55, 5.00), "اعتماد · إدارة · حظر", 2.80, 5.52, "right"),
        ((10.55, 6.34), (9.75, 5.00), "أحداث · تحقيق · أدلة", 10.50, 5.52, "left"),
    ]
    for a, b, txt, lx, ly, al in flows:
        add_line(s, a[0], a[1], b[0], b[1], BLUE, 1.2, None, True)
        add_text(s, lx, ly, 1.95, 0.26, txt, 9.0, MUTED, False,
                 PP_ALIGN.LEFT if al == "left" else PP_ALIGN.RIGHT,
                 MSO_ANCHOR.MIDDLE, True)

    add_legend(s, [(NAVY, "كيان خارجي"), (BLUE, "عملية"), (GOLD, "تدفق بيانات")],
               12.40, 8.02, title="المفتاح")
    add_text(s, 0.55, 8.52, 8.6, 0.28,
             "المستوى 0 لا يُظهر المخازن الداخلية؛ يوضّح حدود النظام والتدفقات الرئيسية فقط.",
             8.8, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)


def dfd1(prs, page):
    s = new_deck_slide(prs, "مخطط تدفق البيانات — المستوى الأول",
                       "ثماني عمليات رئيسية موزّعة على الفاعلين ومخازن البيانات", page)
    rows = [
        ("الزائر · المستخدم", "1.0", "المصادقة وإدارة الحساب", NAVY,
         ["D1", "المستخدمون", "profiles"]),
        ("الطاهي", "2.0", "إدارة الوصفات والتصنيفات", BLUE,
         ["D2", "الوصفات", "recipes"]),
        ("المستخدم", "3.0", "التفاعل الاجتماعي", TEAL,
         ["D4", "التفاعل", "comments · ratings"]),
        ("المستخدم · الطاهي", "4.0", "المحادثات والرسائل", BLUE,
         ["D5", "المحادثات", "chat · messages"]),
        ("المدير", "5.0", "الإدارة والاعتماد", SLATE,
         ["D7", "البلاغات والسجلات", "reports · logs"]),
        ("الطاهي", "6.0", "إدارة الفيديوهات", TEAL,
         ["D6", "الفيديوهات", "cooking_videos"]),
        ("الطاهي · المستخدم", "7.0", "البيع وحماية المحتوى", GOLD,
         ["D3", "التصنيفات", "categories"]),
        ("مدقق الأمان", "8.0", "الأمان والتحقيق", RED,
         ["D8", "الأمان", "security_*"]),
    ]
    y0, rh, gap = 1.30, 0.72, 0.13
    for i, (ac, num, title, color, st) in enumerate(rows):
        y = y0 + i * (rh + gap)
        add_text(s, 0.28, y + 0.10, 1.85, 0.30, ac, 9.8, color, True,
                 PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
        add_text(s, 0.28, y + 0.44, 1.85, 0.22, "فاعل", 7.6, MUTED, False,
                 PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
        p = proc(s, 2.35, y, 6.05, rh, num, title, color, None, 11.4)
        add_line(s, 2.13, y + rh / 2, 2.35, y + rh / 2, color, 1.0, None, True)
        st_h = 0.58
        stb = store(s, 8.85, y + (rh - st_h) / 2, 3.75, st_h, st[0], st[1], st[2], TEAL)
        add_line(s, 8.40, y + rh / 2, 8.85, y + rh / 2, BLUE, 1.0, None, True)

    add_text(s, 0.30, 8.28, 12.5, 0.30,
             "تدفقات بين العمليات: 1.0 ← جميع العمليات (جلسة موثقة) · 2.0 ↔ 7.0 (حقول البيع) · "
             "3.0 → 4.0 (طلب محادثة) · جميع العمليات → 8.0 (أحداث أمنية).",
             8.6, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)
    add_text(s, 0.30, 8.62, 12.5, 0.26,
             "كل صف: الفاعل ← العملية ← مخزن البيانات الذي تقرأ منه وتكتب فيه؛ والمخازن مكرّرة عبر العمليات بحسب الحاجة.",
             8.2, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)


def dfd_recipe(prs, page):
    s = new_deck_slide(prs, "مخطط تدفق البيانات — المستوى الثاني (2.0 / 7.0)",
                       "تفصيل إدارة الوصفات والاعتماد والبيع وحماية المحتوى", page)
    d1 = store(s, 0.40, 1.10, 2.55, 0.66, "D1", "المستخدمون", "profiles")
    chef = add_box(s, 7.15, 0.98, 2.60, 0.62, PALE, NAVY, 1.1, True)
    add_text(s, 7.15, 0.98, 2.60, 0.62, "الطاهي", 11.5, NAVY, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    d2 = store(s, 2.90, 3.45, 3.30, 0.72, "D2", "الوصفات", "recipes")
    pa = proc(s, 6.70, 1.80, 2.95, 1.00, "2.1", "إنشاء / تعديل وصفة", BLUE, None, 11.6)
    pb = proc(s, 6.70, 3.35, 2.95, 1.00, "2.2", "مراجعة واعتماد", SLATE, None, 11.6)
    pc = proc(s, 6.70, 5.35, 2.95, 1.00, "2.3", "عرض / بحث / تصفية", TEAL, None, 11.6)
    pd = proc(s, 0.55, 3.35, 2.25, 1.00, "7.1", "تسعير وإخفاء", GOLD, None, 11.6)
    admin = add_box(s, 10.15, 3.45, 1.95, 0.66, PALE, SLATE, 1.1, True)
    add_text(s, 10.15, 3.45, 1.95, 0.66, "المدير", 11.2, SLATE, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    user = add_box(s, 6.70, 6.85, 2.95, 0.62, PALE, TEAL, 1.1, True)
    add_text(s, 6.70, 6.85, 2.95, 0.62, "المستخدم / الزائر", 11.0, TEAL, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    d3 = store(s, 0.40, 6.55, 2.55, 0.66, "D3", "التصنيفات", "categories")

    add_line(s, 8.45, 1.60, 8.45, 1.80, NAVY, 1.1, None, True)
    add_text(s, 8.60, 1.55, 1.45, 0.24, "بيانات الوصفة", 8.6, MUTED, False,
             PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)
    link(s, left(pa), left(d1), [(6.70, 2.20), (3.20, 2.20), (3.20, 1.76)], BLUE, show=False)
    add_text(s, 4.55, 2.26, 1.60, 0.24, "الملكية", 8.4, MUTED, False,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    link(s, left(pa), top(d2), [(6.70, 2.50), (6.10, 2.50), (6.10, 3.45)], BLUE, show=False)
    add_text(s, 5.55, 2.72, 1.10, 0.22, "حفظ", 8.4, MUTED, False,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    link(s, left(pb), right(d2), [(6.70, 3.85), (6.20, 3.85)], SLATE, show=False)
    add_text(s, 6.05, 3.62, 0.90, 0.20, "تحديث", 8.4, MUTED, False,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    link(s, right(pb), left(admin), [(9.65, 3.85), (10.15, 3.85)], SLATE, show=False)
    link(s, right(pd), left(d2), [(2.80, 3.85), (2.90, 3.85)], GOLD, show=False)
    link(s, top(pc), bottom(d2), [(8.18, 5.35), (8.18, 4.17)], TEAL, show=False)
    add_text(s, 8.30, 4.55, 1.20, 0.24, "قراءة", 8.4, MUTED, False,
             PP_ALIGN.LEFT, MSO_ANCHOR.MIDDLE, True)
    add_line(s, 8.18, 6.85, 8.18, 6.35, TEAL, 1.1, None, True)
    link(s, left(pd), right(d3), [(0.55, 6.85), (0.55, 6.88), (2.95, 6.88)], TEAL, show=False)

    add_text(s, 0.40, 7.72, 12.4, 0.52,
             "قاعدة الحماية: يظهر المحتوى إذا كانت الوصفة غير معروضة للبيع، أو كان الإظهار مفعّلاً، "
             "أو كان المستخدم هو المالك أو مديراً؛ ويُخفى السعر عن غير المسجّلين.",
             8.8, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)


def dfd_video(prs, page):
    s = new_deck_slide(prs, "مخطط تدفق البيانات — المستوى الثاني (6.0)",
                       "نشر الفيديو ورفعه وتخزينه وتشغيله وعدّ المشاهدات", page)
    chef = add_box(s, 0.55, 1.15, 2.30, 0.66, PALE, NAVY, 1.1, True)
    add_text(s, 0.55, 1.15, 2.30, 0.66, "الطاهي", 11.5, NAVY, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    pa = proc(s, 3.30, 1.05, 3.05, 0.95, "6.1", "نشر رابط أو ملف", BLUE, None, 11.6)
    d6 = store(s, 7.45, 1.10, 3.15, 0.72, "D6", "الفيديوهات", "cooking_videos")
    pb = proc(s, 3.30, 3.10, 3.05, 0.95, "6.2", "رفع وتخزين آمن", NAVY, None, 11.6)
    d9 = store(s, 7.45, 3.15, 3.15, 0.72, "D9", "ملفات الفيديو", "storage.videos")
    plat = add_box(s, 0.55, 5.35, 2.30, 0.66, PALE, GOLD, 1.1, True)
    add_text(s, 0.55, 5.35, 2.30, 0.66, "منصة فيديو خارجية", 9.6, GOLD, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    pc = proc(s, 3.30, 5.20, 3.05, 1.00, "6.3", "عرض وتشغيل وعدّ المشاهدات", TEAL, None, 10.8)
    user = add_box(s, 7.15, 5.35, 3.45, 0.66, PALE, TEAL, 1.1, True)
    add_text(s, 7.15, 5.35, 3.45, 0.66, "المستخدم / الزائر", 11.0, TEAL, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)

    add_line(s, 2.85, 1.48, 3.30, 1.48, NAVY, 1.1, None, True)
    add_line(s, 6.35, 1.48, 7.45, 1.48, BLUE, 1.1, None, True)
    add_text(s, 6.38, 1.18, 1.02, 0.22, "بيانات الفيديو", 7.8, MUTED, False,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    add_line(s, 4.83, 2.00, 4.83, 3.10, NAVY, 1.1, None, True)
    add_text(s, 4.95, 2.40, 1.30, 0.22, "ملف مرفوع", 8.4, MUTED, False,
             PP_ALIGN.LEFT, MSO_ANCHOR.MIDDLE, True)
    add_line(s, 6.35, 3.58, 7.45, 3.58, NAVY, 1.1, None, True)
    link(s, bottom(d6), top(pc),
         [(9.90, 1.82), (9.90, 2.45), (11.20, 2.45), (11.20, 4.55),
          (5.80, 4.55), (5.80, 5.20)], TEAL, show=False)
    add_text(s, 11.30, 3.42, 1.55, 0.22, "بيانات ومسار", 8.4, MUTED, False,
             PP_ALIGN.LEFT, MSO_ANCHOR.MIDDLE, True)
    add_line(s, 3.30, 5.70, 2.85, 5.70, GOLD, 1.1, None, True)
    add_line(s, 6.35, 5.70, 7.15, 5.70, TEAL, 1.1, None, True)
    link(s, left(pc), top(pb),
         [(3.30, 5.70), (2.98, 5.70), (2.98, 4.05), (4.83, 4.05)],
         MUTED, show=False, dash=DASH.DASH)
    add_text(s, 1.45, 4.62, 1.40, 0.22, "عدّ المشاهدات", 8.4, MUTED, False,
             PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)

    add_legend(s, [(NAVY, "كيان خارجي"), (BLUE, "عملية"), (TEAL, "مخزن"), (GOLD, "منصة خارجية")],
               12.55, 8.00, title="المفتاح")
    add_text(s, 0.40, 8.52, 8.6, 0.28,
             "الروابط المباشرة والملفات المرفوعة تُشغَّل داخلياً، ومنصات الفيديو تُفتح خارجياً مع صورة مصغّرة.",
             8.8, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)


def dfd_security(prs, page):
    s = new_deck_slide(prs, "مخطط تدفق البيانات — المستوى الثاني (8.0)",
                       "مسار الحدث الأمني من الجمع إلى الكشف والتحقيق والاستجابة", page)
    src = add_box(s, 0.40, 1.05, 2.20, 0.66, PALE, MUTED, 1.1, True)
    add_text(s, 0.40, 1.05, 2.20, 0.66, "مصدر الأحداث", 10.5, MUTED, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)
    p1 = proc(s, 3.00, 1.00, 2.95, 0.95, "8.1", "جمع الأحداث وتطبيعها", BLUE, None, 10.9)
    d8 = store(s, 6.35, 1.08, 3.00, 0.70, "D8", "الأحداث", "security_events")
    p2 = proc(s, 9.75, 1.00, 2.60, 0.95, "8.2", "كشف وتنبيه", GOLD, None, 11.4)
    d9 = store(s, 6.35, 2.55, 3.00, 0.70, "D9", "التنبيهات", "security_alerts")
    p4 = proc(s, 9.75, 2.50, 2.60, 0.95, "8.4", "استجابة واحتواء", RED, None, 11.4)
    d10 = store(s, 6.35, 4.00, 3.00, 0.70, "D10", "الحوادث", "security_incidents")
    p3 = proc(s, 3.00, 3.95, 2.95, 0.95, "8.3", "تحقيق وأدلة", NAVY, None, 11.4)
    d11 = store(s, 6.35, 5.45, 3.00, 0.70, "D11", "الأدلة", "digital_evidence")
    d12 = store(s, 9.75, 5.45, 2.60, 0.70, "D12", "الإجراءات", "security_actions")
    audit = add_box(s, 0.40, 6.05, 2.20, 0.66, PALE, RED, 1.1, True)
    add_text(s, 0.40, 6.05, 2.20, 0.66, "مدقق الأمان", 10.5, RED, True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE)

    add_line(s, 2.60, 1.38, 3.00, 1.38, MUTED, 1.1, None, True)
    add_line(s, 5.95, 1.47, 6.35, 1.47, BLUE, 1.1, None, True)
    add_line(s, 9.35, 1.47, 9.75, 1.47, GOLD, 1.1, None, True)
    link(s, bottom(p2), right(d9), [(11.05, 1.95), (11.05, 2.90), (9.35, 2.90)], GOLD, show=False)
    link(s, top(p4), bottom(d9), [(11.05, 2.50), (11.05, 2.05), (8.85, 2.05), (8.85, 2.55)],
         RED, show=False)
    add_line(s, 9.35, 4.47, 9.75, 4.47, RED, 1.1, None, True)
    add_line(s, 6.35, 3.25, 5.95, 3.25, RED, 1.1, None, True)
    link(s, bottom(d10), top(p3), [(8.85, 4.70), (8.85, 5.20), (4.47, 5.20), (4.47, 4.90)],
         NAVY, show=False)
    add_line(s, 5.95, 4.42, 6.35, 4.42, NAVY, 1.1, None, True)
    add_line(s, 6.35, 5.80, 5.95, 5.80, TEAL, 1.1, None, True)
    add_line(s, 9.75, 5.80, 9.35, 5.80, TEAL, 1.1, None, True)
    link(s, top(audit), left(p3), [(1.50, 6.05), (1.50, 4.42), (3.00, 4.42)], RED, show=False)
    add_text(s, 0.40, 6.80, 2.30, 0.24, "طلب تحقيق", 8.6, MUTED, False,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    add_text(s, 0.40, 1.75, 2.30, 0.22, "سجلات وأحداث", 8.6, MUTED, False,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)

    add_text(s, 0.40, 7.85, 12.4, 0.46,
             "كل إجراء استجابة يُسجَّل في security_actions، وكل وصول إلى دليل يُسجَّل في evidence_access_log؛ "
             "والحوادث تُرقَّم تلقائياً وتُربط بالأدلة.",
             8.8, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)


# ---------------------------------------------------------------- Use case
def usecase(prs, page):
    s = new_deck_slide(prs, "مخطط حالات الاستخدام",
                       "خمسة فاعلين وحالات الاستخدام الرئيسية داخل حدود المنصة", page)
    add_box(s, 1.55, 1.38, 9.95, 6.95, PALE, NAVY, 1.3, True)
    add_text(s, 5.60, 1.46, 3.50, 0.28, "منصة معاً أكلنا أحلى", 11.5, NAVY, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)

    rows = [
        # (y, text, color)
        (2.02, "تصفح الوصفات والفيديوهات", NAVY),
        (2.76, "مشاهدة فيديو", NAVY),
        (3.62, "إنشاء وصفة", TEAL),
        (4.36, "عرض وصفة للبيع", TEAL),
        (5.10, "نشر وإدارة فيديو", TEAL),
        (5.95, "إنشاء حساب ودخول", BLUE),
        (6.69, "التفاعل مع الوصفات", BLUE),
        (7.43, "طلب محادثة", BLUE),
        (8.02, "الإبلاغ عن محتوى", BLUE),
    ]
    for y, text, color in rows:
        add_box(s, 2.15, y - 0.28, 2.55, 0.56, WHITE, color, 1.1, True)
        add_text(s, 2.20, y - 0.28, 2.45, 0.56, text, 9.6, INK, False,
                 PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)

    rrows = [
        (1.98, "إدارة المحتوى والاعتماد", SLATE),
        (2.72, "إدارة المستخدمين", SLATE),
        (3.46, "استعادة المحذوفات", SLATE),
        (5.35, "مراقبة الأحداث", RED),
        (6.09, "التحقيق الجنائي", RED),
        (6.83, "إدارة الأدلة والاستجابة", RED),
    ]
    for y, text, color in rrows:
        add_box(s, 8.35, y - 0.28, 2.55, 0.56, WHITE, color, 1.1, True)
        add_text(s, 8.40, y - 0.28, 2.45, 0.56, text, 9.6, INK, False,
                 PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)

    actor(s, 0.95, 2.42, "الزائر", NAVY, 1.0)
    actor(s, 0.95, 4.36, "الطاهي", TEAL, 1.0)
    actor(s, 0.95, 6.95, "المستخدم", BLUE, 1.0, label_dy=0.52)
    actor(s, 12.40, 2.72, "المدير", SLATE, 1.0)
    actor(s, 12.40, 6.09, "مدقق الأمان", RED, 1.0)

    def fan(actor_xy, items, color):
        ax, ay = actor_xy
        for y in items:
            add_line(s, ax + 0.22, ay, 2.15, y, color, 0.8)
            add_line(s, 4.70, y, 8.35, y, color, 0.8) if False else None

    for y in (2.02, 2.76):
        add_line(s, 1.17, 2.42, 2.15, y, NAVY, 0.8)
    for y in (3.62, 4.36, 5.10):
        add_line(s, 1.17, 4.36, 2.15, y, TEAL, 0.8)
    for y in (5.95, 6.69, 7.43, 8.02):
        add_line(s, 1.17, 6.95, 2.15, y, BLUE, 0.8)
    for y in (1.98, 2.72, 3.46):
        add_line(s, 12.18, 2.72, 10.90, y, SLATE, 0.8)
    for y in (5.35, 6.09, 6.83):
        add_line(s, 12.18, 6.09, 10.90, y, RED, 0.8)

    add_text(s, 4.95, 3.75, 3.25, 0.90,
             "حالات الاستخدام\nموثّقة في جدول 21", 13.0, NAVY, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)
    add_text(s, 4.95, 4.70, 3.25, 0.70,
             "والمصفوفة التفصيلية\nللصلاحيات في جدول 22", 9.0, MUTED, False,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)

    add_text(s, 1.55, 8.42, 9.95, 0.24,
             "العلاقة تعني مشاركة الفاعل في حالة الاستخدام، والصلاحيات التفصيلية تُطبَّق عبر "
             "نظام الأدوار وأمن الصفوف على مستوى قاعدة البيانات.",
             8.4, MUTED, False, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)


# ---------------------------------------------------------------- Waterfall
def waterfall(prs, page):
    s = new_deck_slide(prs, "نموذج الشلال",
                       "ست مراحل متتابعة وبوابات مراجعة ومخرجات معتمدة قبل الانتقال", page)
    phases = [
        ("1", "التحليل والتخطيط", "جمع المتطلبات · دراسة الجدوى · SRS", "وثيقة SRS"),
        ("2", "التصميم", "قاعدة البيانات · ERD/DFD · الواجهات", "مخططات التصميم"),
        ("3", "التنفيذ", "Flutter + Supabase · 55 شاشة", "تطبيق قابل للتشغيل"),
        ("4", "الاختبار", "وظيفي · أمني · أدائي", "تقرير الاختبار"),
        ("5", "النشر", "بناء الويب · تجهيز APK", "إصدار منشور"),
        ("6", "الصيانة", "تحسين الأداء · تحديث التوثيق", "إصدار محدّث"),
    ]
    fills = ["E7EEF7", "E4EDF7", "DFEAF2", "E7F0EA", "F6EFDC", "F1F3F5"]
    y0, h, step = 1.32, 0.92, 1.04
    for i, (num, title, act, out) in enumerate(phases):
        x = 1.10 + (5 - i) * 0.42
        y = y0 + i * step
        add_box(s, x, y, 8.60, h, fills[i], NAVY, 1.1)
        add_text(s, x + 0.10, y + 0.04, 0.34, 0.30, num, 12.5, GOLD, True,
                 PP_ALIGN.LEFT, MSO_ANCHOR.MIDDLE, False)
        add_text(s, x + 0.48, y + 0.06, 3.10, 0.30, title, 13.0, NAVY, True,
                 PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)
        add_text(s, x + 4.30, y + 0.10, 4.10, 0.26, act, 8.6, INK, False,
                 PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)
        add_text(s, x + 4.30, y + 0.46, 4.10, 0.24, "المخرج: " + out, 8.6, MUTED,
                 False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)
        # بوابة المراجعة
        cx, cy = x + 8.28, y + h / 2
        d = s.shapes.add_shape(MSO_SHAPE.DIAMOND, int((cx - 0.11) * 914400),
                               int((cy - 0.11) * 914400), int(0.22 * 914400), int(0.22 * 914400))
        d.fill.solid()
        d.fill.fore_color.rgb = __import__("pptx").dml.color.RGBColor.from_string(GOLD)
        d.line.fill.background(); d.shadow.inherit = False
        add_text(s, cx + 0.13, cy - 0.12, 0.60, 0.24, "بوابة", 7.4, GOLD, True,
                 PP_ALIGN.LEFT, MSO_ANCHOR.MIDDLE, False)
        if i < 5:
            nx = 1.10 + (4 - i) * 0.42
            route(s, [(cx, y + h), (cx, y + h + 0.52), (nx + 8.28, y + h + 0.52),
                      (nx + 8.28, y + step)], BLUE, 1.2, arrow=True)

    # تغذية راجعة
    route(s, [(0.78, 7.30), (0.78, 1.78), (3.20, 1.78)], MUTED, 1.0, DASH.DASH, arrow=True)
    lab = add_text(s, -1.40, 4.42, 4.90, 0.24, "تغذية راجعة محدودة وموثّقة", 8.2, MUTED, True,
                   PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    lab.rotation = 270

    add_text(s, 0.55, 8.42, 12.2, 0.26,
             "قاعدة النموذج: لا يُنتقل إلى مرحلة قبل اعتماد مخرج المرحلة السابقة؛ والتغذية الراجعة محدودة ومُوثّقة.",
             8.8, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)


# ---------------------------------------------------------------- SDLC
def sdlc(prs, page):
    s = new_deck_slide(prs, "دورة حياة تطوير البرمجيات · SDLC",
                       "سبع مراحل تكرارية مع ضوابط أمان وجودة وتوثيق ممتدة", page)
    add_box(s, 1.30, 1.30, 10.75, 7.05, None, LINE, 1.0, True, DASH.DASH)
    add_text(s, 1.45, 1.36, 10.45, 0.24, "الأمان والجودة والتوثيق في كل مرحلة",
             8.8, MUTED, False, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)

    cx, cy, rx, ry = 6.68, 4.92, 3.85, 2.85
    phases = [("التخطيط", NAVY), ("تحليل المتطلبات", BLUE), ("التصميم", TEAL),
              ("التطوير", GREEN), ("الاختبار", GOLD), ("النشر", SLATE), ("الصيانة", RED)]
    items = []
    for i, (name, color) in enumerate(phases):
        ang = math.radians(-90 + i * 360 / 7)
        px = cx + rx * math.cos(ang)
        py = cy + ry * math.sin(ang)
        w, h = 2.10, 0.70
        add_box(s, px - w / 2, py - h / 2, w, h, PALE, color, 1.2, True)
        add_text(s, px - w / 2 + 0.05, py - h / 2, w - 0.10, h, name, 10.6, color,
                 True, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)
        items.append((px, py))

    for i in range(7):
        x1, y1 = items[i]
        x2, y2 = items[(i + 1) % 7]
        dx, dy = x2 - x1, y2 - y1
        dist = math.hypot(dx, dy)
        ux, uy = dx / dist, dy / dist
        add_line(s, x1 + ux * 1.12, y1 + uy * 0.48, x2 - ux * 1.12, y2 - uy * 0.48,
                 BLUE, 1.3, None, True)

    add_box(s, 5.12, 3.62, 3.12, 2.52, NAVY, NAVY, 1.0, True)
    add_text(s, 5.20, 3.70, 2.96, 0.26, "SDLC", 13.0, GOLD, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False)
    add_text(s, 5.20, 3.98, 2.96, 1.05, "دورة حياة\nتطوير البرمجيات", 18.5, WHITE, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)
    add_text(s, 5.25, 5.20, 2.86, 0.72, "تكرارية · تغذية راجعة\nمخرجات كل مرحلة تُراجع",
             8.4, "D6DCE5", False, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)

    add_text(s, 0.55, 8.42, 12.2, 0.24,
             "تسمح بالعودة من الاختبار والصيانة إلى التحليل والتصميم، وتدمج الأمان والجودة في كل دورة.",
             8.6, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)


# ---------------------------------------------------------------- Architecture
def client_server(prs, page):
    s = new_deck_slide(prs, "بنية العميل والخادم",
                       "تطبيق Flutter كعميل وSupabase كخادم مُدار مع حدود ثقة واضحة", page)
    add_text(s, 0.55, 1.30, 4.90, 0.26, "المستخدم · الطاهي · المدير", 9.6, NAVY, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    add_text(s, 7.90, 1.30, 4.90, 0.26, "مدقق الأمان / SOC", 9.6, RED, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)

    add_box(s, 0.45, 1.72, 5.15, 6.55, PALE, NAVY, 1.3)
    add_text(s, 0.60, 1.80, 4.85, 0.32, "طبقة العميل — Flutter", 13.2, NAVY, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    add_text(s, 0.60, 2.12, 4.85, 0.22, "Android · iOS · Web", 8.4, MUTED, False,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)

    citems = [
        ("الواجهة", "55 شاشة · 52 مساراً · مكوّنات RTL", 2.48, 0.86, "E7EEF7"),
        ("إدارة الحالة", "8 Providers · ChangeNotifier", 3.48, 0.80, "E7F0EA"),
        ("الخدمات", "12 Service · Supabase / Auth / Storage", 4.40, 0.80, "DFEAF2"),
        ("النماذج", "14 Model · fromMap / toMap", 5.32, 0.76, "F6EFDC"),
        ("التخزين المحلي", "Fallback للفيديوهات والجلسة", 6.20, 0.74, "F1F3F5"),
        ("الأمان", "جلسة · تحقق مدخلات · لا service_role", 7.06, 0.74, "F3E8E8"),
    ]
    for title, sub, y, h, fill in citems:
        add_box(s, 0.72, y, 4.60, h, fill, LINE, 0.9)
        add_text(s, 0.86, y + 0.02, 4.32, 0.30, title, 10.6, INK, True,
                 PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)
        add_text(s, 0.86, y + 0.30, 4.32, h - 0.32, sub, 8.0, MUTED, False,
                 PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)

    add_box(s, 7.75, 1.72, 5.15, 6.55, PALE, RED, 1.3)
    add_text(s, 7.90, 1.80, 4.85, 0.32, "طبقة الخادم — Supabase", 13.2, RED, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    add_text(s, 7.90, 2.12, 4.85, 0.22, "PostgreSQL · Auth · Storage · Realtime · Edge Functions",
             7.9, MUTED, False, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)

    sitems = [
        ("Auth", "JWT · جلسات · MFA للأدوار الحساسة", 2.48, 0.72, "E7F0EA"),
        ("PostgreSQL", "17 جدولاً · RLS · فهارس · Triggers", 3.30, 0.80, "DFEAF2"),
        ("Storage", "3 حاويات · Signed URLs · حد للحجم", 4.20, 0.72, "F6EFDC"),
        ("Realtime", "بث التغييرات وفق RLS", 5.02, 0.66, "F1F3F5"),
        ("Edge Functions", "7 دوال تحقق واستجابة وتنبيه", 5.78, 0.66, "F3E8E8"),
        ("الأمان", "RLS · تدقيق · Rate Limiting · حظر", 6.54, 0.66, "F3E8E8"),
        ("التشغيل", "نسخ احتياطي · مراقبة · توسّع أفقي", 7.30, 0.66, "F1F3F5"),
    ]
    for title, sub, y, h, fill in sitems:
        add_box(s, 8.00, y, 4.65, h, fill, LINE, 0.9)
        add_text(s, 8.14, y + 0.02, 4.37, 0.28, title, 10.2, RED if title in ("Auth", "الأمان") else INK,
                 True, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)
        add_text(s, 8.14, y + 0.29, 4.37, h - 0.31, sub, 8.0, MUTED, False,
                 PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)

    add_line(s, 5.70, 2.45, 5.70, 7.65, BLUE, 1.2, None, True, True)
    add_line(s, 7.20, 7.65, 7.20, 2.45, TEAL, 1.2, None, True, True)
    add_text(s, 5.28, 2.70, 1.70, 0.50, "HTTPS / REST\nJSON", 7.8, NAVY, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False, True)
    add_text(s, 5.28, 3.75, 1.70, 0.42, "JWT + RLS", 7.8, RED, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False)
    add_text(s, 5.28, 4.70, 1.70, 0.50, "Realtime\nWebSocket", 7.8, TEAL, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False, True)
    add_text(s, 5.28, 5.85, 1.70, 0.50, "Signed URLs\nللوسائط", 7.8, GOLD, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False, True)

    add_text(s, 0.55, 8.42, 5.3, 0.28,
             "حدود الثقة: لا يُستخدم service_role في العميل، وكل طلب يمر عبر JWT وRLS.",
             8.2, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)
    add_text(s, 7.55, 8.42, 5.3, 0.28,
             "الخادم مُدار: نسخ احتياطي ومراقبة وتوسّع أفقي دون إدارة خوادم.",
             8.2, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)


def layers(prs, page):
    s = new_deck_slide(prs, "الهيكل العام لطبقات المشروع",
                       "فصل المسؤوليات من الواجهة إلى البنية التحتية مع أمن وجودة ممتدين", page)
    add_text(s, 4.90, 1.28, 2.50, 0.24, "المستخدم / الفاعل", 9.8, NAVY, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    add_line(s, 6.15, 1.54, 6.15, 1.76, NAVY, 1.3, None, True)

    data = [
        ("طبقة العرض (UI)", "55 شاشة · 52 مساراً · مكوّنات قابلة لإعادة الاستخدام · RTL", "E7EEF7", NAVY, False),
        ("إدارة الحالة (State)", "8 Providers · ChangeNotifier · فصل منطق الواجهة", "E7F0EA", TEAL, False),
        ("الخدمات (Services)", "12 Service · Supabase · Auth · Storage · LocalStorage", "DFEAF2", BLUE, False),
        ("النماذج (Models)", "14 Model · fromMap / toMap · تحقق من البيانات", "F6EFDC", GOLD, False),
        ("الوصول إلى البيانات", "Supabase Client · استعلامات · Signed URLs · Fallback محلي", "F1F3F5", SLATE, False),
        ("البنية التحتية", "PostgreSQL · Auth · Storage · Realtime · Edge Functions · RLS", NAVY, NAVY, True),
    ]
    ys = [1.80, 2.78, 3.76, 4.74, 5.72, 6.70]
    for i, (title, sub, fill, color, dark) in enumerate(data):
        y = ys[i]
        add_box(s, 1.42, y, 10.05, 0.78, fill, color, 1.1)
        add_text(s, 1.58, y + 0.02, 4.90, 0.30, title, 11.6, WHITE if dark else color, True,
                 PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)
        add_text(s, 1.58, y + 0.33, 9.75, 0.40, sub, 8.4, "D6DCE5" if dark else INK,
                 False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)
        if i < 5:
            add_line(s, 6.15, y + 0.78, 6.15, y + 0.98, BLUE, 1.2, None, True, True)
    add_text(s, 4.55, 7.55, 3.30, 0.24, "طلب ↑   استجابة ↓", 7.8, MUTED, False,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)

    add_box(s, 0.55, 1.80, 0.62, 5.68, "F3E8E8", RED, 1.0)
    add_text(s, 0.55, 1.84, 0.62, 5.60, "الأمان\nAuth\nRLS\nMFA\nتدقيق", 7.4, RED, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)
    add_box(s, 11.72, 1.80, 0.62, 5.68, "E7F0EA", GREEN, 1.0)
    add_text(s, 11.72, 1.84, 0.62, 5.60, "الجودة\nاختبار\nتوثيق\nمراقبة", 7.4, GREEN, True,
             PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)

    add_text(s, 0.55, 8.42, 12.2, 0.26,
             "كل طبقة تعتمد على التي تحتها عبر واجهة واضحة؛ يمكن استبدال Supabase أو الواجهة دون إعادة كتابة منطق العمل.",
             8.6, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)


# ---------------------------------------------------------------- Gantt
def gantt(prs, page):
    s = new_deck_slide(prs, "الخطة الزمنية لتنفيذ المشروع",
                       "ثمانية عشر أسبوعاً موزعة على ست مراحل ومخرجات قابلة للقياس", page)
    left_col, right_col = 1.85, 12.55
    ww = (right_col - left_col) / 18
    rows = [
        ("التحليل والتخطيط", 1, 3, NAVY, "SRS"),
        ("التصميم", 4, 6, BLUE, "تصميم جاهز"),
        ("التنفيذ", 7, 12, TEAL, "تطبيق"),
        ("الاختبار", 13, 14, GOLD, "تقرير اختبار"),
        ("التوثيق والتسليم", 15, 16, SLATE, "تسليم"),
        ("التطويرات الإضافية", 17, 18, GREEN, "إصدار محدّث"),
    ]
    months = [(1, 4, "الشهر 1"), (5, 8, "الشهر 2"), (9, 12, "الشهر 3"),
              (13, 16, "الشهر 4"), (17, 18, "الشهر 5")]
    for i, (a, b, label) in enumerate(months):
        xr = right_col - (a - 1) * ww
        xl = right_col - b * ww
        add_rect_line(s, xl, 1.72, xr - xl - 0.02, 0.26, "EDF1F6")
        add_text(s, xl, 1.72, xr - xl, 0.26, label, 7.6, MUTED, True,
                 PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True)
    for wk in range(1, 19):
        gx = right_col - wk * ww
        add_line(s, gx, 2.10, gx, 7.60, "E4EAF1", 0.6)
        add_text(s, right_col - (wk - 0.5) * ww - 0.17, 2.02, 0.34, 0.16, str(wk),
                 6.6, MUTED, False, PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, False)
    add_line(s, left_col, 2.10, left_col, 7.60, LINE, 0.8)
    add_line(s, right_col, 2.10, right_col, 7.60, LINE, 0.8)

    top, rh = 2.30, 0.86
    for i, (label, start, end, color, milestone) in enumerate(rows):
        y = top + i * rh
        add_text(s, 0.42, y + 0.12, 1.30, 0.38, label, 8.8, NAVY, True,
                 PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)
        xr = right_col - (start - 1) * ww
        xl = right_col - end * ww
        add_box(s, xl, y + 0.22, xr - xl, 0.36, color, color, 0.5, True)
        add_text(s, xl + 0.04, y + 0.22, xr - xl - 0.08, 0.36,
                 f"{end - start + 1} أسابيع", 7.6, WHITE, True,
                 PP_ALIGN.CENTER, MSO_ANCHOR.MIDDLE, True, True)
        # معلم عند نهاية المرحلة
        mx, my = xl, y + 0.40
        d = s.shapes.add_shape(MSO_SHAPE.DIAMOND, int((mx - 0.10) * 914400),
                               int((my - 0.10) * 914400), int(0.20 * 914400), int(0.20 * 914400))
        d.fill.solid()
        d.fill.fore_color.rgb = __import__("pptx").dml.color.RGBColor.from_string(GOLD)
        d.line.fill.background(); d.shadow.inherit = False
        add_text(s, xl - 1.35, y + 0.56, 1.25, 0.20, milestone, 6.8, GOLD, True,
                 PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True, True)

    add_text(s, 0.42, 7.78, 6.2, 0.26, "المدة الإجمالية: 18 أسبوعاً · 6 مراحل · 6 مخرجات",
             8.8, NAVY, True, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)
    add_text(s, 7.05, 7.78, 5.50, 0.26,
             "◆ المعيّن الذهبي = مخرج مرحلة قابل للمراجعة",
             8.2, MUTED, False, PP_ALIGN.LEFT, MSO_ANCHOR.MIDDLE, True)
    add_text(s, 0.42, 8.42, 12.4, 0.24,
             "الأسابيع مرقّمة أعلى المخطط؛ وتشمل كل مرحلة مراجعة مخرجها قبل الانتقال إلى التالية.",
             8.2, MUTED, False, PP_ALIGN.RIGHT, MSO_ANCHOR.MIDDLE, True)


# ---------------------------------------------------------------- build
def new_deck_slide(prs, title, subtitle, page):
    from diagram_kit import new_slide
    return new_slide(prs, title, subtitle, page, TOTAL)


def build():
    prs = new_deck()
    erd_main(prs, 1)
    erd_admin(prs, 2)
    erd_security(prs, 3)
    erd_forensic(prs, 4)
    dfd0(prs, 5)
    dfd1(prs, 6)
    dfd_recipe(prs, 7)
    dfd_video(prs, 8)
    dfd_security(prs, 9)
    usecase(prs, 10)
    waterfall(prs, 11)
    sdlc(prs, 12)
    client_server(prs, 13)
    layers(prs, 14)
    gantt(prs, 15)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    prs.save(OUT)
    print(f"OK {OUT} slides={len(prs.slides)} bytes={OUT.stat().st_size}")
    for w in warnings()[:25]:
        print("FIT_WARN", w)


if __name__ == "__main__":
    build()
