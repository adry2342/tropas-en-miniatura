"""Terminal de especialidades: monitor, soporte y consola. Medidas de la sala; esquina en (1103, 51)."""
from concurrent.futures import ThreadPoolExecutor
from kit import *

W, H = 458, 508
P = "specialty_terminal"

# ---- geometría que también usa terminal_life.gd ----
SCREEN = (108, 118, 224, 150)                     # x, y, ancho, alto
EMBLEM = (220, 182, 54)                           # centro y radio del medallón
DOTS = (166, 253, 18)                             # primer punto y separación (son siete)
POWER = (330, 281.5)                              # piloto del monitor
BUTTON = (346, 353)                               # base del botón rojo
KEYBOARD = (.2, .46, .735, .85)                   # u0, v0, u1, v1 de la zona de teclas
KEY_ROWS = ((1,) * 10, (1,) * 10, (1.5, 1.5, 4, 1.5, 1.5))


def top(u, v):
    """Punto de la cara de arriba de la consola: u de izquierda a derecha, v del fondo al borde."""
    return (51 + 9 * v) * (1 - u) + (376 + 22 * v) * u, 318 + 56 * v


def quad(u0, v0, u1, v1, fill, sw=DET, stroke=INK, lift=0):
    """Rectángulo tumbado sobre la consola; `lift` lo sube en vertical."""
    return path("M" + "L".join(f"{x:.2f} {y-lift:.2f}" for x, y in (top(u0, v0), top(u1, v0), top(u1, v1), top(u0, v1))) + "Z", fill, sw, stroke)


def screen_face(back, disc, ring, mark):
    """Fondo de la pantalla: liso, con el medallón del emblema y cuatro esquinas de encuadre."""
    x, y, w, h = SCREEN
    cx, cy, r = EMBLEM
    o = rect(x, y, w, h, back, 0, 0) + circle(cx, cy, r, disc, 3, ring)
    for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        px, py = x + w / 2 - sx * (w / 2 - 13), y + h / 2 - sy * (h / 2 - 13)
        o += line(f"M{px} {py+sy*13}V{py}H{px+sx*13}", mark, 2.6)
    return o


def screen():
    x, y, w, h = SCREEN
    shape = rect(x, y, w, h, "#fff", 11, 0)
    g = screen_face("#173c45", TEAL[3], TEAL[2], TEAL[3]) + flat(f"M{x} {y}h{w}v7h{-w}Z", INK, .35)
    return rect(x - 5, y - 5, w + 10, h + 10, NAVY[4], 15, DET) + clip("scr", shape, g) + rect(x, y, w, h, "none", 11, DET)


def screen_lit():
    """La pantalla avivada: se funde encima al pasar el ratón."""
    x, y, w, h = SCREEN
    return clip("scrl", rect(x + 1.5, y + 1.5, w - 3, h - 3, "#fff", 9.5, 0), screen_face("#1f535a", "#2f7b7a", TEAL[1], TEAL[2]))


def monitor():
    # Caja: fondo más estrecho, cara de arriba clara y frente
    o = path("M92.400 291.600L85 284.500Q81.600 281 81.400 276L78 104Q78 90 91 90H326Q333 90 337.500 94.300L347.600 104.400V286Z", NAVY[3], SIL)
    o += flat("M91 92.500H327.500Q332.500 92.500 336 95.500L342 101H102Q91 101 84.500 105L80.500 103Q81 92.500 91 92.500Z", NAVY[0])
    o += rect(88, 100, 264, 196, NAVY[1], 15, PART)
    o += flat("M103 102H337Q349 102 350 113Q347 107 337 107H103Q93 107 90 113Q91 102 103 102Z", NAVY[0])
    o += flat("M90 279V281Q90 294 103 294H337Q350 294 350 281V279Q349 288.500 337 288.500H103Q91 288.500 90 279Z", NAVY[2])
    return o + screen() + circle(*POWER, 4.6, NAVY[4], 2.4)


def stand():
    """Pie atornillado al fondo de la consola y columna que sujeta el monitor."""
    o = quad(.37, .03, .65, .26, NAVY[3], DET) + quad(.37, .03, .65, .26, NAVY[1], DET, lift=5)
    o += path("M196 292H240V320Q218 327 196 320Z", STEEL[2], DET)
    o += flat("M197.500 294h10v28.500q-6 -1 -10 -2.500Z", STEEL[1]) + flat("M228.500 294h10v26q-4 1.500 -10 2.500Z", STEEL[3])
    o += flat("M196 294H240V303H196Z", INK, .35)
    return o


