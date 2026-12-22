# Estuche de insignias (pantalla de especialidades). Uso: python gen_specialty_case.py ../../Assets/Terminal
# Las piezas que cambian de color (fieltro, parches, cinta, galones, rótulos) salen en grises: las tiñe el panel.
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1]
K = 2.25                      # píxeles por unidad de interfaz (nítido en QHD)
rng = np.random.default_rng(11)


def px(v): return int(round(v * K))


def noise(h, w, ch, cw):
    """Ruido suave: celdas de ch×cw píxeles."""
    a = rng.random((max(2, int(h / ch) + 2), max(2, int(w / cw) + 2))).astype(np.float32)
    return np.asarray(Image.fromarray(a, "F").resize((w, h), Image.BICUBIC))


def rr(h, w, x0, y0, x1, y1, r, ss=3):
    m = Image.new("L", (w * ss, h * ss), 0)
    ImageDraw.Draw(m).rounded_rectangle([x0 * ss, y0 * ss, x1 * ss - 1, y1 * ss - 1], r * ss, fill=255)
    return np.asarray(m.resize((w, h), Image.LANCZOS), np.float32) / 255


def blur(m, r):
    return np.asarray(Image.fromarray(np.clip(m * 255, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), np.float32) / 255


def over(dst, rgb, a):
    """Compone un color o imagen sobre un RGBA en coma flotante (0..1)."""
    rgb = np.asarray(rgb, np.float32)
    if rgb.max() > 1.5: rgb = rgb / 255
    a = np.clip(a, 0, 1)[..., None]
    na = a + dst[..., 3:] * (1 - a)
    dst[..., :3] = np.where(na > 1e-4, (rgb * a + dst[..., :3] * dst[..., 3:] * (1 - a)) / np.maximum(na, 1e-4), dst[..., :3])
    dst[..., 3:] = na


def save(a, name):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(f"{OUT}/{name}.png", optimize=True)


def gray(v, a): return np.dstack([v, v, v, a])


# ---------------------------------------------------------------- madera y latón
def wood(h, w):
    y = np.mgrid[0:h, 0:w][0].astype(np.float32)
    rings = 0.5 + 0.5 * np.sin(y * 0.16 + 9 * noise(h, w, 60, 620) + 1.2 * noise(h, w, 9, 260))
    fib = noise(h, w, 1.6, 150)
    pores = np.clip(noise(h, w, 1.5, 34) - 0.80, 0, 1) * 3
    t = np.clip(0.30 * rings + 0.42 * fib + 0.32 * noise(h, w, 26, 420), 0, 1)[..., None]
    c = np.array([84, 50, 30]) * (1 - t) + np.array([158, 104, 62]) * t
    return c / 255 * (1 - 0.35 * pores[..., None])


def brass(h, w):
    y = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    v = 0.80 + 0.20 * np.cos((y - 0.22) * 4.4) + 0.05 * (noise(h, w, 1.2, 90) - 0.5)
    return np.dstack([v * 0.91, v * 0.72, v * 0.38])


def plate(dst, x, y, w, h, r, screws=()):
    """Placa de latón con canto, sombra y tornillos (coordenadas de interfaz)."""
    H, W = dst.shape[:2]
    m = rr(H, W, px(x), px(y), px(x + w), px(y + h), px(r))
    over(dst, (20, 10, 5), np.roll(blur(m, px(2)), px(2), 0) * 0.6)
    over(dst, (66, 42, 18), m)
    inn = rr(H, W, px(x + 1.3), px(y + 1.3), px(x + w - 1.3), px(y + h - 1.3), px(max(1, r - 1)))
    tex = np.zeros((H, W, 3), np.float32)
    tex[px(y):px(y) + px(h), px(x):px(x) + px(w)] = brass(px(h), px(w))[:H - px(y), :W - px(x)]
    over(dst, tex, inn)
    lit = np.clip(inn - np.roll(inn, px(1.1), 0), 0, 1)
    over(dst, (255, 240, 190), lit * 0.75)
    for sx, sy in screws: screw(dst, sx, sy)


def screw(dst, x, y, r=3.6):
    H, W = dst.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    d = np.hypot(xx - px(x), yy - px(y)) / K
    over(dst, (60, 38, 16), np.clip((r + 0.9 - d) * K, 0, 1))
    over(dst, (222, 184, 104), np.clip((r - d) * K, 0, 1))
    over(dst, (255, 238, 186), np.clip((r - 1.2 - np.hypot(xx - px(x - 0.7), yy - px(y - 0.9)) / K) * K, 0, 1) * 0.6)
    slot = np.abs((xx - px(x)) * 0.6 + (yy - px(y)) * 0.8) / K
    over(dst, (74, 48, 20), np.clip((0.65 - slot) * K, 0, 1) * np.clip((r - 0.6 - d) * K, 0, 1))


# ---------------------------------------------------------------- estuche 1110×622, hueco (20,62)-(1090,602)
W, H = px(1110), px(622)
case = np.zeros((H, W, 4), np.float32)
body = rr(H, W, 0, 0, W, H, px(20))
hole = rr(H, W, px(20), px(62), px(1090), px(602), px(9))
over(case, (32, 19, 12), body)
grain = wood(H, W)
side = np.transpose(wood(W, H), (1, 0, 2))
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
edge_x = np.minimum(xx, W - 1 - xx) / px(20)
edge_y = np.where(yy < H / 2, yy / px(62), (H - 1 - yy) / px(20))
upright = np.clip((edge_y - edge_x) * 14 + 0.5, 0, 1)[..., None]   # ingletes
face = grain * (1 - upright) + side * 0.93 * upright
inner = rr(H, W, px(2.6), px(2.6), W - px(2.6), H - px(2.6), px(18))
over(case, face, inner)
over(case, (255, 214, 158), np.clip(inner - np.roll(inner, px(1.6), 0), 0, 1) * 0.55)
over(case, (20, 10, 6), np.clip(inner - np.roll(inner, -px(3), 0), 0, 1) * 0.5)
joint = np.clip(1 - np.abs(edge_y - edge_x) * 20, 0, 1) * (1 - hole)
over(case, (30, 16, 8), joint * 0.35 * inner)
lip = rr(H, W, px(16), px(58), px(1094), px(606), px(12))
over(case, (40, 22, 12), lip * 0.85)
over(case, (214, 160, 104), np.clip(lip - np.roll(lip, -px(1.4), 0), 0, 1) * 0.6)
# vaciado: solo queda la sombra que la madera arroja sobre el fieltro
keep = 1 - hole
well = np.clip(1 - blur(np.roll(hole, px(5), 0), px(13)), 0, 1) * 1.15
case[..., :3] = case[..., :3] * keep[..., None] + np.array([18, 12, 14]) / 255 * (1 - keep[..., None])
case[..., 3] = case[..., 3] * keep + np.clip(well, 0, 0.62) * (1 - keep)
for cx, cy, dx, dy in ((0, 0, 1, 1), (1110, 0, -1, 1), (0, 622, 1, -1), (1110, 622, -1, -1)):
    # cantoneras: escuadra con el vértice redondeado
    corner = np.zeros((H, W, 4), np.float32)
    x0, y0 = (3 if dx > 0 else 1110 - 3 - 46), (3 if dy > 0 else 622 - 3 - 46)
    plate(corner, x0, y0, 46, 46, 16, [(cx + dx * 12, cy + dy * 38), (cx + dx * 38, cy + dy * 12), (cx + dx * 15, cy + dy * 15)])
    u, v = (xx / K - cx) * dx, (yy / K - cy) * dy
    cut = np.clip(((np.hypot(np.maximum(49 - u, 0), np.maximum(49 - v, 0)) - 28)) * K, 0, 1)
    rim = np.clip((np.hypot(np.maximum(49 - u, 0), np.maximum(49 - v, 0)) - 29.4) * K, 0, 1)
    col = corner[..., :3] * rim[..., None] + np.array([66, 42, 18]) / 255 * (1 - rim[..., None])
    over(case, col, corner[..., 3] * cut)
save(case, "case")

title = np.zeros((px(46), px(286), 4), np.float32)
plate(title, 2, 2, 282, 38, 6, [(13, 21), (273, 21)])
save(title, "plate")

# ---------------------------------------------------------------- fieltro (tesela continua, gris)
n = 640
f = np.zeros((n, n), np.float32)
for _ in range(5200):                                 # fibras sueltas
    x, y = rng.integers(0, n, 2); a = rng.random() * 6.283; L = rng.integers(8, 26); s = rng.normal(0, 0.05)
    bend = rng.normal(0, 0.05)
    for i in range(L):
        f[int(y) % n, int(x) % n] += s
        x += np.cos(a); y += np.sin(a); a += bend
wrap = np.tile(f + rng.normal(0, 0.028, (n, n)), (3, 3))
soft = np.asarray(Image.fromarray(np.clip(wrap * 255 + 128, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)), np.float32) / 255 - 0.5
soft = soft[n:2 * n, n:2 * n]
v = np.clip(0.86 + soft * 0.95, 0, 1)
save(gray(v, np.ones_like(v)), "felt")

# ---------------------------------------------------------------- parches (gris), 288 px
S = 288
q = S * 2
yy, xx = (np.mgrid[0:q, 0:q].astype(np.float32) + 0.5 - q / 2) / (q / 2)
rad, ang = np.hypot(xx, yy), np.arctan2(yy, xx)


def half(a): return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "RGBA").resize((S, S), Image.LANCZOS), np.float32) / 255


