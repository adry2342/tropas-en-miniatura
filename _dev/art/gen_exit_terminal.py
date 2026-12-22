# Cartel de SALIDA (vuelve al menú).
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
OUT, FONTS = sys.argv[1], sys.argv[2]
K = 2
def k(v): return int(round(v * K))

# ------------------------------------------------ cartel de salida 200×84 (coords de la sala)
W, H = 200, 84
img = Image.new("RGBA", (k(W), k(H)), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
# soportes al techo
for x in (40, 160):
    d.rectangle([k(x - 2), 0, k(x + 2), k(14)], fill=(50, 56, 64, 255))
# halo verde
glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
ImageDraw.Draw(glow).rounded_rectangle([k(6), k(12), k(W - 6), k(H - 6)], radius=k(8), fill=(40, 255, 120, 120))
img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(k(6))))
d = ImageDraw.Draw(img)
d.rounded_rectangle([k(10), k(14), k(W - 10), k(H - 10)], radius=k(6), fill=(36, 42, 48, 255))
d.rounded_rectangle([k(14), k(18), k(W - 14), k(H - 14)], radius=k(4), fill=(18, 160, 80, 255))
# brillo interior (luz desde dentro)
pan = Image.new("RGBA", img.size, (0, 0, 0, 0))
ImageDraw.Draw(pan).rounded_rectangle([k(20), k(22), k(W - 20), k(40)], radius=k(3), fill=(140, 255, 180, 70))
img.alpha_composite(pan.filter(ImageFilter.GaussianBlur(k(3))))
d = ImageDraw.Draw(img)
# pictograma: persona corriendo hacia una puerta (genérico) + flecha izquierda
ink = (235, 255, 240, 255)
# puerta
d.rectangle([k(24), k(26), k(44), k(62)], outline=ink, width=k(2.5))
# figura
cx, cy = 58, 34
d.ellipse([k(cx - 4), k(cy - 8), k(cx + 4), k(cy)], fill=ink)
d.line([(k(cx), k(cy + 1)), (k(cx - 3), k(cy + 14))], fill=ink, width=k(4))              # tronco
d.line([(k(cx - 3), k(cy + 14)), (k(cx - 11), k(cy + 22)), (k(cx - 14), k(cy + 21))], fill=ink, width=k(3.5))
d.line([(k(cx - 3), k(cy + 14)), (k(cx + 4), k(cy + 20)), (k(cx + 3), k(cy + 28))], fill=ink, width=k(3.5))
d.line([(k(cx - 1), k(cy + 4)), (k(cx - 9), k(cy + 8))], fill=ink, width=k(3))
d.line([(k(cx - 1), k(cy + 4)), (k(cx + 7), k(cy + 9))], fill=ink, width=k(3))
f = ImageFont.truetype(f"{FONTS}/Cinzel.ttf", k(19)); f.set_variation_by_name("Bold")
d.text((k(122), k(37)), "SALIDA", font=f, fill=ink, anchor="mm")
fs = ImageFont.truetype(f"{FONTS}/ShareTechMono.ttf", k(10))
d.text((k(122), k(54)), "◄ MENÚ PRINCIPAL", font=fs, fill=(200, 255, 215, 255), anchor="mm")
img.resize((W, H), Image.LANCZOS).save(f"{OUT}/exit_sign.png")