def keyboard():
    u0, v0, u1, v1 = KEYBOARD
    o = quad(u0 - .018, v0 - .07, u1 + .018, v1 + .05, NAVY[4], DET) + quad(u0 - .018, v0 - .07, u1 + .018, v1 + .05, NAVY[3], DET, lift=2.5)
    dv = (v1 - v0) / len(KEY_ROWS)
    for r, row in enumerate(KEY_ROWS):
        at = 0
        for n in row:
            a, b = (u0 + (u1 - u0) * k / sum(row) for k in (at, at + n))
            o += quad(a + .0065, v0 + dv * (r + .1), b - .0065, v0 + dv * (r + .8), NAVY[0], 1.6, NAVY[0], lift=2.5)
            at += n
    return o


def console():
    # Costado, cara de arriba, zócalo y frente
    o = path("M60 374L51 318V390L64 446Z", NAVY[4], SIL)
    o += path("M51 318H376L398 374H60Z", STEEL[1], SIL) + flat("M54 320.500H374L376 326H55Z", STEEL[0], .9)
    o += rect(70, 440, 320, 17, NAVY[4], 3, SIL)
    o += path("M60 374H398V438Q398 446 390 446H68Q60 446 60 438Z", NAVY[1], SIL)
    o += flat("M62.500 376.500H395.500V382H62.500Z", NAVY[0]) + flat("M62.500 437H395.500V438Q395 443.500 390 443.500H68Q63 443.500 62.500 438Z", NAVY[2])
    # Rejillas a los lados del rótulo
    for x in (75, 361):
        for i in range(3):
            o += line(f"M{x} {401+i*9}h22", NAVY[4], 4.4)
    o += plate(110, 392, 238, 35, "ESPECIALIDADES", 22.5, spacing=.8)
    # Alojamiento del botón
    x, y = BUTTON
    return o + keyboard() + ellipse(x, y, 23, 10, NAVY[3], DET) + ellipse(x, y - 1.500, 18, 6.800, STEEL[2], 2.400)


def cup():
    """Taza esmaltada apoyada en la consola."""
    x, y = 80, 355
    handle = f"M{x+11} {y-21}h4q8 0 8 7q0 7 -8 8h-4"
    o = ellipse(x + 6, y - 1, 19, 6, INK, 0, extra='opacity=".25"')
    o += path(handle, "none", 9) + path(handle, "none", 3.600, CREAM[2])
    o += path(f"M{x-13} {y-27}V{y-5}q0 6 13 6t13 -6V{y-27}Z", CREAM[2], DET) + flat(f"M{x+4} {y-23}h7.500v18.500q0 3 -7.500 4.300Z", CREAM[3])
    return o + ellipse(x, y - 27, 13, 5, CREAM[1], DET) + ellipse(x, y - 26.500, 9, 2.800, WOOD[3], 0)


def cable_sockets():
    """Bocas de donde salen los dos cables pintados en el suelo (sala: x = 1352 y 1404)."""
    o = ""
    for x in (249, 301):
        o += path(f"M{x-13} 442h26v11q0 5 -5 5h-16q-5 0 -5 -5Z", STEEL[2], DET + .5) + flat(f"M{x-10} 444.500h20v3.500h-20Z", STEEL[0])
    return o


def button_cap():
    x, y = BUTTON
    return path(f"M{x-13} {y-8}V{y-2}q0 5 13 5t13 -5V{y-8}Z", RED[2], DET) + ellipse(x, y - 8, 13, 5.200, RED[1], DET) + \
        line(f"M{x-7} {y-9}q3 -1.800 7 -1.800", RED[0], 2.400)


def notice():
    """Aviso de especialidad lista: chapa dorada con admiración."""
    return circle(20, 20, 14.5, GOLD[1], DET) + line("M10.500 16.500A10.500 10.500 0 0 1 20 9.500", GOLD[0], 2.600) + \
        path("M17.400 12.500h5.200l-1.200 9.500h-2.800Z", INK, 1.400) + circle(20, 27, 2.300, INK, 0)


body = shadow(232, 452, 200, 30) + console() + cable_sockets() + stand() + monitor() + cup()

if __name__ == "__main__":
    # Cada imagen es un Chrome aparte: van a la vez
    with ThreadPoolExecutor(4) as pool:
        for job in [pool.submit(render, P, body, W, H),
                    pool.submit(render, P + "_lit", screen_lit(), SCREEN[2], SCREEN[3], x=SCREEN[0], y=SCREEN[1]),
                    pool.submit(render, P + "_notice", notice(), 40, 40),
                    pool.submit(render, P + "_button", button_cap(), 36, 32, x=328, y=332)]:
            job.result()