r0, r1 = 0.80, 0.955
u = np.clip((rad - r0) / (r1 - r0), 0, 1)
bump = np.sqrt(np.clip(1 - (2 * u - 1) ** 2, 0, 1))
turns = 92
stitch = 0.5 + 0.5 * np.sin(ang * turns + u * 2.6)
light = 0.5 - 0.5 * np.sin(ang + 0.7) * (2 * u - 1)      # canto iluminado desde arriba a la izquierda
val = 0.42 + 0.36 * bump + 0.20 * stitch * bump + 0.16 * (light - 0.5)
wob = r1 + 0.008 * np.sin(ang * turns + 2.6)
save(half(gray(val, np.clip((wob - rad) * q / 2, 0, 1) * np.clip((rad - r0) * q / 2, 0, 1))), "patch_rim")

d = (xx + yy) * q / 2
tw = 0.5 + 0.5 * np.sin(d * 0.62)
cross = 0.5 + 0.5 * np.sin((xx - yy) * q / 2 * 0.9 + np.floor(d * 0.62 / 6.283) * 2.2)
val = 0.80 + 0.13 * tw + 0.05 * cross + 0.05 * (noise(q, q, 3, 3) - 0.5)
val *= 1 - 0.30 * np.clip((rad - 0.66) / 0.16, 0, 1) ** 2
save(half(gray(val, np.clip((0.84 - rad) * q / 2, 0, 1))), "patch_twill")

