"""Radio: mesa de campaña con radio RT-524, osciloscopio, auriculares, hoja y batería.
Dígitos, aguja, mandos, onda y antena los dibuja el juego (radio_life.gd): si algo se mueve aquí, hay que moverlo allí."""
import math
from kit import *


def quad(*p):
    return "M" + "L".join(f"{x:g} {y:g}" for x, y in p) + "Z"


def flatlay(x, y, body, c=-.31):
    """Dibujo tumbado sobre una cara de arriba: al bajar se va hacia la izquierda."""
    return group(body, f'transform="matrix(1 0 {c} 1 {x} {y})"')


def box(x0, x1, top, bottom, dx, dy, c, face):
    """Caja vista de frente y un poco desde arriba. `c` = tapa, luz, frente, sombra, costado; (dx, dy) = fondo."""
    o = path(quad((x1, top), (x1 + dx, top - dy), (x1 + dx, bottom - dy), (x1, bottom)), c[4], SIL)
    o += path(quad((x0, top), (x0 + dx, top - dy), (x1 + dx, top - dy), (x1, top)), c[0], SIL)
    o += rect(x0, top, x1 - x0, bottom - top, c[2], 3, SIL)
    o += flat(f"M{x0+2.5} {top+2.5}H{x1-2.5}v3.5H{x0+2.5}Z", c[1]) + flat(f"M{x0+2.5} {bottom-7}H{x1-2.5}v4.5H{x0+2.5}Z", c[3])
    return o + face


def leg(x, y0, y1, w, c):
    return rect(x, y0, w, y1 - y0, c[1], 2) + flat(f"M{x+2} {y0+2}h3.5V{y1-2}h-3.5Z", c[0]) + flat(f"M{x+w-5} {y0+2}h3V{y1-2}h-3Z", c[2])


def cable(d):
    """Como los del suelo, más fino."""
    return line(d, INK, 10) + line(d, NAVY[2], 5) + line(d, NAVY[0], 1.4, .6, 'transform="translate(-1 -1)"')


# ---- mesa ----
def under():
    """Patas, travesaño de atrás y batería con el cable que baja de la radio."""
    dark = STEEL[1:]
    o = shadow(232, 374, 206, 21)
    o += leg(74, 296, 350, 12, dark) + leg(398, 236, 350, 12, dark)
    o += rect(80, 326, 324, 11, STEEL[2], 2) + flat("M82 328.2H402v2.6H82Z", STEEL[1])
    o += battery() + cable("M279 292C279 336 262 350 228 341")
    o += path("M222 338l8 -5v13l-8 5Z", STEEL[1], DET)
    for x in (45, 374):
        o += leg(x, 294, 374, 16, STEEL) + rect(x - 3, 368, 22, 9, NAVY[3], 3)
    return o


def battery():
    o = flat(quad((92, 368), (222, 368), (240, 340), (246, 352), (228, 375), (92, 375)), INK, .22)
    label = rect(112, 333, 86, 25, CREAM[2], 3, DET) + text(155, 345.7, "BAT 24 V", 14.5, INK, spacing=.5)
    return o + box(94, 216, 322, 368, 16, 25, (NAVY[1], NAVY[0], NAVY[2], NAVY[3], NAVY[3]), label)


def table_top():
    o = path(quad((398, 284), (424, 200), (424, 213), (398, 299)), WOOD[3], SIL)
    top = quad((36, 284), (62, 200), (424, 200), (398, 284))
    o += path(top, WOOD[1], SIL)
    # tablas a lo largo, con una veta corta en cada una
    o += line("M54.7 223.5H415.5M46.3 251H407", WOOD[2], 2.6) + flat("M64 202.5H421l-1 3.6H63Z", WOOD[0], .8)
    o += line("M62 276h34M352 275h13", WOOD[2], 2.2, .7)
    o += path(top, "none", SIL)
    return o + rect(36, 284, 362, 15, WOOD[2], 3, SIL) + flat("M39 286.5H395.5v3.4H39Z", WOOD[1])


# ---- radio ----
RX, RR, RT, RB = 52, 248, 168, 264
DISPLAY = (68, 181, 104, 32)
METER = (118, 220, 54, 33)
DIAL = (91, 236.5, 16)
VOLUME = (193, 244, 8.5)
JACK = (222, 244)
SPEAKER = (207, 206, 23)
DIGIT_X, DIGIT_Y, DIGIT_W, DIGIT_H = (74, 91, 118, 135, 152), 187, 12, 20   # hueco de cada cifra


