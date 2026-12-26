"""Mesa táctica: mueble, pantalla holográfica y fichas. Las fichas, flechas y banderines son capas aparte (los mueve table_life.gd)."""
from kit import *

W, H = 827, 487
# Esquinas del tablero de la mesa (cara de arriba) y de la pantalla, vistas desde delante y algo por encima
TOP = ((84, 78), (739, 78), (787, 316), (36, 316))
SCR = ((108, 98), (715, 98), (751, 290), (72, 290))


def quad(p):
    return "M" + "L".join(f"{x} {y}" for x, y in p) + "Z"


def at(u, v):
    """Punto de la pantalla: u, v de 0 a 1 (izquierda-derecha, fondo-frente)."""
    (ax, ay), (bx, by), (cx, cy), (dx, dy) = SCR
    l, r = ax + (dx - ax) * v, bx + (cx - bx) * v
    return l + (r - l) * u, ay + (dy - ay) * v


def curve(pts, close=True):
    """Curva suave que pasa por los puntos (u, v)."""
    p = [at(*q) for q in pts]
    n, d = len(p), f"M{p[0][0]:.1f} {p[0][1]:.1f}"
    for i in range(n if close else n - 1):
        a, b, c, e = (p[(i + k) % n] if close else p[max(0, min(n - 1, i + k))] for k in (-1, 0, 1, 2))
        d += f"C{b[0]+(c[0]-a[0])/6:.1f} {b[1]+(c[1]-a[1])/6:.1f} {c[0]-(e[0]-b[0])/6:.1f} {c[1]-(e[1]-b[1])/6:.1f} {c[0]:.1f} {c[1]:.1f}"
    return d + ("Z" if close else "")


def hill(u, v, ru, rv, rings, seed):
    """Colina en curvas de nivel: cada anillo, más claro que el de fuera."""
    import math
    rnd = random.Random(seed)
    wob = [rnd.uniform(.82, 1.16) for _ in range(9)]
    tones = ["#2a7672", "#368a83", "#4da096", "#74bbac"]
    o = ""
    for k in range(rings):
        f = 1 - k / rings * .92
        pts = [(u + math.cos(a * math.tau / 9) * ru * f * wob[a], v + math.sin(a * math.tau / 9) * rv * f * wob[(a + k) % 9 if k else a]) for a in range(9)]
        o += path(curve(pts), tones[min(k, 3)], 2.2, "#9fdccc", f'stroke-opacity="{.45+.15*k:.2f}"')
    return o


def leg(x0, x1, side):
    """Pata maciza de acero: cara de frente y canto de fuera en sombra."""
    o = path(f"M{x0} 340H{x1}V398H{x0}Z", STEEL[2]) + flat(f"M{x0+3} 342h7v54h-7Z", STEEL[0], .7) + flat(f"M{x1-12} 342h10v54h-10Z", STEEL[3], .9)
    # Nervio central
    c = (x0 + x1) / 2
    o += rect(c - 13, 340, 26, 58, STEEL[1], 0, DET) + flat(f"M{c-10} 342h5v54h-5Z", STEEL[0], .8)
    # Zapata que apoya en el suelo
    return o + path(f"M{x0-12} 398H{x1+12}L{x1+18} 414H{x0-18}Z", STEEL[1], PART) + flat(f"M{x0-10} 400.500H{x1+10}l1.500 3H{x0-11.5}Z", STEEL[0], .85) + flat(f"M{x0-15} 409H{x1+15}l1 3H{x0-16}Z", STEEL[3], .7)


def drawer(x, y, w, h):
    """Cajón ancho para planos, con tirador hundido."""
    c = x + w / 2
    return rect(x, y, w, h, NAVY[1], 4, DET) + flat(f"M{x+4} {y+2}h{w-8}v3.500h{8-w}Z", NAVY[0], .75) + flat(f"M{x+4} {y+h-5}h{w-8}v3h{8-w}Z", NAVY[2]) + \
        rect(c - 26, y + h / 2 - 4.5, 52, 9, INK, 4.5, 0) + flat(f"M{c-22} {y+h/2+1.5}h44v2.500h-44Z", STEEL[1], .9)


def furniture():
    o = shadow(412, 410, 376, 44, .42)
    # Fondo en sombra entre las patas y mueble de planos en el centro
    o += path("M96 336H731V396H96Z", NAVY[4], PART)
    o += path("M222 336H605V404H222Z", NAVY[2], SIL)
    for r in range(2):
        for x, w in ((230, 180), (417, 180)):
            o += drawer(x, 352 + r * 25, w, 22)
    o += path("M214 401H613V412H214Z", NAVY[3], PART)
    o += leg(84, 164, -1) + leg(663, 743, 1)
    # Toma de la manguera que llega del terminal
    o += rect(757, 371, 25, 34, NAVY[1], 5, DET) + flat("M760 373.500h19v4h-19Z", NAVY[0], .8) + line("M743 388H757", INK, 12) + line("M743 388H757", STEEL[1], 6)
    # Faldón con el rótulo
    o += path("M36 316H787V334Q787 347 774 347H49Q36 347 36 334Z", STEEL[2], SIL) + flat("M40 319H783V324.500H40Z", STEEL[0], .7) + flat("M40 336H783Q782 344 774 344H49Q41 344 40 336Z", STEEL[3], .8)
    # Cara de arriba
    o += path(quad(TOP), STEEL[1], SIL) + flat("M88 81H735L737 88H86Z", STEEL[0], .8) + flat("M39 313L42 300H781L784 313Z", STEEL[2], .8) + flat("M87 81L41 312H52L97 81Z", STEEL[0], .4)
    # Cantoneras
    for d in ("M84 78H122L119 88H96L92 110H77.500Z", "M739 78H701L704 88H727L731 110H745.500Z", "M36 316H82L84 304H59L64 270H45.500Z", "M787 316H741L739 304H764L759 270H777.500Z"):
        o += path(d, GOLD[1], DET)
    return o