# galones de satén: 1 a 4 (gris); el contorno bordado va incluido
for count in range(1, 5):
    a_all = np.zeros((q, q), np.float32); v_all = np.zeros((q, q), np.float32)
    pitch, thick = 0.225 if count > 1 else 0, 0.072
    for i in range(count):
        cy = (i - (count - 1) / 2) * pitch - 0.09
        slope, reach = 0.52, 0.44
        c = np.sqrt(1 + slope ** 2)
        dist = np.abs(yy - cy - slope * np.abs(xx)) / c
        ends = reach - np.abs(xx)
        m = np.minimum(thick - dist, ends)
        along = (np.abs(xx) * c + (yy - cy) * 0.2) * q / 2
        val = 0.66 + 0.34 * np.sqrt(np.clip(1 - (dist / thick) ** 2, 0, 1)) - 0.14 * (0.5 + 0.5 * np.sin(along * 0.95))
        val = np.where(m < 0.016, 0.26, val)
        a = np.clip((m + 0.012) * q / 2, 0, 1)
        v_all = val * a + v_all * (1 - a); a_all = np.maximum(a_all, a)
    save(half(gray(v_all, a_all)), f"chevron_{count}")

# ---------------------------------------------------------------- cinta de canutillo (gris): u a lo largo, v a lo ancho
w, h = 64, 64
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
rib = 0.5 + 0.5 * np.sin(xx * 2 * np.pi / 8)
v = 0.80 + 0.17 * rib
e = np.minimum(yy, h - 1 - yy)
v = np.where(e < 5, 0.62 + 0.2 * (0.5 + 0.5 * np.sin(xx * 2 * np.pi / 8 + 1.5)), v) * (1.05 - 0.13 * yy / h)
save(gray(v, np.clip(e + 0.5, 0, 1)), "ribbon")

# ---------------------------------------------------------------- rótulo de tela 192×66 (gris) con pespunte
w, h = px(192), px(66)
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
m = rr(h, w, 0, 0, w, h, px(5))
tw = 0.5 + 0.5 * np.sin((xx + yy) * 0.9)
v = 0.82 + 0.09 * tw + 0.07 * (noise(h, w, 2, 2) - 0.5)
e = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)) / K
v *= 0.70 + 0.30 * np.clip(e / 2.2, 0, 1)
v += 0.07 * np.clip(1 - np.abs(yy / K - 2.4), 0, 1)
im = Image.fromarray((np.clip(gray(v, m), 0, 1) * 255).astype(np.uint8), "RGBA")