def segments(x, y):
    """Los siete trazos de una cifra, un poco tumbada: a b c d e f g."""
    w, h, g = DIGIT_W, DIGIT_H, 1.7
    def p(u, v):
        return f"{x + u + (h - v) * .1:.2f} {y + v:.2f}"
    m = h / 2
    return (f"M{p(g, 0)}L{p(w-g, 0)}M{p(w, g)}L{p(w, m-g)}M{p(w, m+g)}L{p(w, h-g)}M{p(g, h)}L{p(w-g, h)}"
            f"M{p(0, m+g)}L{p(0, h-g)}M{p(0, g)}L{p(0, m-g)}M{p(g, m)}L{p(w-g, m)}")


def knob(x, y, r):
    """Mando: falda, cuerpo y luz. La marca la dibuja el juego."""
    o = ellipse(x + 1, y + 3, r + 2.5, r + 1.5, INK, 0, extra='opacity=".45"') + circle(x, y, r, NAVY[3], DET)
    return o + circle(x, y, r * .7, NAVY[1], 0) + line(f"M{x-r*.6:.1f} {y-r*.36:.1f}A{r*.7:.1f} {r*.7:.1f} 0 0 1 {x+r*.1:.1f} {y-r*.69:.1f}", NAVY[0], 2)


def handle():
    """Asa de transporte: dos pies sobre la tapa y un puño."""
    o = flat("M140 150H232l3 -7H143Z", INK, .16)
    o += line("M146 143V127q0 -7 7 -7H215q7 0 7 7V143", INK, 11) + line("M146 143V127q0 -7 7 -7H215q7 0 7 7V143", STEEL[2], 4.6)
    o += rect(160, 114, 48, 12, NAVY[2], 5, DET) + flat("M164 116.4h40v2.6h-40Z", NAVY[0])
    for x in (146, 222):
        o += ellipse(x, 144.5, 8, 3.6, STEEL[1], DET)
    return o


def radio():
    o = flat(quad((52, 264), (RR, 264), (268, 222), (279, 222), (259, 274), (52, 274)), INK, .28)
    o += box(RX, RR, RT, RB, 20, 42, (OLIVE[0], OLIVE[0], OLIVE[1], OLIVE[2], OLIVE[3]), "")
    o += flat(quad((74, 129), (265, 129), (263.6, 132.5), (72.6, 132.5)), CREAM[1], .3)
    o += handle() + flatlay(190, 157, text(0, 0, "RT-524", 13.5, OLIVE[4], spacing=.8), -.4)
    # pie de la antena
    o += path("M81 146v5a11 5 0 0 0 22 0v-5Z", STEEL[2], DET) + ellipse(92, 146, 11, 5, STEEL[1], DET)
    # frontal
    o += rect(60, 175, 180, 83, STEEL[4], 5, DET) + rect(62.5, 177.5, 175, 78, STEEL[3], 3, 0)
    x, y, w, h = DISPLAY
    o += rect(x, y, w, h, "#33231d", 4, DET) + flat(f"M{x+3} {y+2}h{w-6}v3h{6-w}Z", INK, .45)
    o += "".join(line(segments(dx, DIGIT_Y), "#412a20", 2.9, extra='stroke-linecap="butt"') for dx in DIGIT_X)
    # medidor
    x, y, w, h = METER
    o += rect(x, y, w, h, CREAM[1], 4, DET)
    cx, cy = x + w / 2, y + h - 3
    def at(a, r):
        return f"{cx + r * math.sin(math.radians(a)):.2f} {cy - r * math.cos(math.radians(a)):.2f}"
    o += line(f"M{at(-58, 23)}A23 23 0 0 1 {at(29, 23)}", STEEL[2], 2.4, extra='stroke-linecap="butt"')
    o += line(f"M{at(29, 23)}A23 23 0 0 1 {at(58, 23)}", RED[1], 4.6, extra='stroke-linecap="butt"')
    o += "".join(line(f"M{at(a, 19)}L{at(a, 23)}", STEEL[2], 1.8) for a in (-57, -28.5, 0))
    # mando de sintonía con su escala, volumen y toma de auriculares
    x, y, r = DIAL
    ticks = [math.radians(-130 + i * 26) for i in range(11)]
    o += "".join(line(f"M{x + (r+3.6)*math.sin(a):.1f} {y - (r+3.6)*math.cos(a):.1f}L{x + (r+5.6)*math.sin(a):.1f} {y - (r+5.6)*math.cos(a):.1f}", CREAM[2], 1.6) for a in ticks)
    o += knob(*DIAL) + knob(*VOLUME)
    return o + speaker() + circle(*JACK, 7.5, STEEL[1], DET) + circle(*JACK, 3, INK, 0)


def speaker():
    x, y, r = SPEAKER
    slots = "".join(rect(x - r, y - 17.2 + i * 7.6, 2 * r, 4, INK, 2, 0) + flat(f"M{x-r} {y-13.2+i*7.6:.1f}h{2*r}v1.3h{-2*r}Z", STEEL[1], .6) for i in range(5))
    return circle(x, y, r, STEEL[2], DET) + clip("altavoz", circle(x, y, r - 4.5, "#fff", 0), slots)


