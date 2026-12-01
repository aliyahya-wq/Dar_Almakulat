# -*- coding: utf-8 -*-
"""تحسين صور الويب التي تُحمّل عند الإقلاع (شعار اللودر والأيقونات).

- يولّد شعاراً خفيفاً بصيغة WebP للودر بدل PNG 192×192.
- يعيد ضغط الأيقونات PNG مع الحفاظ على الأبعاد المطلوبة في manifest.
"""
from pathlib import Path
import sys

from PIL import Image

sys.stdout.reconfigure(encoding="utf-8")

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "web"
ICONS = WEB / "icons"
LAUNCHER = ROOT / "assets" / "launcher" / "dar_almakulat_launcher.png"


def save_webp(src: Path, dst: Path, size: int, quality: int = 88) -> None:
    im = Image.open(src).convert("RGBA")
    im = im.resize((size, size), Image.LANCZOS)
    im.save(dst, "WEBP", quality=quality, method=6)
    print(f"{dst.relative_to(ROOT)}: {dst.stat().st_size:,} bytes ({size}×{size})")


def save_png(src: Path, dst: Path, size: int) -> None:
    im = Image.open(src).convert("RGBA")
    im = im.resize((size, size), Image.LANCZOS)
    im.save(dst, "PNG", optimize=True)
    print(f"{dst.relative_to(ROOT)}: {dst.stat().st_size:,} bytes ({size}×{size})")


def main() -> None:
    # شعار اللودر: 256px يكفي لوضوحه على شاشات عالية الكثافة
    save_webp(LAUNCHER, ICONS / "loader-logo.webp", 256, quality=88)
    # أيقونة التبويب
    save_png(LAUNCHER, WEB / "favicon.png", 64)


if __name__ == "__main__":
    main()