def dashes(dr, x0, y0, x1, y1, step, length, col, wd):
    L = np.hypot(x1 - x0, y1 - y0); n = int(L / step)
    for i in range(n):
        a, b = (i + 0.5) * L / n - length / 2, (i + 0.5) * L / n + length / 2
        dr.line([x0 + (x1 - x0) * a / L, y0 + (y1 - y0) * a / L, x0 + (x1 - x0) * b / L, y0 + (y1 - y0) * b / L], fill=col, width=wd)


def frame_stitch(im, m, col, shade, step=7.0, length=4.2):
    dr = ImageDraw.Draw(im, "RGBA"); w, h = im.size
    for off, c in ((1.0, shade), (0, col)):
        a, b, x1, y1 = px(m), px(m + off), w - px(m), h - px(m) + px(off)
        dashes(dr, a + px(3), b, x1 - px(3), b, step * K, length * K, c, px(1.3))
        dashes(dr, a + px(3), y1, x1 - px(3), y1, step * K, length * K, c, px(1.3))
        dashes(dr, a, b + px(3), a, y1 - px(3), step * K, length * K, c, px(1.3))
        dashes(dr, x1, b + px(3), x1, y1 - px(3), step * K, length * K, c, px(1.3))


frame_stitch(im, 5, (255, 255, 255, 235), (60, 60, 60, 120))
im.save(f"{OUT}/tape.png", optimize=True)

# ---------------------------------------------------------------- fichas de cartulina con sombra propia y chinchetas
def paper(w0, h0, name):
    M = 10                                            # margen para la sombra
    w, h = px(w0 + 2 * M), px(h0 + 2 * M)
    c = np.zeros((h, w, 4), np.float32)
    m = rr(h, w, px(M), px(M), px(M + w0), px(M + h0), px(4))
    over(c, (16, 8, 6), np.roll(blur(m, px(3)), px(3), 0) * 0.55)
    t = 0.55 * noise(h, w, 170, 170) + 0.25 * noise(h, w, 40, 40) + 0.20 * noise(h, w, 2, 5)
    tone = np.array([240, 226, 194]) * t[..., None] + np.array([252, 243, 220]) * (1 - t[..., None])
    over(c, tone / 255, m)
    e = blur(m, px(7))
    over(c, (150, 104, 56), np.clip(1 - e, 0, 1) * m * 0.55)
    over(c, (255, 252, 238), np.clip(m - np.roll(m, px(1), 0), 0, 1) * 0.8)
    over(c, (92, 60, 32), np.clip(m - np.roll(m, -px(1), 0), 0, 1) * 0.5)
    for x in (M + 13, M + w0 - 13): screw(c, x, M + 12, 4.4)
    save(c, name)


paper(516, 254, "sheet_a")
paper(266, 254, "sheet_b")

# ---------------------------------------------------------------- peana torneada 124×40 con placa
w, h = 124, 42
SS = 3
im = Image.new("RGBA", (px(w) * SS, px(h) * SS)); dr = ImageDraw.Draw(im)
def el(cx, cy, rx, ry, col): dr.ellipse([(cx - rx) * K * SS, (cy - ry) * K * SS, (cx + rx) * K * SS, (cy + ry) * K * SS], fill=col)
def band(cy0, cy1, rx, ry, a, b):
    steps = 60
    for i in range(steps):
        t = i / (steps - 1); el(62, cy1 + (cy0 - cy1) * t, rx, ry, tuple(int(a[j] + (b[j] - a[j]) * t) for j in range(3)) + (255,))
el(62, 27, 60, 14.5, (32, 19, 12, 255))
band(22, 26, 58.5, 13, (70, 40, 23), (112, 70, 40))
el(62, 20, 58.5, 13, (150, 98, 58, 255))
el(62, 19.4, 52, 11, (52, 30, 18, 255))
band(14, 19, 51, 10.6, (92, 55, 32), (128, 80, 47))
el(62, 13.4, 51, 10.6, (172, 116, 70, 255))
el(62, 13.4, 47, 9.4, (146, 95, 56, 255))
for i in range(5): dr.arc([(62 - 40 + i * 8) * K * SS, (13.4 - 7.6 + i * 1.5) * K * SS, (62 + 40 - i * 8) * K * SS, (13.4 + 7.6 - i * 1.5) * K * SS], 0, 360, fill=(120, 76, 44, 150), width=3)
im.resize((px(w), px(h)), Image.LANCZOS).save(f"{OUT}/plinth.png", optimize=True)
print("ok")
