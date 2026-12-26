"""Cartel de salida. El muñeco, la hoja de la puerta y el zumbido de la luz los dibuja exit_life.gd."""
from kit import *

W, H = 200, 84
DROP = 4        # lo que baja la caja para que se vean los tirantes
# Con este nombre y en negrita es como Chrome encuentra la letra redonda
ROUND = "'Arial Rounded MT','Arial Rounded MT Bold'"
SIGN = ("#8cc79a", "#4f9a68", "#3b7a52", "#2f6243", "#22362f")


def strut(x):
    """Tirante con su chapa atornillada al techo. Encima queda sitio para el contorno brillante."""
    o = rect(x - 3.5, 9, 7, 16, STEEL[1], 0, DET) + flat(f"M{x-1.8} 13.5h2v8h-2Z", STEEL[0], .9)
    return o + rect(x - 11, 5.5, 22, 6, STEEL[1], 2, DET) + flat(f"M{x-8} 7h16v1.6h-16Z", STEEL[0], .9)


def body():
    o = strut(46) + strut(154)
    # Caja metálica y panel de luz
    s = rect(11.5, 16.5, 177, 56, STEEL[2], 8, SIL) + flat("M18 19.5H182v2.6H18Z", STEEL[0], .9)
    s += rect(16, 23, 168, 43.5, SIGN[1], 4, DET)
    s += clip("pn", rect(17.5, 24.5, 165, 40.5, "#fff", 3, 0),
              flat("M17 24H183v5H17Z", SIGN[0], .75) + flat("M17 60H183v6H17Z", SIGN[2], .9))
    # Hueco de la puerta: noche dentro y marco blanco
    s += path("M22.5 61.5V30.5H40.5V61.5", SIGN[4], 3, "#fff")
    s += line("M21.5 61.6H72", "#fff", 2.6)
    s += text(128.7, 39, "SALIDA", 27, "#fff", spacing=1.2)
    s += text(128.7, 56.6, "MENÚ PRINCIPAL", 11.3, "#fff", ROUND, spacing=.2, extra='font-weight="bold"')
    return o + group(s, f'transform="translate(0 {DROP})"')


if __name__ == "__main__":
    render("exit_sign", body(), W, H)
