"""Archivo: estantería militar con libros y cajas, dos archivadores, carpetas y flexo. Capas vivas: libro, carpetas, cajón y luz."""
from kit import *

MANILA = (CREAM[1], CREAM[2], CREAM[3], CREAM[4], WOOD[3])
BROWN = (CREAM[2], CREAM[3], CREAM[4], WOOD[3], WOOD[4])
BRASS = (GOLD[1], GOLD[2], GOLD[3])


def quad(*p):
    return "M" + "L".join(f"{x:g} {y:g}" for x, y in p) + "Z"


def tilt(x, y, c, body):
    """Dibujo tumbado sobre la cara de arriba: al bajar se va hacia la derecha."""
    return group(body, f'transform="matrix(1 0 {c} 1 {x} {y})"')


# ---- estantería ----
FX, FR, FT, FB = 60, 240, 66, 350          # cara de delante
IX, IR = 73, 227                           # hueco
SHELVES = ((122, 187), (201, 262), (276, 335))   # techo y suelo de cada balda


def book(x, base, w, h, c, kind=0, lean=0.0):
    """Lomo de pie sobre `base`; `lean` en grados, girando sobre la esquina de abajo."""
    y = base - h
    o = rect(x, y, w, h, c[1], 2.5, DET)
    o += flat(f"M{x+1.5} {y+3}h{w*.24:.1f}v{h-4.5}h{-w*.24:.1f}Z", c[0]) + flat(f"M{x+w*.74:.1f} {y+1.5}h{w*.26-1.5:.1f}v{h-3}h{1.5-w*.26:.1f}Z", c[2])
    if kind == 0:                          # etiqueta clara
        o += rect(x + 1.5, y + h * .3, w - 3, h * .26, CREAM[1], 0, 0) + line(f"M{x+w*.3:.1f} {y+h*.43:.1f}h{w*.4:.1f}", CREAM[4], 2)
    elif kind == 1:                        # dos nervios dorados
        for f in (.16, .76):
            o += line(f"M{x+1.5} {y+h*f:.1f}h{w-3}", GOLD[1], 3.2, extra='stroke-linecap="butt"')
    else:                                  # franja ancha oscura
        o += flat(f"M{x+1.5} {y+h*.62:.1f}h{w-3}v{h*.18:.1f}h{3-w}Z", c[3]) + line(f"M{x+1.5} {y+h*.17:.1f}h{w-3}", c[3], 2.4, extra='stroke-linecap="butt"')
    o += rect(x, y, w, h, "none", 2.5, DET)
    if lean:
        px = x + (w if lean > 0 else 0)
        o = group(o, f'transform="rotate({lean} {px} {base})"')
    return o


def box(x, base, w, h):
    y = base - h
    o = rect(x, y + 6, w, h - 6, BROWN[1], 2, DET) + flat(f"M{x+w-8} {y+8}h6.5v{h-9.5}h-6.5Z", BROWN[2])
    o += rect(x - 2, y, w + 4, 12, BROWN[0], 2.5, DET) + flat(f"M{x+1.5} {y+13.6}h{w-3}v4h{3-w}Z", BROWN[3], .6)
    return o + rect(x + w / 2 - 11, y + 20, 22, 8, CREAM[1], 2, 1.8)


