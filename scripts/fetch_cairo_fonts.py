# -*- coding: utf-8 -*-
"""تنزيل خط Cairo المتغيّر وتوليد أوزان ثابتة (TTF) لتضمينها محلياً.

الهدف: إلغاء الجلب وقت التشغيل من fonts.gstatic.com، وتقليل زمن العرض
الأول (FOIT/FOUT) وطلبات الطرف الثالث في PageSpeed.

يُشغَّل مرة واحدة عند الحاجة:
    python scripts/fetch_cairo_fonts.py
"""
from pathlib import Path
import sys
import urllib.request

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

sys.stdout.reconfigure(encoding="utf-8")

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "fonts" / "cairo"
CACHE = ROOT / "build" / "cairo-variable.ttf"

VARIABLE_URL = (
    "https://raw.githubusercontent.com/google/fonts/main/ofl/cairo/"
    "Cairo%5Bslnt,wght%5D.ttf"
)

# الأوزان المستخدمة فعلياً في التطبيق + احتياط للأوزان القياسية
WEIGHTS = {
    400: "Regular",
    500: "Medium",
    600: "SemiBold",
    700: "Bold",
    800: "ExtraBold",
    900: "Black",
}

# نطاقات المحارف المطلوبة: العربية والفارسية والأردية، واللاتينية والأرقام
# والرموز الشائعة. تقليص النطاق يخفض حجم كل وزن إلى أقل من نصفه.
UNICODES = (
    "U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,"
    "U+0304,U+0308,U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,"
    "U+2212,U+2215,U+FEFF,U+FFFD,"
    "U+0600-06FF,U+0750-077F,U+0870-088E,U+0890-0891,U+0898-08E1,"
    "U+08E3-08FF,U+200C-200E,U+2010-2011,U+204F,U+2E41,"
    "U+FB50-FDFF,U+FE70-FE74,U+FE76-FEFC,"
    "U+102E0-102FB,U+10E60-10E7E,U+10EFD-10EFF"
)


def subset_font(source: Path, target: Path) -> None:
    options = subset.Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.notdef_outline = True
    options.recommended_glyphs = True
    options.glyph_names = True
    options.symbol_cmap = True
    options.legacy_cmap = True
    font = subset.load_font(str(source), options)
    subsetter = subset.Subsetter(options=options)
    subsetter.populate(unicodes=subset.parse_unicodes(UNICODES))
    subsetter.subset(font)
    subset.save_font(font, str(target), options)
    font.close()


def download() -> Path:
    CACHE.parent.mkdir(parents=True, exist_ok=True)
    if CACHE.exists() and CACHE.stat().st_size > 100_000:
        return CACHE
    print("downloading", VARIABLE_URL)
    req = urllib.request.Request(VARIABLE_URL, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=120) as resp:
        CACHE.write_bytes(resp.read())
    print("saved", CACHE, CACHE.stat().st_size, "bytes")
    return CACHE


def main() -> None:
    source = download()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    CACHE.parent.mkdir(parents=True, exist_ok=True)

    for weight, name in WEIGHTS.items():
        font = TTFont(source)
        axes = {axis.axisTag: axis.defaultValue for axis in font["fvar"].axes}
        axes["wght"] = weight
        if "slnt" in axes:
            axes["slnt"] = 0
        instance = instantiateVariableFont(font, axes, updateFontNames=True)
        for tag in ("DSIG",):
            if tag in instance:
                del instance[tag]
        staged = CACHE.with_name(f"cairo-{name}.ttf")
        instance.save(staged)

        target = OUT_DIR / f"Cairo-{name}.ttf"
        subset_font(staged, target)
        staged.unlink(missing_ok=True)
        print(f"{target.name}: {target.stat().st_size:,} bytes")


if __name__ == "__main__":
    main()
