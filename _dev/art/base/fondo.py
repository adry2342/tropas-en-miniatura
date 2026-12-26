"""Fondo de la sala. Se dibuja más grande que la sala (2560 × 1440) para que en pantallas más anchas o más altas
siga habiendo pared, techo y suelo en vez de franjas negras."""
from kit import *
from bahia import bay

L, T, R, B = -320, -180, 2240, 1260
WALL = ("#b3bbb5", "#8d9893", "#808b87", "#6b7773", "#505b59")
LOW = ("#85918f", "#65716f", "#5b6765", "#4b5654", "#39433f")
FLOOR = ("#b1b6b3", "#969d9b", "#8b9391", "#737c7e", "#59636a")
PAINT = "#cfceb0"                      # pintura de plantilla, gastada
HORIZON = 440
VP = (960, -1000)
random.seed(8)


def fx(x_at_horizon, y):
    """X de una junta del suelo a la altura y (todas van al mismo punto de fuga)."""
    return VP[0] + (x_at_horizon - VP[0]) * (y - VP[1]) / (HORIZON - VP[1])


def wall():
    o = rect(L, T, R - L, HORIZON - T, WALL[1], 0, 0)
    seams = [-250, 0, 420, 845, 1075, 1540, 1885, 2180]
    for a, b in list(zip(seams, seams[1:]))[::2]:
        o += flat(f"M{a} 0H{b}V322H{a}Z", WALL[2], .5)
    # Zócalo
    o += rect(L, 322, R - L, HORIZON - 322, LOW[1], 0, 0)
    for x in seams:
        o += line(f"M{x} 60V318", WALL[3], 3.4) + line(f"M{x+3.5} 60V316", WALL[0], 2, .55) + line(f"M{x} 332V{HORIZON-34}", LOW[3], 3.4) + line(f"M{x+3.5} 332V{HORIZON-34}", LOW[0], 2, .4)
        for d in (-13, 17):
            o += circle(x + d, 296, 3, WALL[3], 0) + circle(x + d - .8, 295, 1.1, WALL[0], 0)
    # Moldura del color de la pared: pasa por debajo del emblema, sin tocarlo
    o += rect(L - 9, 317, R - L + 18, 12, STEEL[2], 0, DET) + flat(f"M{L} 319.500H{R}V322.500H{L}Z", STEEL[1], .8)
    # Rodapié
    o += rect(L - 9, HORIZON - 34, R - L + 18, 34, STEEL[3], 0, PART) + flat(f"M{L} {HORIZON-31}H{R}V{HORIZON-25}H{L}Z", STEEL[2], .8)
    # Desgaste
    for _ in range(12):
        x, y = random.uniform(L, R), random.choice([random.uniform(110, 280), random.uniform(345, 392)])
        n = random.uniform(12, 34)
        o += line(f"M{x:.0f} {y:.0f}l{n:.0f} {-n*.25:.0f}m{-n*.5:.0f} {n*.4:.0f}l{n*.4:.0f} {-n*.1:.0f}", WALL[3], 2.2, .3)
    # La pared se oscurece hacia el techo: la luz viene de la lámpara
    return o + f'<linearGradient id="wl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{INK}" stop-opacity=".34"/><stop offset="1" stop-color="{INK}" stop-opacity="0"/></linearGradient>' + rect(L, 60, R - L, 190, "url(#wl)", 0, 0)


def lamp(x, y):
    """Lámpara colgada de la viga central del techo; la varilla pasa por delante de la tubería, sin tocarla.
    La luz, que respira y parpadea, la pone lamp_life.gd. (x, y) es la boca de la pantalla."""
    o = flat(f"M{x+4} 52h9V88h-9Z", INK, .32)                                                    # sombra de la varilla
    o += rect(x - 4, 24, 8, y - 54, STEEL[2], 1.5, DET) + flat(f"M{x-2.4} 27h2.4V{y-32}h-2.4Z", STEEL[0], .8)
    o += path(f"M{x-23} 14h46l-5 13h-36Z", STEEL[1], DET) + flat(f"M{x-19} 16h38l-1 3.500h-36Z", STEEL[0], .8)   # florón
    # Portalámparas y pantalla esmaltada
    o += rect(x - 9, y - 35, 18, 12, GOLD[2], 3, DET) + flat(f"M{x-6} {y-33}h5v8h-5Z", GOLD[0], .8)
    o += path(f"M{x-14} {y-24}h28q8 13 32 20v5h-92v-5q24 -7 32 -20Z", NAVY[2], DET)
    o += flat(f"M{x-11} {y-21.500}h11q-3 11 -13 18h-24q19 -7 26 -18Z", NAVY[0], .75)
    return o + path(f"M{x-34} {y+1}h68q-8 9 -34 9t-34 -9Z", CREAM[2], DET)