def shelf_unit():
    o = path(quad((46, 32), (FX, FT), (FX, FB), (46, 318)), WOOD[3], SIL)
    o += flat(quad((48.5, 43), (53, 53), (53, 329), (48.5, 319)), WOOD[2], .8)
    o += path(quad((46, 32), (224, 32), (FR, FT), (FX, FT)), WOOD[0], SIL)
    o += flat(quad((50, 34.5), (222, 34.5), (225, 41), (53, 41)), CREAM[2], .45) + flat(quad((59, 57), (233, 57), (236, 63.5), (62, 63.5)), WOOD[1], .7)
    o += rect(FX, FT, FR - FX, FB - FT, WOOD[1], 3, SIL)
    o += flat(f"M{FX+2.5} {FT+2.5}h{FR-FX-5}v5h{FX-FR+5}Z", WOOD[0]) + flat(f"M{FX+2.5} {FT+2.5}h4.5V{FB-2.5}h-4.5Z", WOOD[0], .8)
    o += flat(f"M{FR-7} {FT+8}h4.5V{FB-2.5}h-4.5Z", WOOD[2]) + flat(f"M{FX+2.5} {FB-7}h{FR-FX-5}v4.5h{FX-FR+5}Z", WOOD[2])
    o += line("M67 46C111 42 136 52 193 47M113 53Q167 49 216 53", WOOD[2], 1.6, .26)
    for y, x, w in ((194, 82, 57), (269, 123, 38), (342, 91, 48)):
        o += line(f"M{x} {y}q28 -2 {w} 0t{w} 0", WOOD[3], 1.5, .28)
    for i, (a, b) in enumerate(SHELVES):
        w = IR - IX
        o += rect(IX, a, w, b - a, WOOD[4], 0, 0)
        o += flat(quad((IR - 9, a), (IR, a), (IR, b), (IR - 9, b - 12)), WOOD[3])       # pared de la derecha
        o += flat(quad((IX, b - 12), (IR - 9, b - 12), (IR, b), (IX, b)), WOOD[2])       # suelo de la balda
        o += flat(f"M{IX} {a}h{w}v9h{-w}Z", INK, .38)
        o += f"%{i}%" + rect(IX, a, w, b - a, "none", 1, PART)
    return o


def contents():
    b = [s[1] - 7 for s in SHELVES]
    top = book(77, b[0], 13, 44, STEEL) + book(90, b[0], 11, 50, RED, 1) + box(105, b[0], 36, 34)
    top += book(145, b[0], 16, 55, NAVY, 2) + book(161, b[0], 13, 46, CREAM, 2) + book(174, b[0], 14, 50, STEEL, 1)
    top += book(188, b[0], 13, 41, MANILA, 2) + book(202, b[0], 13, 49, BROWN, 0, 7)
    mid = book(77, b[1], 15, 51, NAVY, 0) + book(92, b[1], 13, 44, BROWN, 2) + book(105, b[1], 14, 48, STEEL, 1)
    mid += book(139, b[1], 12, 43, CREAM, 2) + box(155, b[1], 35, 33) + book(194, b[1], 13, 50, STEEL, 0) + book(207, b[1], 13, 45, NAVY, 2)
    low = book(77, b[2], 14, 48, RED, 2) + book(91, b[2], 12, 42, CREAM, 2) + book(110, b[2], 13, 47, STEEL, 0, -8)
    low += box(127, b[2], 35, 33) + book(166, b[2], 14, 49, MANILA, 1) + book(180, b[2], 15, 44, NAVY, 0) + book(195, b[2], 12, 50, BROWN, 1) + book(207, b[2], 13, 43, BROWN, 2)
    return top, mid, low


# ---- archivadores ----
CT, CB = 184, 350                         # cara de delante: canto de arriba y suelo
BACK = 104                                # canto de atrás de la cara de arriba


def back_x(x):
    return x - 24 - (x - 248) / 214 * 8


def drawer(x, y, w, h):
    o = rect(x, y, w, h, STEEL[1], 4, DET) + flat(f"M{x+3} {y+1.8}h{w-6}v4h{6-w}Z", STEEL[0]) + flat(f"M{x+3} {y+h-6}h{w-6}v4.2h{6-w}Z", STEEL[2])
    cx = x + w / 2
    o += rect(cx - 15, y + 6, 30, 10, CREAM[1], 2, 2)
    return o + rect(cx - 13, y + 21, 26, 8, STEEL[3], 3, 2) + rect(cx - 12, y + 22, 24, 3, STEEL[0], 1, 0)


