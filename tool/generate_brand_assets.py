#!/usr/bin/env python3
"""Генерирует фирменные иконки и splash-ассеты «Фортуна LMS».

Геометрия знака повторяет официальный favicon сайта school-fortuna.ru
(жёлтый квадрат, тёмная литера F и коралловая точка). Запуск:
    python tool/generate_brand_assets.py
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
YELLOW = (243, 182, 31, 255)
INK = (45, 50, 47, 255)
CORAL = (233, 111, 81, 255)
TRANSPARENT = (0, 0, 0, 0)

# Геометрия знака в системе координат 64×64 (как в favicon сайта).
F_POLYGON = [(18, 45), (18, 17), (47, 17), (47, 25), (27, 25), (27, 29),
             (43, 29), (43, 37), (27, 37), (27, 45)]
DOT = (48, 47, 6)
MARK_BBOX = (18.0, 17.0, 54.0, 53.0)  # x0, y0, x1, y1


def draw_mark(draw: ImageDraw.ImageDraw, canvas: int, height_fraction: float) -> None:
    """Рисует знак F + точка по центру квадратного холста canvas×canvas."""
    x0, y0, x1, y1 = MARK_BBOX
    width = x1 - x0
    height = y1 - y0
    target = canvas * height_fraction
    scale = target / max(width, height)
    cx = canvas / 2.0
    cy = canvas / 2.0
    ox = cx - ((x0 + x1) / 2.0) * scale
    oy = cy - ((y0 + y1) / 2.0) * scale

    def pt(x: float, y: float) -> tuple[float, float]:
        return (ox + x * scale, oy + y * scale)

    draw.polygon([pt(x, y) for x, y in F_POLYGON], fill=INK)
    dx, dy, dr = DOT
    draw.ellipse([*pt(dx - dr, dy - dr), *pt(dx + dr, dy + dr)], fill=CORAL)


def rounded_icon(size: int, radius_fraction: float = 0.22) -> Image.Image:
    """Legacy-иконка: жёлтый скруглённый квадрат с прозрачными углами."""
    scale = 4
    big = size * scale
    image = Image.new("RGBA", (big, big), TRANSPARENT)
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle([0, 0, big - 1, big - 1],
                           radius=int(big * radius_fraction), fill=YELLOW)
    draw_mark(draw, big, 0.64)
    return image.resize((size, size), Image.Resampling.LANCZOS)


def square_icon(size: int) -> Image.Image:
    """Full-bleed иконка без альфы для Google Play / App Store."""
    scale = 2
    big = size * scale
    image = Image.new("RGBA", (big, big), YELLOW)
    draw = ImageDraw.Draw(image)
    draw_mark(draw, big, 0.66)
    return image.resize((size, size), Image.Resampling.LANCZOS).convert("RGB")


def transparent_mark(size: int, height_fraction: float = 0.74) -> Image.Image:
    scale = 2
    big = size * scale
    image = Image.new("RGBA", (big, big), TRANSPARENT)
    draw = ImageDraw.Draw(image)
    draw_mark(draw, big, height_fraction)
    return image.resize((size, size), Image.Resampling.LANCZOS)


def save(image: Image.Image, relative: str) -> None:
    path = ROOT / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, "PNG", optimize=True)


def main() -> None:
    # Основные ассеты приложения и магазина.
    save(square_icon(512), "assets/branding/app_icon_512.png")
    save(transparent_mark(512, 0.78), "assets/branding/splash_mark.png")

    # Android: legacy launcher + adaptive foreground + splash.
    legacy_sizes = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    for density, px in legacy_sizes.items():
        save(rounded_icon(px), f"android/app/src/main/res/mipmap-{density}/ic_launcher.png")
    for density, px in {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}.items():
        save(transparent_mark(px, 0.60), f"android/app/src/main/res/mipmap-{density}/ic_launcher_foreground.png")
    save(transparent_mark(360, 0.72), "android/app/src/main/res/drawable-nodpi/splash_mark.png")

    # iOS AppIcon: размеры и имена из сгенерированного Contents.json.
    contents_path = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json"
    contents = json.loads(contents_path.read_text(encoding="utf-8"))
    base = square_icon(1024)
    for entry in contents.get("images", []):
        filename = entry.get("filename")
        if not filename:
            continue
        size_text = entry.get("size", "1024x1024").split("x")[0]
        scale_text = entry.get("scale", "1x").rstrip("x")
        px = round(float(size_text) * float(scale_text))
        icon = base if px == 1024 else base.resize((px, px), Image.Resampling.LANCZOS)
        save(icon, f"ios/Runner/Assets.xcassets/AppIcon.appiconset/{filename}")

    # iOS LaunchImage: прозрачный знак на фирменном фоне storyboard.
    for name, px in (("LaunchImage.png", 168), ("LaunchImage@2x.png", 336), ("LaunchImage@3x.png", 504)):
        save(transparent_mark(px, 0.74), f"ios/Runner/Assets.xcassets/LaunchImage.imageset/{name}")

    print("Brand assets generated.")


if __name__ == "__main__":
    main()
