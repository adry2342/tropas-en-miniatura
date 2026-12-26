"""Puerta del hangar: marco, dintel, baliza, rampa y teclado. Medidas de la sala; esquina en (1518, 23).
Las hojas, el cierre y los rótulos son capas: las coloca door_life.gd."""
import math
from concurrent.futures import ThreadPoolExecutor
from kit import *

W, H = 383, 490
P = "hangar_door"
CX = 186                                          # junta de las dos hojas
LEAF = (92, 146, 270)                             # ancho, y, alto de cada hoja
LOCK = (CX, 276)
PIN = (CX, 256)                                   # clavija de la que cuelga el candado


def strip(x, y, w, h, id_):
    """Franja de peligro vertical: la luz va por el canto izquierdo y la sombra por el derecho."""
    s = "".join(flat(f"M{x} {y+i+w*.9}L{x+w} {y+i}v17L{x} {y+i+w*.9+17}Z", "#2c3444") for i in range(-32, h + 20, 34))
    return rect(x, y, w, h, GOLD[1], 0, 0) + clip(id_, rect(x, y, w, h, "#fff", 0, 0), s + flat(f"M{x} {y}h6v{h}h-6Z", "#fff", .22) +
        flat(f"M{x+w} {y}h-7v{h}h7Z", INK, .2) + flat(f"M{x} {y}h{w}v9h{-w}Z", INK, .3)) + rect(x, y, w, h, "none", 0, DET)


def post(x):
    o = rect(x, 138, 38, 290, NAVY[1], 0, PART) + flat(f"M{x+2} 140h4v286h-4Z", NAVY[0], .8)
    o += strip(x + 7, 149, 24, 262, f"hzp{x}")
    return o + rect(x - 4, 414, 46, 20, STEEL[1], 3, PART) + flat(f"M{x-1.500} 416.500h41v4.500h-41Z", STEEL[0]) + flat(f"M{x-1.500} 428h41v3.500h-41Z", STEEL[2]) + screw(x + 19, 425, 3.4)


def frame():
    o = path("M54 138H48V422L52 430H54Z", NAVY[3], PART)
    # Hueco: solo se ve entre las hojas entreabiertas
    o += rect(92, 138, 188, 280, INK, 0, PART) + flat("M168 147H204V416H168Z", "#fff3c0")
    return o + post(54) + post(280)


def lintel():
    o = path("M48 90L43 77V132L48 142Z", NAVY[3], SIL) + path("M43 77H318L324 90H48Z", NAVY[0], SIL) + flat("M46.500 79.500H315.500L316.800 82H47.500Z", "#93acc9")
    o += path("M48 90H324V136Q324 142 318 142H54Q48 142 48 136Z", NAVY[1], SIL) + flat("M50.500 92.500H321.500V97H50.500Z", NAVY[0], .8) + flat("M50.500 134H321.500V136Q321 139.500 318 139.500H54Q51 139.500 50.500 136Z", NAVY[2])
    o += rect(72, 100, 228, 34, "#141c2b", 6, PART) + flat("M76 102.500H296V106H76Z", "#26334a")
    return o + screw(60, 117, 4.4) + screw(312, 117, 4.4)


def beacon():
    o = path("M174 71V56Q174 40 186 40T198 56V71Z", RED[4], PART) + flat("M176.500 69V56Q176.500 46 183 43.500V69Z", RED[3]) + line("M179 54Q179 48 183 46", RED[0], 2.5, .65)
    return o + path("M166 70H206L209 79H163Z", STEEL[1], PART) + flat("M168 72.200H204L204.800 74.500H167.200Z", STEEL[0])


def beacon_lit():
    """Campana encendida: se funde encima cuando la luz mira hacia la sala."""
    return path("M174 68V56Q174 40 186 40T198 56V68", RED[2], PART) + flat("M176.500 68V56Q176.500 42.500 186 42.500T195.500 56V68Z", "#d83e39") + \
        flat("M180 68V57Q180 47 186 47T192 57V68Z", "#ee7060") + flat("M183.500 68V58Q183.500 51 186 51T188.500 58V68Z", RED[0])


def ramp():
    """Rampa metálica: sale del umbral hacia la sala."""
    o = path("M98 417H274L296 448H91Z", STEEL[1], SIL) + flat("M99 419.500H272.500L274.500 422.500H98.500Z", STEEL[0])
    for i in range(12):
        u = (i + .75) / 12.5
        a, b = 98 + 176 * u, 91 + 205 * u
        o += line(f"M{a+(b-a)*.28:.1f} 426L{a+(b-a)*.82:.1f} 442", STEEL[4], 4) + line(f"M{a+(b-a)*.3+3.2:.1f} 427L{a+(b-a)*.8+3.2:.1f} 441", STEEL[0], 1.3, .8)
    return o + path("M91 448H296V456H91Z", STEEL[3], PART) + flat("M93 450H294V452.500H93Z", STEEL[2])


def keypad():
    """Teclado numérico de la pared; el tubo lo une al marco."""
    o = line("M318 222H336", INK, 12) + line("M320 222H334", STEEL[1], 5.500)
    o += rect(332, 184, 38, 84, NAVY[1], 7, PART) + flat("M337 186.300H365Q367.300 187 367.600 190H334.400Q335 187 337 186.300Z", NAVY[0]) + flat("M334.200 258V262Q335 265.700 338 265.700H364Q367 265.700 367.800 262V258Z", NAVY[2])
    o += rect(338, 193, 26, 16, "#141c2b", 3, DET)
    for r in range(3):
        for c in range(3):
            o += rect(338.5 + c * 9, 216 + r * 10, 7, 7, CREAM[1], 1.8, 0) + flat(f"M{338.5+c*9} {220.8+r*10}h7v.4q0 1.800 -1.800 1.800h-3.400q-1.800 0 -1.800 -1.800Z", CREAM[3])
    return o