def hologram():
    body = path(quad(SCR), "#1c5057", 0)
    # Terreno: valle con cuadrícula en perspectiva
    for i in range(1, 12):
        a, b = at(i / 12, 0), at(i / 12, 1)
        body += line(f"M{a[0]:.1f} {a[1]:.1f}L{b[0]:.1f} {b[1]:.1f}", "#3f8784", 1.8, .5)
    for v in (.1, .22, .36, .52, .7, .88):
        a, b = at(0, v), at(1, v)
        body += line(f"M{a[0]:.1f} {a[1]:.1f}H{b[0]:.1f}", "#3f8784", 1.8, .5)
    body += hill(.23, .27, .19, .20, 4, 3) + hill(.77, .24, .15, .17, 3, 11) + hill(.6, .72, .15, .19, 4, 5) + hill(.88, .66, .09, .13, 2, 9) + hill(.2, .8, .11, .13, 3, 21) + hill(.42, .5, .055, .08, 1, 2)
    # Coordenadas del plano, en el borde del fondo y en el izquierdo
    for i, c in enumerate("ABCDEF"):
        a = at((i * 2 + 1) / 12, .05)
        body += text(round(a[0], 1), round(a[1], 1), c, 11, TEAL[1], TEXT, extra='opacity=".75"')
    for i, v in enumerate((.29, .44, .61, .79)):
        a = at(.018, v)
        body += text(round(a[0], 1), round(a[1], 1), str(i + 1), 11 + i, TEAL[1], TEXT, extra='opacity=".75"')
    # Río que cruza de fondo a frente
    r = curve([(.44, -.05), (.50, .14), (.545, .3), (.49, .47), (.40, .66), (.37, .84), (.41, 1.06)], False)
    body += line(r, "#163f49", 15) + line(r, "#5b9fb8", 10) + line(r, "#b9dce6", 2.4, .7)
    # Reflejo del cristal
    body += flat("M250 98H330L262 290H150Z", "#fff", .07) + flat("M352 98H372L310 290H284Z", "#fff", .07)
    o = clip("scr", path(quad(SCR), "#fff", 0), body)
    o += path(quad(SCR), "none", 9) + path(quad(SCR), "none", 4, TEAL[1])
    return o


def corner_lights():
    o = ""
    for x, y in ((104, 74), (719, 74), (58, 290), (765, 290)):
        o += rect(x - 7, y - 13, 14, 22, STEEL[2], 4, DET) + ellipse(x, y - 14, 8, 5, TEAL[1], DET) + ellipse(x - 2, y - 15, 3, 1.6, "#fff", 0)
    return o


def label():
    return plate(306, 318, 215, 38, "MESA TÁCTICA", 22, r=8)


def unit(kind):
    """Ficha vista en el plano de la mesa: aliada (sobre con aspa) o enemiga (rombo)."""
    if kind == "ally":
        return path("M8 10H50L46 34H3Z", "#4573ac", PART) + flat("M12 13H46L45 18H11Z", "#93b4d6", .9) + line("M11 14L43 31M46 14L7 31", "#e8f5ff", 3.4)
    return path("M30 5L56 20L30 36L4 20Z", RED[1], PART) + flat("M30 9L48 20H12Z", RED[0], .95) + circle(30, 20.5, 5, "#fff3e0", DET)


def pin(kind):
    if kind == "star":
        head = path("M20 4L25 15L37 16L28 24L31 36L20 29.5L9 36L12 24L3 16L15 15Z", GOLD[1], PART) + flat("M20 8L23.5 17L20 27L10.5 33L14 23L7 17.5L16.5 17Z", GOLD[0], .9)
        return ellipse(20, 91, 12, 5, "none", 3, GOLD[1]) + line("M20 34V91", INK, 7) + line("M20 34V90", GOLD[1], 3) + head
    head = path("M20 3L37 20L20 37L3 20Z", RED[1], PART) + flat("M20 7L32.5 19.5H7.5Z", RED[0], .95) + rect(18, 11, 4.4, 11, "#fff", 2, 0) + circle(20.2, 27, 2.7, "#fff", 0)
    return ellipse(20, 91, 12, 5, "none", 3, RED[1]) + line("M20 37V91", INK, 7) + line("M20 37V90", RED[1], 3) + head


if __name__ == "__main__":
    render("war_table", furniture() + hologram() + corner_lights() + label(), W, H)
    render("war_table_ally", unit("ally"), 54, 40)
    render("war_table_enemy", unit("enemy"), 60, 42)
    render("war_table_star", pin("star"), 40, 100)
    render("war_table_target", pin("target"), 40, 100)