def light():
    """Luz de la lámpara, aparte y difuminada: cono sobre la pared y halo de la bombilla. Se suma a la sala."""
    w, h, cx = 760, 500, 380
    o = ('<filter id="b1" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="15"/></filter>'
         '<filter id="b2" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="30"/></filter>'
         '<linearGradient id="c" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe9b8" stop-opacity=".62"/><stop offset=".45" stop-color="#ffe3a8" stop-opacity=".26"/><stop offset="1" stop-color="#ffdf9e" stop-opacity="0"/></linearGradient>'
         '<radialGradient id="g"><stop offset="0" stop-color="#fff1cc" stop-opacity=".8"/><stop offset=".3" stop-color="#ffe6b0" stop-opacity=".3"/><stop offset="1" stop-color="#ffe0a0" stop-opacity="0"/></radialGradient>')
    o += flat(f"M{cx-26} 108H{cx+26}L{cx+235} 468H{cx-235}Z", "url(#c)", .75, 'filter="url(#b2)"') + flat(f"M{cx-24} 108H{cx+24}L{cx+130} 448H{cx-130}Z", "url(#c)", .8, 'filter="url(#b1)"')
    return o + ellipse(cx, 116, 84, 52, "url(#g)", 0), w, h


def ceiling():
    o = rect(L, T, R - L, 60 - T, "#2b3a3f", 0, 0)
    # Vigas en fuga y paneles de luz
    for x in range(-340, 2260, 320):
        a, b = x, VP[0] + (x - VP[0]) * 1.35
        o += path(f"M{a} 60L{b} {T-10}H{b+58}L{a+42} 60Z", "#43565a") + flat(f"M{a+4} 58L{b+5} {T}h14L{a+15} 58Z", "#6d8584", .7)
    for x in range(-226, 2300, 320):
        k = 1.14
        c = VP[0] + (x - VP[0]) * k
        o += path(f"M{x-72} 34H{x+72}L{c+96} -30H{c-96}Z", "#4b5f62") + path(f"M{x-60} 28H{x+60}L{c+80} -22H{c-80}Z", "#cfd6cb", DET) + flat(f"M{x-52} 24H{x-8}L{c-22} -18H{c-70}Z", "#e9ede2", .7)
    # Viga de carga y bandeja de tuberías
    o += rect(L - 9, 52, R - L + 18, 16, STEEL[3]) + flat(f"M{L} 55H{R}V59H{L}Z", STEEL[1], .8)
    return o


def pipe_h(x0, x1, y, r, c, id_=""):
    return rect(x0, y - r, x1 - x0, r * 2, c[1], 0) + flat(f"M{x0+2} {y-r*.62}H{x1-2}v{r*.42}H{x0+2}Z", c[0], .85) + flat(f"M{x0+2} {y+r*.36}H{x1-2}v{r*.5}H{x0+2}Z", c[3], .6)


def clamp(x, y, r, w=20):
    return rect(x - w / 2, y - r - 5, w, r * 2 + 10, STEEL[1], 3) + flat(f"M{x-w/2+3} {y-r-3}h5v{r*2+6}h-5Z", STEEL[0], .8)


def ceiling_pipes():
    o = ""
    # Dos conductos que cruzan la sala entera y se sujetan a la viga
    o += pipe_h(L - 9, R + 9, 79, 9, STEEL)
    for x in (-300, 120, 800, 1120, 1380, 1800, 2220):      # ninguna en el centro: ahí baja la lámpara
        o += clamp(x, 79, 9)
    # Cable colgando entre abrazaderas (detrás de los letreros)
    for a, b, s in ((1905, 2050, 30), (-210, -50, 30)):
        o += line(f"M{a} 92Q{(a+b)/2} {92+s*2} {b} 92", INK, 7) + line(f"M{a} 92Q{(a+b)/2} {92+s*2} {b} 92", "#3b4a55", 2.4)
        for x in (a, b):
            o += rect(x - 9, 84, 18, 17, STEEL[1], 3, DET)
    return o


