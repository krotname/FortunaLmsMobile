#!/usr/bin/env python3
"""Генерирует feature graphic 1024×500 для Google Play и готовит иконку 512."""
from __future__ import annotations
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "store"
OUT.mkdir(parents=True, exist_ok=True)
S = 2  # supersampling
W, H = 1024 * S, 500 * S
FONTS = Path(r"C:\Windows\Fonts")
YELLOW = (243, 182, 31)
YELLOW_LIGHT = (249, 207, 92)
CREAM = (255, 244, 214)
INK = (45, 50, 47)
CORAL = (233, 111, 81)
VIOLET = (91, 45, 224)
MUTED = (98, 93, 115)

def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTS / name), size * S)

def draw_text(d: ImageDraw.ImageDraw, xy, text, f, fill, anchor="la"):
    d.text((xy[0] * S, xy[1] * S), text, font=f, fill=fill, anchor=anchor)

def rounded(d, box, radius, fill, outline=None, width=1):
    d.rounded_rectangle([box[0]*S, box[1]*S, box[2]*S, box[3]*S], radius=radius*S, fill=fill, outline=outline, width=width*S)

def main() -> None:
    # Фон: тёплый фирменный жёлтый с мягкими кругами.
    bg = Image.new("RGB", (W, H), YELLOW)
    pd = ImageDraw.Draw(bg)
    for y in range(H):
        t = y / max(1, H - 1)
        col = (int(YELLOW[0] + (247 - YELLOW[0]) * t), int(YELLOW[1] + (201 - YELLOW[1]) * t), int(YELLOW[2] + (64 - YELLOW[2]) * t))
        pd.line([(0, y), (W, y)], fill=col)
    d = ImageDraw.Draw(bg)
    # Декоративные окружности справа.
    d.ellipse([690*S, -190*S, 1210*S, 330*S], fill=CREAM)
    d.ellipse([770*S, 300*S, 1130*S, 660*S], fill=YELLOW_LIGHT)
    d.ellipse([720*S, 390*S, 780*S, 450*S], fill=CORAL)
    d.ellipse([648*S, 62*S, 670*S, 84*S], outline=INK, width=4*S)

    # Левая часть: текст.
    draw_text(d, (62, 54), "АНО «ФОРТУНА»  •  ОНЛАЙН-ОБУЧЕНИЕ", font("segoeuib.ttf", 16), INK)
    draw_text(d, (58, 92), "Фортуна LMS", font("segoeuib.ttf", 78), INK)
    draw_text(d, (64, 207), "Учебная платформа в вашем телефоне", font("segoeuib.ttf", 28), INK)
    draw_text(d, (64, 254), "Курсы, уроки, материалы и задания", font("segoeui.ttf", 23), (45, 50, 47, 200))

    # Плашка внизу.
    rounded(d, (62, 382, 474, 438), 28, INK)
    draw_text(d, (88, 410), "Android и iOS", font("segoeuib.ttf", 20), CREAM, anchor="lm")
    draw_text(d, (280, 410), "lms.school-fortuna.ru", font("segoeui.ttf", 19), (255, 255, 255), anchor="lm")

    # Правая часть: аккуратный мокап экрана приложения.
    px, py, pw, ph = 744, 30, 214, 440
    # тень
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([(px-6)*S, (py+8)*S, (px+pw+10)*S, (py+ph+16)*S], radius=38*S, fill=(45, 50, 47, 70))
    shadow = shadow.filter(ImageFilter.GaussianBlur(12*S))
    bg = Image.alpha_composite(bg.convert("RGBA"), shadow).convert("RGB")
    d = ImageDraw.Draw(bg)
    rounded(d, (px, py, px+pw, py+ph), 34, INK)
    rounded(d, (px+6, py+7, px+pw-6, py+ph-7), 29, (250, 249, 253))
    # Верхняя карточка LMS.
    rounded(d, (px+18, py+24, px+pw-18, py+144), 20, VIOLET)
    # Знак Ф: жёлтый квадрат + литера.
    rounded(d, (px+30, py+38, px+66, py+74), 10, YELLOW)
    draw_text(d, (px+48, py+56), "Ф", font("segoeuib.ttf", 23), INK, anchor="mm")
    draw_text(d, (px+76, py+49), "Фортуна LMS", font("segoeuib.ttf", 16), (255, 255, 255))
    draw_text(d, (px+76, py+69), "Кабинет ученика", font("segoeui.ttf", 11), (231, 222, 255))
    draw_text(d, (px+30, py+99), "Назначенные курсы", font("segoeuib.ttf", 12), (255, 255, 255))
    draw_text(d, (px+30, py+118), "и сроки доступа", font("segoeui.ttf", 10), (231, 222, 255))
    # Карточки курсов.
    def course(y: int, title: str, subtitle: str, pct: float, color):
        rounded(d, (px+18, py+y, px+pw-18, py+y+76), 16, (255, 255, 255), outline=(228, 223, 243), width=1)
        d.rounded_rectangle([(px+30)*S, (py+y+16)*S, (px+38)*S, (py+y+44)*S], radius=4*S, fill=color)
        draw_text(d, (px+48, py+y+16), title, font("segoeuib.ttf", 12), INK)
        draw_text(d, (px+48, py+y+34), subtitle, font("segoeui.ttf", 10), MUTED)
        rounded(d, (px+48, py+y+55, px+pw-30, py+y+61), 3, (237, 231, 255))
        d.rounded_rectangle([(px+48)*S, (py+y+55)*S, (px+48+(pw-78)*pct)*S, (py+y+61)*S], radius=3*S, fill=color)
    course(160, "Основы языка Java", "8 уроков  •  доступ открыт", 0.42, VIOLET)
    course(246, "Java и Spring", "72 часа  •  доступ открыт", 0.18, CORAL)
    # Нижняя навигация.
    rounded(d, (px+18, py+ph-70, px+pw-18, py+ph-16), 18, (255, 255, 255), outline=(228, 223, 243), width=1)
    for i, (label, col) in enumerate([("Кабинет", VIOLET), ("Библиотека", MUTED), ("Ответы", MUTED)]):
        cx = px + 50 + i * 57
        d.ellipse([(cx-5)*S, (py+ph-56)*S, (cx+5)*S, (py+ph-46)*S], fill=col)
        draw_text(d, (cx, py+ph-34), label, font("segoeui.ttf", 8), col, anchor="mm")

    final = bg.resize((1024, 500), Image.Resampling.LANCZOS)
    final.save(OUT / "feature_graphic_1024x500.png", "PNG", optimize=True)
    icon = Image.open(ROOT / "assets" / "branding" / "app_icon_512.png").convert("RGB")
    icon.resize((512, 512), Image.Resampling.LANCZOS).save(OUT / "play_icon_512.png", "PNG", optimize=True)
    print("store graphics generated")

if __name__ == "__main__":
    main()