def leaf(side):
    """Hoja izquierda (0) o derecha (1). El canto de la junta va cerrado con contorno."""
    w, y0, h = LEAF
    x = CX - w if side == 0 else CX
    m = lambda a: x + a if side == 0 else x + w - a        # medidas desde el canto exterior
    bx = lambda a, b: min(m(a), m(b))
    o = rect(x, y0, w, h, STEEL[3], 0, 0) + rect(bx(0, 7), y0, 7, h, STEEL[4], 0, 0)
    # Placas con el nombre
    px = bx(7, 85)
    o += rect(px, 152, 78, 25, OLIVE[2], 4, DET) + flat(f"M{px+3} 154h72v4h-72Z", OLIVE[0], .9) + flat(f"M{px+3} 171.500h72v3.500h-72Z", OLIVE[3], .9)
    o += text(px + 39, 165, "HANGAR" if side == 0 else "02", 14.5, CREAM[0], outline=1.6, spacing=.4 if side == 0 else 1.5)
    # Planchas
    for i in range(4):
        y = 185 + i * 48
        a = bx(8, 84)
        o += rect(a, y, 76, 42, STEEL[1], 5, DET) + flat(f"M{a+4} {y+1.500}h68q2.500 .5 2.500 5h-73q0 -4.500 2.500 -5Z", STEEL[0]) + \
            flat(f"M{a+1.500} {y+33}h73v4q-.5 3.500 -3.500 3.500h-66q-3 0 -3.500 -3.500Z", STEEL[2])
        o += screw(m(17), y + 13, 3.2) + screw(m(17), y + 28, 3.2)
    # Franja de peligro del pie
    o += hazard(x - 4, 381, w + 8, 27, f"hzl{side}", DET, 32, .9 if side else -.9)
    o += rect(x, 409.500, w, 8, STEEL[4], 0, 0)
    # Canto de la junta y sombra del dintel y del marco
    o += rect(CX - 3 if side == 0 else CX, y0, 3, h, INK, 0, 0) + rect(CX - 6.500 if side == 0 else CX + 3, y0, 3.500, h, STEEL[0] if side else STEEL[2], 0, 0)
    return o + rect(x, y0, w, 5, INK, 0, 0, extra='opacity=".4"')


def ring(c, dark):
    x, y = LOCK
    o = circle(x, y, 40, STEEL[2], PART) + flat(f"M{x-38} {y}a38 38 0 0 1 76 0h-7a31 31 0 0 0 -62 0Z", STEEL[0])
    for i in range(8):
        a = math.radians(22.5 + i * 45)
        o += circle(round(x + 34.3 * math.cos(a), 2), round(y + 34.3 * math.sin(a), 2), 2.5, INK, 0)
    o += circle(x, y, 28.5, dark, PART) + circle(x, y, 24.500, "none", 4.500, c[1]) + line(f"M{x-21} {y-12.500}a24.500 24.500 0 0 1 13 -10.600", c[0], 2.6)
    return o + circle(*PIN, 3.6, STEEL[0], 2.2)


def padlock(c, opened):
    """Cuelga de la clavija por el arco; abierto, el cuerpo baja y una pata queda suelta."""
    x, y = PIN
    d = 4 if opened else 0
    arch = f"M{x-7.5} {y+17+d}V{y+7}a7.5 7.5 0 0 1 15 0V{y+(9.5 if opened else 17)}"
    o = line(arch, INK, 9.4) + line(arch, STEEL[0], 4.4)
    b = y + 14 + d
    o += rect(x - 13.5, b, 27, 20, c[1], 5, DET + .4) + flat(f"M{x-9} {b+1.700}h18q2.500 0 2.800 4h-23.600q.3 -4 2.800 -4Z", c[0]) + \
        flat(f"M{x-11.800} {b+14.500}h23.600q0 3.800 -3.300 3.800h-17q-3.300 0 -3.300 -3.800Z", c[2])
    return o + circle(x, b + 9, 2.8, INK, 0) + line(f"M{x} {b+10}v3.600", INK, 2.8)


def sign(s, c):
    o = group(text(CX, 117.500, s, 19, c[1], spacing=.7, extra=f'style="stroke:{c[1]};stroke-width:6"'), 'opacity=".2"')
    return o + text(CX, 117.500, s, 19, c[1], spacing=.7)


body = shadow(188, 441, 166, 17) + frame() + lintel() + beacon() + ramp() + keypad()

if __name__ == "__main__":
    lx, ly = CX - LEAF[0], LEAF[1]
    # Cada imagen es un Chrome aparte: van a la vez
    with ThreadPoolExecutor(3) as pool:
        jobs = [pool.submit(render, P, body, W, H), pool.submit(render, P + "_beacon", beacon_lit(), 32, 36, x=170, y=36),
                pool.submit(render, P + "_left", leaf(0), LEAF[0], LEAF[2], x=lx, y=ly), pool.submit(render, P + "_right", leaf(1), LEAF[0], LEAF[2], x=CX, y=ly)]
        for name, c, dark, s, opened in (("locked", RED, "#451a2a", "ACCESO BLOQUEADO", False), ("open", GREEN, "#173b33", "ACCESO AUTORIZADO", True)):
            jobs += [pool.submit(render, f"{P}_ring_{name}", ring(c, dark), 88, 88, x=CX - 44, y=LOCK[1] - 44),
                     pool.submit(render, f"{P}_padlock_{name}", padlock(c, opened), 40, 52, x=CX - 20, y=PIN[1] - 8),
                     pool.submit(render, f"{P}_sign_{name}", sign(s, c), 224, 30, x=74, y=102)]
        for job in jobs:
            job.result()