def emblem():
    cx, cy = 960, 0
    star = lambda r, k=.42: "M" + "L".join(f"{cx+__import__('math').sin(i*.62832)*(r if i%2==0 else r*k):.1f} {cy-__import__('math').cos(i*.62832)*(r if i%2==0 else r*k):.1f}" for i in range(10)) + "Z"
    paint, dark = PAINT, WALL[4]
    o = ""
    # Alas de tres franjas a cada lado del anillo
    for s in (-1, 1):
        for i, (n, dy) in enumerate(((30, -26), (46, 0), (36, 26))):
            x = cx + s * 104
            o += flat(f"M{x} {cy+dy-9}h{s*n}l{s*-12} 18h{s*-(n-12)}Z", paint, .82)
    o += circle(cx, cy, 91, "none", 13, paint, 'opacity=".9"') + circle(cx, cy, 74, "none", 4, paint, 'opacity=".75"')
    o += flat(star(66), paint, .95) + flat(f"M{cx} {cy-66}L{cx} {cy}L{cx-39} {cy+53}L{cx-16} {cy+22}Z", dark, .16)
    # Pintura gastada: arañazos del color de la pared
    for a, b, c, d in ((-70, 40, 22, -9), (30, -80, 26, 12), (58, 34, 20, -14), (-34, -62, 18, 6), (-10, 30, 24, -8), (120, 6, 24, -7), (-150, -20, 26, -6)):
        o += line(f"M{cx+a} {cy+b}l{c} {d}", WALL[1], 4.5, .9) + line(f"M{cx+a+6} {cy+b+9}l{c*.5} {d*.5}", WALL[1], 3, .9)
    return group(o, 'transform="translate(172.8 220) scale(.82)"')


def signs():
    # MANDO CENTRAL va en el zócalo, bajo la moldura, pintado con plantilla
    o = text(960, 368, "MANDO CENTRAL", 34, PAINT, spacing=3, outline=3, ink=LOW[4])
    # BAHÍA CRIOGÉNICA, colgado de la tubería del techo por dos tirantes
    x, y, w, h = 338, 62, 372, 40
    for c in (x + 34, x + w - 34):
        o += line(f"M{c} 44V70", INK, 11) + line(f"M{c} 44V68", STEEL[1], 5)
    o += rect(x, y, w, h, NAVY[2], 7) + flat(f"M{x+6} {y+3}h{w-12}v6h{12-w}Z", NAVY[0], .7)
    o += hazard(x + 9, y + 7, 36, h - 14, "hzl", DET, 20) + hazard(x + w - 45, y + 7, 36, h - 14, "hzr", DET, 20)
    o += text(x + w / 2, y + h / 2 + .5, "BAHÍA CRIOGÉNICA", 25, CRYO[1], spacing=1, outline=1.5)
    return o


def floor():
    top, bot = HORIZON, B
    o = rect(L, top, R - L, bot - top, FLOOR[1], 0, 0)
    ys = [440, 502, 578, 672, 788, 930, 1104, 1300]
    xs = list(range(-2040, 3960, 200))
    pt = lambda u, v: (fx(u, v), v)
    for a, b in zip(ys, ys[1:]):
        for p, q in zip(xs, xs[1:]):
            tone = random.choice([FLOOR[1], FLOOR[1], FLOOR[2], "#9da4a1", "#919896"])
            o += flat(f"M{fx(p,a):.1f} {a}L{fx(q,a):.1f} {a}L{fx(q,b):.1f} {b}L{fx(p,b):.1f} {b}Z", tone)
    # Manchas grandes y suaves de uso
    o += f'<radialGradient id="st"><stop offset=".3" stop-color="{FLOOR[4]}" stop-opacity=".3"/><stop offset="1" stop-color="{FLOOR[4]}" stop-opacity="0"/></radialGradient>'
    for x, y, rx, ry in ((300, 1010, 230, 46), (1290, 1030, 260, 46), (1690, 640, 200, 34), (560, 600, 190, 26), (1960, 860, 180, 44), (-120, 900, 190, 46)):
        o += ellipse(x, y, rx, ry, "url(#st)", 0)
    for x in xs:
        o += line(f"M{fx(x,top):.1f} {top}L{fx(x,bot):.1f} {bot}", FLOOR[3], 3) + line(f"M{fx(x,top)+4:.1f} {top}L{fx(x,bot)+5:.1f} {bot}", FLOOR[0], 1.8, .5)
    for y in ys[1:]:
        o += line(f"M{L} {y}H{R}", FLOOR[3], 3) + line(f"M{L} {y+4}H{R}", FLOOR[0], 1.8, .5)
    # Anclajes de las losas: dos por esquina, más grandes cuanto más cerca
    for y in ys[1:-1]:
        k = (y - VP[1]) / 2000
        for x in xs:
            for sx, sy in ((-1, -1), (1, 1)):
                cx, cy = fx(x, y) + sx * 17 * k, y + sy * 11 * k
                if L < cx < R:
                    o += ellipse(round(cx, 1), round(cy, 1), 4.6 * k, 2.8 * k, FLOOR[4], 0) + ellipse(round(cx - k, 1), round(cy - .8 * k, 1), 1.8 * k, k, FLOOR[0], 0)
    # Grietas finas
    for d in ("M250 706l26 9 12 14 34 6 18 15 30 5", "M1530 1030l-30 8 -16 16 -36 4 -14 12", "M1790 712l22 7 8 12 30 8", "M660 1010l-24 6 -10 12 -26 4"):
        o += line(d, FLOOR[4], 2.6, .75, 'transform="translate(0 0)"') + line(d, FLOOR[0], 1.6, .5, 'transform="translate(2 3)"')
    # Rozaduras: pocas, en el sentido del paso
    for _ in range(34):
        x, y = random.uniform(L, R), random.uniform(560, B)
        n = random.uniform(14, 46)
        o += line(f"M{x:.0f} {y:.0f}l{n:.0f} {-n*.16:.0f}m{-n*.4:.0f} {n*.3:.0f}l{n*.3:.0f} {-n*.05:.0f}", FLOOR[3], 2.4, .4)
    # Sombra de la pared, luz fría delante de las cápsulas y luz cálida en el centro
    o += flat(f"M{L} {top}H{R}V{top+24}H{L}Z", INK, .24) + flat(f"M{L} {top}H{R}V{top+9}H{L}Z", INK, .22)
    o += (f'<radialGradient id="fl"><stop offset="0" stop-color="#ffefcb" stop-opacity=".26"/><stop offset="1" stop-color="#ffefcb" stop-opacity="0"/></radialGradient>'
          f'<radialGradient id="fc"><stop offset="0" stop-color="{CRYO[1]}" stop-opacity=".34"/><stop offset="1" stop-color="{CRYO[1]}" stop-opacity="0"/></radialGradient>')
    return o + ellipse(960, 830, 1000, 340, "url(#fl)", 0) + ellipse(400, 540, 470, 84, "url(#fc)", 0)