def cabinet(x, w, opened):
    r = x + w
    o = path(quad((back_x(x), BACK), (back_x(r), BACK), (r, CT), (x, CT)), STEEL[1], SIL)
    o += flat(quad((back_x(x) + 3, BACK + 2.5), (back_x(r) - 1, BACK + 2.5), (back_x(r) + 2, BACK + 10), (back_x(x) + 6, BACK + 10)), STEEL[0])
    o += rect(x, CT, w, CB - CT, STEEL[2], 3, SIL) + flat(f"M{x+2.5} {CT+2.5}h{w-5}v4h{5-w}Z", STEEL[0])
    o += flat(f"M{r-6.5} {CT+7}h4V{CB-2.5}h-4Z", STEEL[3]) + flat(f"M{x+2.5} {CB-6}h{w-5}v3.5h{5-w}Z", STEEL[3])
    for i in range(4):
        y = CT + 8 + i * 38.5
        if i == 0 and opened:
            o += rect(x + 7, y, w - 14, 35, "#1f2c3a", 4, DET)
        else:
            o += drawer(x + 7, y, w - 14, 35)
    return o


C1, C2, CW = 248, 358, 104
PANEL = (252, 226, 104, 40)               # frente del cajón abierto, ya adelantado


def open_drawer():
    x, y, w, h = PANEL
    o = flat(f"M{C1+4} {y+h}h{CW-8}v9h{8-CW}Z", INK, .34)
    o += path(quad((257, 197), (343, 197), (353, y + 6), (255, y + 6)), "#2a3a4a", DET)
    return o


def pile():
    """Tres carpetas apiladas; la de arriba, con el sello en dos líneas."""
    def folder(dx, dy, c, tab):
        return group(path(f"M{tab} 0l3 -6h22l3 6V4H{tab}Z", c[1], DET) + path("M0 0H84V50H0Z", c[1], DET) + flat("M1.5 1.5H82.5V6H1.5Z", c[0]) +
                     flat("M1.5 45H82.5V48.5H1.5Z", c[2]), f'transform="translate({dx} {dy})"')
    f = folder(8, 14, CREAM, 50) + folder(3, 7, GOLD, 34) + folder(0, 0, CREAM, 6)
    s = rect(-37, -18, 74, 36, "none", 4, 3.2, RED[2]) + text(0, -7.6, "ALTO", 14, RED[2], TEXT, spacing=1.2) + \
        text(0, 7.6, "SECRETO", 12.6, RED[2], TEXT)
    return tilt(243, 114, .3, flat("M4 8H97V68H8Z", INK, .2) + f + group(s, 'transform="translate(42 27.5) rotate(-4)"'))


def red_folder():
    o = flat("M3 6H54V49H6Z", INK, .22) + path("M0 0H48V45H0Z", RED[2], DET) + path("M0 0H48V38H0Z", RED[1], DET) + flat("M1.5 1.5H46.5V5.5H1.5Z", RED[0]) + flat("M1.5 33H46.5V36.5H1.5Z", RED[2])
    p = rect(-12, -11.5, 24, 23, "#fff", 1, 2.4) + rect(-8.5, -8.5, 17, 14, STEEL[0], 0, 0) + \
        flat("M-7 5.5C-7 .5 -3 -.5 0 -.5S7 .5 7 5.5Z", WOOD[3]) + circle(0, -3.4, 3.4, WOOD[0], 0)
    return tilt(353, 129, .36, o + group(p, 'transform="translate(24 20) rotate(7)"'))


# ---- flexo ----
HEAD = 'transform="translate(384 58) rotate(30)"'


