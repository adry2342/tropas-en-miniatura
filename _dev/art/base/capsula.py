"""Cápsula criogénica en dos imágenes: el fondo (toma, tapa, líquido y base) y el cristal que va delante del soldado.
La superficie del líquido, las burbujas y las luces las dibuja tube_life.gd."""
from kit import *

W, H = 212, 458
CX = 106
# Cristal: bordes, nivel del líquido y suelo
GL, GR = 56, 156
SURFACE, FLOOR = 141, 372


def drum(half, y0, y1, bow, c, id_):
    """Cilindro visto algo desde arriba, centrado en CX: los dos cantos se curvan hacia abajo `bow`."""
    l, r, n = CX - half, CX + half, half * 2
    d = f"M{l} {y0}Q{CX} {y0+bow*2} {r} {y0}V{y1}Q{CX} {y1+bow*2} {l} {y1}Z"
    band = lambda a, b, tone, op: flat(f"M{l+n*a:.1f} {y0-2}H{l+n*b:.1f}V{y1+bow*2}H{l+n*a:.1f}Z", tone, op)
    s = band(0, .07, c[2], 1) + band(.15, .33, c[0], .5) + band(.74, 1, c[2], 1)
    return path(d, c[1], 0) + clip(id_, path(d, "#fff", 0), s) + path(d, "none", PART)


def glass_body():
    """Líquido con su hueco de aire y el suelo por el que entra la luz."""
    shape = f"M{GL} 110V{FLOOR}Q{CX} {FLOOR+26} {GR} {FLOOR}V110Z"
    s = (f'<linearGradient id="liq" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#41738a"/>'
         f'<stop offset="1" stop-color="#679dae"/></linearGradient>'
         f'<radialGradient id="halo"><stop offset="0" stop-color="{CRYO[1]}" stop-opacity=".42"/>'
         f'<stop offset="1" stop-color="{CRYO[1]}" stop-opacity="0"/></radialGradient>')
    s += rect(GL, 110, GR - GL, 290, "url(#liq)", 0, 0) + ellipse(CX, 285, 58, 105, "url(#halo)", 0)
    # Cantos del cristal, más hondos
    s += flat(f"M{GL} 110h9V400h-9Z", CRYO[4], .4) + flat(f"M{GR} 110h-12V400h12Z", CRYO[4], .5)
    # Hueco de aire
    s += rect(GL, 100, GR - GL, SURFACE - 100, "#2a4a60", 0, 0) + flat(f"M{GL} 100H{GR}V125Q{CX} 135 {GL} 125Z", INK, .3)
    # Suelo
    s += ellipse(CX, FLOOR - 2.5, 47, 10, CRYO[3], 2, CRYO[4]) + ellipse(CX, FLOOR - 2.5, 37, 7, "#8dc3d1", 0)
    return clip("gb", path(shape, "#fff", 0), s) + path(shape, "none", PART)


def cap():
    """Toma que abraza la tubería de la bahía, cuello y tapa."""
    o = drum(49, 82, 103, 5, STEEL, "cw") + ellipse(CX, 82, 49, 11, STEEL[1]) + ellipse(CX - 2, 80.6, 42, 7, STEEL[0], 0, extra='opacity=".6"')
    o += drum(17, 72, 79, 2.5, STEEL, "nf") + drum(11, 52, 73, 2, STEEL, "nk")
    o += rect(88, 26, 36, 29, STEEL[1], 5) + flat("M92 30h28v5h-28Z", STEEL[0], .7) + flat("M92 46h28v5h-28Z", STEEL[2])
    return o


def collar():
    return drum(57, 105, 119, 5, NAVY, "cl")


def base():
    """Zócalo y el aro que sujeta el cristal."""
    return drum(56, 384, 413, 7.5, NAVY, "bs") + drum(57, 373, 384, 7, STEEL, "rm")


def front():
    """Cristal delantero: brillos a los lados; el centro queda limpio para que se vea al soldado."""
    shape = f"M{GL+2} 121Q{CX} 131 {GR-2} 121V{FLOOR}Q{CX} {FLOOR+11} {GL+2} {FLOOR}Z"
    s = flat("M64 100h7V400h-7Z", "#fff", .26) + flat("M74 100h2.5V400h-2.5Z", "#fff", .2) + flat("M145 100h3.5V400h-3.5Z", "#fff", .2)
    return clip("fr", path(shape, "#fff", 0), s)


if __name__ == "__main__":
    render("cryo_tube_back", glass_body() + cap() + collar() + base(), W, H)
    render("cryo_tube_front", front(), W, H)