def tread():
    """Chapa antideslizante al pie de la rampa del hangar."""
    a, b, p, q = 480, 566, 1586, 1780
    quad = f"M{fx(p,a):.1f} {a}L{fx(q,a):.1f} {a}L{fx(q,b):.1f} {b}L{fx(p,b):.1f} {b}Z"
    s, n = "", 15
    for j in range(6):
        y = a + 10 + j * 13.8
        k = (y - VP[1]) / 1540
        for i in range(n):
            x = fx(p + (q - p) * (i + (.75 if j % 2 else .3)) / n, y)
            d = 1 if (i + j) % 2 else -1
            s += line(f"M{x-4*k:.1f} {y+d*2:.1f}L{x+4*k:.1f} {y-d*2:.1f}", STEEL[3], 3, .75) + line(f"M{x-4*k:.1f} {y+d*2-1.4:.1f}L{x+4*k:.1f} {y-d*2-1.4:.1f}", STEEL[0], 1.2, .55)
    return path(quad, "#75868d", 0) + clip("trd", path(quad, "#fff", 0), s) + path(quad, "none", DET) + line(f"M{fx(p,b):.1f} {b+3}H{fx(q,b):.1f}", FLOOR[0], 1.8, .6)


def marking():
    """Zona de la mesa, centrada en la sala: esquinas enteras y lados a trazos, con el grosor en perspectiva."""
    y0, y1 = 626, 988
    xl, xr = 960 - 338, 960 + 338          # en el horizonte
    k = []
    def bar(*p):
        k.append("M" + "L".join(f"{x:.0f} {y:.0f}" for x, y in p) + "Z")
    def side(x, sgn):
        for a, b in ((y0, 712), (736, 778), (804, 850), (878, y1 + 13)):
            wa, wb = 11 * (a + 1000) / 1600, 11 * (b + 1000) / 1600
            bar((fx(x, a), a), (fx(x, a) + sgn * wa, a), (fx(x, b) + sgn * wb, b), (fx(x, b), b))
    side(xl, 1); side(xr, -1)
    for y, h, n in ((y0, 9, 11), (y1, 13, 11)):
        a, b, c = fx(xl, y), fx(xr, y), 84
        bar((a, y), (a + c, y), (a + c, y + h), (a, y + h)); bar((b - c, y), (b, y), (b, y + h), (b - c, y + h))
        step = (b - a - 2 * c) / n
        for i in range(1, n, 2):
            p = a + c + i * step
            bar((p, y), (p + step, y), (p + step, y + h), (p, y + h))
    o = "".join(flat(d, GOLD[1], .8) for d in k)
    for a, b in ((566, 640), (1360, 700), (1290, 996), (640, 995), (528, 820), (1395, 900), (860, 994)):
        o += line(f"M{a} {b}l26 -5M{a+8} {b+8}l14 -3", FLOOR[1], 3)
    return o