def lamp():
    o = ellipse(426, 126, 17, 7, INK, 0, extra='opacity=".25"')
    o += path("M408 119v4a16 6.5 0 0 0 32 0v-4Z", BRASS[2], DET) + ellipse(424, 119, 16, 6.5, BRASS[1], DET) + ellipse(421, 117.6, 8, 2.4, BRASS[0], 0)
    arm = "M424 117C450 88 446 22 401 29"
    o += line(arm, INK, 11) + line(arm, BRASS[1], 5.4) + line("M427 111C446 84 441 34 408 31", BRASS[0], 1.8)
    h = path("M-25 0C-25 -21 -14 -31 0 -31S25 -21 25 0Z", BRASS[1], PART) + flat("M-22 -3C-21 -19 -12 -28 -2 -28.5C-10 -23 -13 -13 -13 -3Z", BRASS[0]) + \
        flat("M22.5 -3C21 -18 14 -26 6 -28C12 -20 13 -12 12 -3Z", BRASS[2])
    h += path("M-8 -30v-6a8 5 0 0 1 16 0v6Z", BRASS[2], DET) + ellipse(0, 0, 25, 8.5, GOLD[1], PART) + ellipse(0, .6, 20, 5.4, "#fff0d6", 0) + ellipse(-1, 1, 11, 3.4, "#fff", 0)
    return o + group(h, HEAD)


def light():
    """Haz del flexo y mancha de luz sobre los archivadores (capa: el juego regula su fuerza)."""
    g = '<linearGradient id="hz" x1="384" y1="60" x2="340" y2="172" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#fff2d6" stop-opacity=".46"/><stop offset="1" stop-color="#ffebce" stop-opacity="0"/></linearGradient>'
    g += '<radialGradient id="pool"><stop stop-color="#fff2d6" stop-opacity=".48"/><stop offset="1" stop-color="#fff2d6" stop-opacity="0"/></radialGradient>'
    g += '<radialGradient id="bulb"><stop stop-color="#fff5dc" stop-opacity=".32"/><stop offset="1" stop-color="#fff5dc" stop-opacity="0"/></radialGradient>'
    return g + ellipse(384, 59, 34, 22, "url(#bulb)", 0) + flat("M364 48L253 140A88 35 0 0 0 428 148L404 70C396 73 370 59 364 48Z", "url(#hz)") + ellipse(341, 143, 88, 35, "url(#pool)", 0)


# ---- capas ----
def drawer_folder(x, y, w, c, tab, paper):
    """Carpeta de pie dentro del cajón. El frente del cajón le tapa la parte de abajo."""
    o = path(f"M{x+12} {y+8}l1 -9h{w-34}l1 9Z", "#fff", 2.4) if paper else ""
    o += path(f"M{x} {y+56}V{y+6}h{tab}l4 -7h22l4 7H{x+w}V{y+56}Z", c[1], DET)
    return o + flat(f"M{x+1.5} {y+7.5}h{w-3}v4h{3-w}Z", c[0]) + line(f"M{x+tab+9} {y+3.4}h12", c[3], 2)


body = shadow(262, 350, 226, 22) + path(quad((224, BACK), (back_x(462) - 4, BACK), (455, CT), (455, CB), (224, CB)), INK, 0) + cabinet(C2, CW, False) + cabinet(C1, CW, True)
body += flat(f"M{C1+CW+2} {CT}h{C2-C1-CW-4}V{CB}h{C1+CW+4-C2}Z", INK) + open_drawer() + pile() + red_folder() + lamp()
unit = shelf_unit()
for i, c in enumerate(contents()):
    unit = unit.replace(f"%{i}%", c)
body += unit + plate(72, 76, 156, 35, "ARCHIVO", 23.5, spacing=1)

if __name__ == "__main__":
    from concurrent.futures import ThreadPoolExecutor
    x, y, w, h = PANEL
    jobs = [("archive", body, 519, 400), ("archive_libro", book(5, 57, 16, 49, RED, 1), 26, 62),
            ("archive_cajon", drawer(x, y, w, h), w + 8, h + 8, 1.5, x - 4, y - 4), ("archive_luz", light(), 200, 150, 1.5, 240, 36)]
    for i, a in enumerate(((258, 190, 84, GOLD, 8, False), (257, 197, 88, RED, 46, True), (256, 204, 92, MANILA, 16, True))):
        jobs.append((f"archive_carpeta{i+1}", drawer_folder(*a), 106, 68, 1.5, 250, a[1] - 8))
    with ThreadPoolExecutor(4) as pool:        # un navegador por capa, de cuatro en cuatro
        list(pool.map(lambda j: render(*j), jobs))
