"""Regenera los iconos y el logo de arranque con Python y Pillow."""
from math import cos, sin, pi
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "Assets" / "Branding"
INK = "#180e11"
GOLD = "#ffcc35"
BG = "#16243d"
AA = 3
SIZE = 1024 * AA


def resize(image, side):
    return image.resize((side, side), Image.Resampling.LANCZOS)


def soldier():
    im = Image.new("RGBA", (SIZE, SIZE))
    draw = ImageDraw.Draw(im)

    def oval(box, color, width=0):
        draw.ellipse(tuple(v * AA for v in box), color, INK, width * AA)

    def shape(color, *pts):
        draw.polygon([(round(x * AA), round(y * AA)) for x, y in pts], color)

    def stroke(color, width, *pts):
        draw.line([(x * AA, y * AA) for x, y in pts], color, width * AA, joint="curve")

    # Cara, pelo y oreja
    oval((152, 270, 872, 948), INK)
    oval((233, 352, 833, 909), "#c16942")
    oval((305, 370, 833, 879), "#f29e65")
    shape("#b65d36", (292, 734), (282, 470), (836, 426), (833, 542))
    shape(INK, (149, 524), (456, 457), (398, 601), (354, 585),
          (338, 703), (206, 749), (154, 687))
    shape("#693720", (183, 559), (385, 517), (327, 588), (305, 672), (226, 676))
    oval((125, 615, 345, 837), "#eb925c", 34)
    oval((200, 677, 301, 777), "#bd5f35")
    oval((206, 710, 300, 783), "#d97b49")
    # Mirada hacia la derecha
    for x, y, w in [(523, 663, 75), (777, 627, 48)]:
        oval((x-w, y-87, x+w, y+87), "#fff7db")
        oval((x-w//2, y-87, x+w, y+87), INK)
        oval((x-10, y-52, x+16, y-26), "white")
    shape(INK, (427, 554), (462, 519), (634, 593), (615, 636))
    shape(INK, (700, 588), (827, 501), (842, 547), (718, 627))
    stroke(INK, 19, (610, 814), (649, 791), (702, 786), (729, 800))
    # Casco de acero con luces y sombras en franjas
    helmet = Image.new("RGBA", im.size)
    draw = ImageDraw.Draw(helmet)
    oval((80, 68, 907, 820), INK)
    oval((122, 110, 865, 778), "#536339")
    oval((180, 110, 865, 695), "#909c54")
    oval((315, 116, 844, 546), "#b8bf65")
    stroke("#e6df87", 27, (260, 304), (299, 249), (352, 205), (404, 180))
    shape(0, (0, 569), (1024, 412), (1024, 1024), (0, 1024))
    shape(INK, (45, 505), (83, 470), (407, 416), (874, 354), (943, 374),
          (963, 450), (928, 478), (472, 530), (103, 604), (56, 591))
    shape("#667741", (88, 519), (439, 452), (891, 391), (912, 436),
          (470, 487), (94, 563))
    shape("#d4d67b", (352, 471), (891, 391), (899, 406))
    for radius, color in [(143, INK), (99, GOLD)]:
        points = []
        for i in range(10):
            angle = pi * (i / 5 - 0.55)
            r = radius if i % 2 == 0 else radius * 0.49
            points.append((611 + r*cos(angle), 284 + r*sin(angle)))
        shape(color, *points)
    im.alpha_composite(helmet)
    return im


def background():
    im = Image.new("RGBA", (SIZE, SIZE), "#236281")
    draw = ImageDraw.Draw(im)
    for i in range(16):
        angles = [pi * (i + t) / 8 for t in (0, 0.52)]
        draw.polygon([(SIZE/2, SIZE/2)] + [
            (SIZE*(0.5+cos(a)), SIZE*(0.5+sin(a))) for a in angles
        ], "#34859c")
    return im


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    face = soldier()
    bg = background()
    resize(bg, 432).convert("RGB").save(OUT / "android_bg_432.png")
    fg = Image.new("RGBA", (432, 432))
    fg.alpha_composite(resize(face, 304), (64, 64))
    fg.save(OUT / "android_fg_432.png")
    splash = Image.new("RGB", (1152, 648), BG)
    logo = resize(face, 256)
    logo.save(OUT / "soldier.png")
    splash.paste(logo, (448, 196), logo)
    splash.save(OUT / "splash.png")

    bg.alpha_composite(face)
    mask = Image.new("L", bg.size)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, SIZE-1, SIZE-1), 216*AA, 255)
    bg.putalpha(mask)
    draw = ImageDraw.Draw(bg)
    draw.rounded_rectangle((0, 0, SIZE-1, SIZE-1), 216*AA, outline=BG, width=30*AA)
    icon = resize(bg, 1024)
    icon.save(OUT / "icon.png")
    for side in (192, 256, 512):
        resize(icon, side).save(OUT / f"icon_{side}.png")
    icon.save(OUT / "icon.ico", sizes=[(n, n) for n in (16, 24, 32, 48, 64, 128, 256)])


if __name__ == "__main__":
    main()