def cables():
    """Manguera doble del terminal a la mesa, sujeta con bridas, y cable de la radio a su toma de la pared."""
    o = ""
    # Centro de la manguera; los dos cables van a 11 px a cada lado
    p = [(1378, 500), (1378, 610), (1418, 690), (1412, 776), (1406, 846), (1376, 860), (1326, 860)]
    pts = []
    for a, b, c, d in (p[:4], p[3:]):
        for i in range(24 if pts else 25):
            t = (i + (1 if pts and len(pts) >= 25 else 0)) / 24
            q = [(1-t)**3*a[n] + 3*(1-t)**2*t*b[n] + 3*(1-t)*t*t*c[n] + t**3*d[n] for n in (0, 1)]
            pts.append(q)
    def side(off):
        r = []
        for i, (x, y) in enumerate(pts):
            (ax, ay), (bx, by) = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
            n = ((bx - ax) ** 2 + (by - ay) ** 2) ** .5 or 1
            # Arrancan de sus dos salidas del terminal y se juntan al bajar
            w = off * (1 + 1.36 * max(0, 1 - i / 14) ** 2)
            r.append((x - (by - ay) / n * w, y + (bx - ax) / n * w))
        return r
    path_of = lambda r: "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in r)
    pair = [side(11), side(-11)]
    for r in pair:
        o += line(path_of(r), INK, 13, .22, 'transform="translate(6 8)"')
    for r in pair:
        o += line(path_of(r), INK, 15) + line(path_of(r), NAVY[2], 8) + line(path_of([(x - 1.5, y - 1.5) for x, y in r]), NAVY[0], 2, .7)
    for i in (13, 22, 31, 40):
        (ax, ay), (bx, by) = pair[0][i], pair[1][i]
        o += line(f"M{ax:.1f} {ay:.1f}L{bx:.1f} {by:.1f}", INK, 23) + line(f"M{ax:.1f} {ay:.1f}L{bx:.1f} {by:.1f}", STEEL[1], 15) + line(f"M{ax:.1f} {ay-3:.1f}L{bx:.1f} {by-3:.1f}", STEEL[0], 3.4, .8)
    d = "M190 790C150 660 -30 670 -58 560C-68 520 -60 470 -60 432"
    o += line(d, INK, 13, .25, 'transform="translate(6 7)"') + line(d, INK, 13) + line(d, NAVY[2], 6.5) + line(d, NAVY[0], 1.8, .6, 'transform="translate(-1 -1.500)"')
    o += rect(-78, 372, 36, 58, STEEL[1], 6) + circle(-60, 408, 10, INK, 0) + rect(-66, 404, 12, 26, NAVY[2], 3, DET)
    return o


def grate():
    o = path("M826 1040H1094L1102 1076H818Z", STEEL[3], PART) + flat("M829 1043H1091l1 5H828Z", STEEL[1], .7)
    for i in range(13):
        x = 844 + i * 19.4
        o += line(f"M{x:.0f} 1052L{960+(x-960)*1.03:.0f} 1069", INK, 5)
    return o


def pillars():
    """Columnas que cierran la sala por los lados."""
    o = ""
    for x, s in ((-150, 1), (2070, -1)):
        o += path(f"M{x-34} -190H{x+34}V470H{x-34}Z", STEEL[2], SIL) + flat(f"M{x-30} -186h14V466h-14Z", STEEL[0], .6) + flat(f"M{x+12} -186h18V466h-18Z", STEEL[3], .7)
        o += path(f"M{x-48} 430H{x+48}L{x+54} 478H{x-54}Z", STEEL[1], SIL) + hazard(x - 34, 330, 68, 34, f"hzp{s}", PART, 34)
    return o


body = wall() + ceiling() + ceiling_pipes() + pillars() + emblem() + lamp(960, 120) + signs() + floor() + tread() + marking() + bay() + cables() + grate()
# Viñeta suave en las esquinas
body += f'<radialGradient id="v" cx=".5" cy=".52" r=".72"><stop offset=".62" stop-color="{INK}" stop-opacity="0"/><stop offset="1" stop-color="{INK}" stop-opacity=".5"/></radialGradient>' + rect(L, T, R - L, B - T, "url(#v)", 0, 0)

if __name__ == "__main__":
    render("bg_room", body, R - L, B - T, 4 / 3, L, T)
    shine, w, h = light()
    render("lamp_light", shine, w, h, 1)