def power():
    """Alimentación: sale de detrás de la radio y baja por el pasacables de la mesa hasta la batería."""
    o = ellipse(279, 246, 9.5, 5, NAVY[3], DET) + ellipse(279, 246, 6, 2.6, INK, 0)
    return o + cable("M258 213C273 212 280 222 279 244")


# ---- osciloscopio ----
OX, OR, OT, OB = 298, 390, 163, 238
SCREEN = (306, 170, 60, 46)


def scope():
    o = flat(quad((OX, OB), (OR, OB), (405, 203), (414, 203), (398, 246), (OX, 246)), INK, .28)
    x, y, w, h = SCREEN
    f = rect(x, y, w, h, TEAL[4], 6, DET)
    grid = "".join(line(f"M{x+w*i/6:.1f} {y}v{h}", TEAL[3], 1.4, .8) for i in range(1, 6)) + "".join(line(f"M{x} {y+h*i/4:.1f}h{w}", TEAL[3], 1.4, .8) for i in range(1, 4))
    f += clip("osc", rect(x + 1.5, y + 1.5, w - 3, h - 3, "#fff", 4.5, 0), grid + flat(f"M{x+8} {y}h14l-18 {h}h-14Z", "#fff", .07))
    for i, r in enumerate((5.6, 4.4, 4.4)):
        f += circle(378, 177 + i * 16, r, NAVY[2], 2.6) + line(f"M378 {177+i*16}l{r*.45:.1f} {-r*.55:.1f}", CREAM[1], 1.8)
    o += box(OX, OR, OT, OB, 14, 33, (STEEL[0], STEEL[0], STEEL[1], STEEL[2], STEEL[3]), f)
    return o + "".join(line(f"M{327+i*14} 152l5 -11", STEEL[3], 3.4) for i in range(4))


# ---- auriculares y hoja ----
def cord(p0, p1, p2, p3, turns, r=3.6):
    """Cable rizado sobre una curva: vueltas inclinadas, cada una montada en la anterior."""
    d = f"M{p0[0]} {p0[1]}C{p1[0]} {p1[1]} {p2[0]} {p2[1]} {p3[0]} {p3[1]}"
    o = line(d, INK, 6) + line(d, STEEL[0], 2.2)
    def at(u):
        v = 1 - u
        return [v**3 * a + 3 * v * v * u * b + 3 * v * u * u * c + u**3 * e for a, b, c, e in zip(p0, p1, p2, p3)]
    for i in range(turns):
        u = .13 + .74 * i / (turns - 1)
        (x, y), (x2, y2) = at(u), at(u + .01)
        k = math.hypot(x2 - x, y2 - y)
        tx, ty = (x2 - x) / k, (y2 - y) / k
        s = f"M{x - ty*r - tx*1.4:.1f} {y + tx*r - ty*1.4:.1f}L{x + ty*r + tx*1.4:.1f} {y - tx*r + ty*1.4:.1f}"
        o += line(s, INK, 6.4) + line(s, STEEL[0], 2.6)
    return o


def headset():
    o = flat("M290 268q36 12 75 1l1 6q-38 6 -76 0Z", INK, .25)
    o += cord(JACK, (225, 277), (258, 271), (299, 266), 13) + circle(*JACK, 4.6, NAVY[2], 2.6)
    band = "M303 252C299 214.5 355 214.5 351 252"
    o += line(band, INK, 13) + line(band, NAVY[1], 6.4) + line("M307 238.5C310.5 227.8 318.5 225 326 224.9", NAVY[0], 2.4)
    for x, s in ((302, 1), (352, -1)):
        o += rect(x + (4 if s > 0 else -13), 243, 9, 26, NAVY[3], 4.5, DET) + rect(x - 9, 241, 17, 30, CREAM[2], 7, PART)
        o += flat(f"M{x-6} 248q1 -4.5 5 -4.5v25q-4 0 -5 -4.5Z", CREAM[1]) + circle(x + .5, 256, 3.2, CREAM[3], 2)
    return o


def note():
    s = flat("M3 4H43V37H3Z", INK, .22) + rect(0, 0, 39, 33, CREAM[1], 1.5, DET)
    s += "".join(line(f"M7 {8+i*6}h{w}", STEEL[1], 2.2) for i, w in enumerate((27, 21, 27, 14)))
    return flatlay(367, 245, s)


body = under() + table_top() + scope() + power() + radio() + headset() + note() + plate(112, 280, 210, 29, "COMUNICACIONES", 18.5, spacing=.5)

if __name__ == "__main__":
    render("radio_station", body, 457, 427)
