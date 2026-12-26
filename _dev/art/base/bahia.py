"""Bahía de las cápsulas: hueco de la pared, tubería y plataforma. Forma parte del fondo (la dibuja fondo.py)."""
from kit import *

AXES = [102 + i * 122 for i in range(6)]      # eje de cada cápsula


def niche():
    """Hueco oscuro con un paño por cápsula."""
    o = rect(38, 134, 748, 306, NAVY[4], 10, SIL)
    for c in AXES:
        o += flat(f"M{c-57} 142H{c+57}V436H{c-57}Z", NAVY[3])
    for c in AXES[:-1]:
        o += line(f"M{c+61} 142V436", NAVY[2], 3)
    return o + flat("M42 138H782V172H42Z", INK, .4)


def platform():
    """Plataforma de metal; la franja de peligro solo marca los extremos del canto."""
    o = path("M34 440H790L804 516H14Z", STEEL[2], SIL) + flat("M36 443H788l1 6H35Z", STEEL[1])
    for c in AXES[:-1]:
        x = c + 61
        o += line(f"M{x} 449L{960+(x-960)*1.028:.0f} 513", STEEL[3], 3, .7)
    for c in AXES:
        o += ellipse(c, 499, 62, 14, INK, 0, extra='opacity=".32"')
    o += rect(14, 516, 790, 18, STEEL[3], 0, 0) + flat("M14 518H804v4H14Z", STEEL[2])
    return o + hazard(14, 516, 76, 18, "hz_bahia_l", DET, 38) + hazard(728, 516, 76, 18, "hz_bahia_r", DET, 38) + rect(14, 516, 790, 18, "none", 0, SIL)


def pipe():
    """Tubería: pasa por las seis cápsulas, hace un codo y baja a la caja de conexiones."""
    y = 127
    run = f"M62 {y}H770Q800 {y} 800 157V168"
    o = line(run, INK, 27) + line(run, STEEL[3], 19) + line(f"M62 {y-1}H770Q801 {y-1} 801 157V168", CRYO[3], 11)
    o += line(f"M64 {y-4}H770Q795 {y-4} 803 148", CRYO[2], 3, .8)
    for x in (56, 285, 529, 765):
        o += rect(x - 8, y - 17, 16, 34, STEEL[1], 4) + flat(f"M{x-5} {y-14}h4v28h-4Z", STEEL[0], .6)
    o += rect(783, 150, 34, 12, STEEL[1], 4)
    # Caja de conexiones con rejilla
    o += rect(778, 164, 44, 40, NAVY[1], 6) + flat("M783 168h34v5h-34Z", NAVY[0], .7)
    return o + line("M788 183h24M788 192h24", NAVY[4], 3.5)


def bay():
    return niche() + platform() + pipe()
