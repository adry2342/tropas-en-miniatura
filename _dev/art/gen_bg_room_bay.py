# Fondo del Centro de mando (1920×1080) con la bahía criogénica adaptada al número de cápsulas.
#
# El generador original de la sala no se conserva. Se parte de bg_room_base.png (sala con cinco
# bahías, en esta misma carpeta) y se rehace por código solo la zona de la bahía, reutilizando sus
# propias texturas: pared, tubería con luces, luminarias, techo, cartel y plataforma. La bajante
# original, que cortaba el ala del emblema y acababa en el aire, se sustituye por un codo con bridas
# que entra en una caja de conexión. El ala se completa con la derecha, que es su espejo.
# De x = 850 en adelante la imagen queda idéntica al original (emblema, rótulo, rejillas, hangar…).
#
#   python _dev/art/gen_bg_room_bay.py            → Assets/CommandCenter/bg_room.png y layout.json
#   python _dev/art/gen_bg_room_bay.py --comprobar → además falla si TUBE_POSITIONS no coincide
#
# Después hay que reimportar (abrir el editor o `godot --headless --import`).
import json, re, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
BASE = Path(__file__).with_name("bg_room_base.png")
OUT = ROOT / "Assets/CommandCenter"

# ---------------------------------------------------------------- geometría de la bahía
TUBES, PITCH = 6, 122                 # cápsulas y separación entre ejes
TUBE_X0, TUBE_Y = -4, 87              # esquina del primer sprite (212×458, eje en x = 106)
AXIS = [TUBE_X0 + 106 + PITCH * i for i in range(TUBES)]
CENTER = (AXIS[0] + AXIS[-1]) // 2    # eje de la bahía: cartel y luminarias simétricos a él
BASE_CY, BASE_RX, RATIO = TUBE_Y + 412, 58, 0.27   # apoyo de la cápsula (gen_cryo_tube.py)
GROW = 10                             # lo que se alarga la plataforma por la derecha
WING = 772                            # punta del ala izquierda del emblema (espejo: x → 1919 - x)
PX, PR = 800, 10                      # eje y radio de la bajada a la caja de conexión
BOX = (780, 174, 820, 209)            # caja de conexión: a la derecha de la cápsula y sobre el ala
CEIL = 62                             # retranqueo del falso techo para descubrir tuberías y cartel
LAMPS = [(AXIS[1] + AXIS[2]) // 2, (AXIS[-3] + AXIS[-2]) // 2]
SEAM = 148                            # ancho de los paneles de la pared

src = np.array(Image.open(BASE).convert("RGB")).astype(float)
H, W, _ = src.shape
img = src.copy()


def blur(a, r):
    """Desenfoque gaussiano de un mapa float (alto×ancho) sin pasar por 8 bits."""
    k = np.exp(-0.5 * (np.arange(-3 * r, 3 * r + 1) / r) ** 2)
    k /= k.sum()
    for ax in (0, 1):
        pad = [(3 * r, 3 * r) if i == ax else (0, 0) for i in range(2)]
        a = np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), ax, np.pad(a, pad, "edge"))
    return a


# ---------------------------------------------------------------- pared
def wall_light(y0, y1):
    """Luz de la pared por fila, ajustada solo con columnas limpias (sin foco, juntas ni bajante)."""
    xs = np.r_[74:200, 462:764]
    xs = xs[np.min(np.abs(xs[:, None] - (218 + SEAM * np.arange(-1, 5))), axis=1) > 10]
    t, tx = (np.arange(W) - 420) / 350, (xs - 420) / 350
    A = np.vander(tx, 3)
    out = np.empty((y1 - y0, W, 3))
    for c in range(3):
        out[:, :, c] = (np.vander(t, 3) @ np.linalg.lstsq(A, src[y0:y1][:, xs, c].T, rcond=None)[0]).T
    return out


Y0, Y1 = 141, 440
light = wall_light(Y0, Y1)
clean = src[Y0:Y1].copy()


def fill_wall(x0, x1, shift, y1=Y1, skip=None):
    """Pared limpia en [x0, x1): textura del panel situado a `shift` px con la luz del destino."""
    h = y1 - Y0
    clean[:h, x0:x1] = (src[Y0:y1, x0 + shift:x1 + shift] - light[:h, x0 + shift:x1 + shift]
                        + light[:h, x0:x1])
    # corrección lineal para que los dos extremos empalmen sin escalón
    def gap(a, b):
        return np.median(src[Y0:y1, a:b] - (src[Y0:y1, a + shift:b + shift] - light[:h, a + shift:b + shift]
                                            + light[:h, a:b]), axis=1, keepdims=True)
    g0 = gap(x0 - 16, x0)
    g1 = gap(x1, x1 + 6)
    if skip:                          # filas con pintura en el extremo derecho: luz de las vecinas
        a, b = skip[0] - Y0, skip[1] - Y0
        g1[a:b] = np.median(np.r_[g1[a - 8:a], g1[b:b + 8]], axis=0)
    clean[:h, x0:x1] += g0 + (g1 - g0) * np.linspace(0, 1, x1 - x0)[None, :, None]


LX0, LX1 = 206, 456                   # foco original (eje en x = 330) con su cono
fill_wall(LX0, LX1, 2 * SEAM)
lamp = src[Y0:Y1, LX0:LX1] - clean[:, LX0:LX1]
soft = np.dstack([blur(lamp[:, :, c], 2) for c in range(3)])
fix = np.zeros(lamp.shape[:2])        # la carcasa y el tubo conservan su nitidez
fix[148 - Y0:176 - Y0, 305 - LX0:355 - LX0] = 1
fix = blur(fix, 2)[:, :, None]
yy, xx = np.mgrid[0:lamp.shape[0], 0:lamp.shape[1]]
fade = np.clip(np.minimum(xx, lamp.shape[1] - 1 - xx) / 16, 0, 1)[:, :, None]
lamp = (lamp * fix + soft * (1 - fix)) * fade
fill_wall(764, 790, -SEAM, 360, (214, 248))   # hueco de la bajante original
# Punta del ala que ocultaba la bajante: pintura del ala derecha, reflejada
rows, xs = np.arange(216, 246), np.arange(766, 790)
paint = src[rows][:, 1919 - xs] - np.median(src[rows, 1150:1180], axis=1, keepdims=True)
on = (src[rows][:, 1919 - xs, 1] > src[rows][:, 1919 - xs, 2])
on |= np.roll(on, 1, 1) | np.roll(on, -1, 1)
# el desgaste de la pintura enlaza con el tramo que ya se veía (x ≥ 790)
seen = np.median(src[rows, 790:795], axis=1) - clean[rows - Y0, 784:790].mean(axis=1)
step = seen - np.median(paint[:, -5:], axis=1)
step[~on[:, -1]] = 0
step = np.stack([np.convolve(np.pad(step[:, c], 1, "edge"), [0.25, 0.5, 0.25], "valid") for c in range(3)], 1)
paint += step[:, None] * np.exp(-(789 - xs) / 9)[None, :, None]
clean[216 - Y0:246 - Y0, 766:790] += paint * on[:, :, None]
img[Y0:Y1, 70:790] = clean[:, 70:790]
for cx in LAMPS:
    x = LX0 + cx - 330
    img[Y0:Y1, x:x + LX1 - LX0] += lamp

# ---------------------------------------------------------------- techo, tuberías y cartel
EDGE = 556                            # canto del falso techo
upper = src[:118].copy()
SIGN = (219, 560, 69, 105)            # x0, x1, y0, y1
sign = src[SIGN[2]:SIGN[3], SIGN[0]:SIGN[1]].copy()
sign[:, EDGE - SIGN[0]:] = sign[:, :SIGN[1] - EDGE][:, ::-1]   # canto derecho, tapado por el techo
# pared tras el cartel: tramo libre de la izquierda, en espejo para que no se repita la junta
free = np.arange(80, 214)
for x in range(SIGN[0], EDGE):
    k = (x - SIGN[0]) % (2 * len(free))
    upper[62:, x] = src[62:118, free[-1 - k] if k < len(free) else free[k - len(free)]]
top = upper.copy()
# tuberías: se prolongan con el tramo situado una abrazadera (130 px) antes
gain = np.median(upper[:62, EDGE - 8:EDGE], axis=1) / np.median(upper[:62, EDGE - 138:EDGE - 130], axis=1)
top[:, EDGE:EDGE + CEIL] = upper[:, EDGE - 130:EDGE - 130 + CEIL]
top[:62, EDGE:EDGE + CEIL] *= np.clip(gain, 0.8, 1.3)[:, None]    # misma luz que el tramo que continúa
top[:, EDGE + CEIL:EDGE + CEIL + 4] = src[:118, EDGE:EDGE + 4]
top[69:105, EDGE + CEIL:EDGE + CEIL + 4] = src[30:66, EDGE:EDGE + 4]  # canto continuo sin cartel
img[:118, 70:EDGE + CEIL + 4] = top[:, 70:EDGE + CEIL + 4]
sx = CENTER - (SIGN[1] - SIGN[0]) // 2
img[SIGN[2]:SIGN[3], sx:sx + SIGN[1] - SIGN[0]] = sign

# ---------------------------------------------------------------- tubería con luces y bajante
P0, P1 = 118, 141
pipe = src[P0:P1].copy()
leds = [110 + 70 * i for i in range(10)]
R = 7
for x in leds:                        # tubería apagada
    t = np.linspace(0, 1, 2 * R + 1)[None, :, None]
    pipe[:, x - R:x + R + 1] = pipe[:, [x - R - 1]] * (1 - t) + pipe[:, [x + R + 1]] * t
led = np.mean([src[P0:P1, x - R:x + R + 1] - pipe[:, x - R:x + R + 1] for x in leds], axis=0)
pipe[:, 764:783] = pipe[:, 744:763]
for i in range(2 * TUBES - 1):        # una luz en el eje de cada cápsula y otra entre cada dos
    x = AXIS[0] + PITCH * i // 2
    pipe[:, x - R:x + R + 1] += led
# pared y techo tras el codo antiguo, con el material de la derecha
shift = np.median(src[P0:P1, 791:806] - src[P0:P1, 821:836], axis=1, keepdims=True)
img[P0:P1, 764:790] = src[P0:P1, 820:846] + shift
img[116:P0, 764:790] = src[116:P0, 738:764]

# Codo, bridas y caja de conexión, a 4× y reducidos
S = 4
OX, OY, OW, OH = 768, 108, 64, 112    # recuadro de trabajo
gy, gx = np.mgrid[0:OH * S, 0:OW * S]
gx, gy = OX + (gx + 0.5) / S, OY + (gy + 0.5) / S
rgb, alpha = np.zeros((OH * S, OW * S, 3)), np.zeros((OH * S, OW * S))
across = np.median(src[118:138, 745:762], axis=1)            # perfil de la tubería, de arriba abajo
down = np.median(src[150:200, 770:790], axis=0)              # perfil de la bajante, de izquierda a derecha


def profile(prof, t):
    t = np.clip(t, 0, 1) * (len(prof) - 1)
    return np.dstack([np.interp(t, np.arange(len(prof)), prof[:, c]) for c in range(3)])


def put(mask, color):
    rgb[mask] = np.broadcast_to(color, rgb.shape)[mask]
    alpha[mask] = 1


def plate(x0, y0, x1, y1, r):
    """Máscara de rectángulo redondeado."""
    qx = np.abs(gx - (x0 + x1) / 2) - (x1 - x0) / 2 + r
    qy = np.abs(gy - (y0 + y1) / 2) - (y1 - y0) / 2 + r
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) <= r


CX_, CY_, RO = PX - PR - 8, 146, 28   # centro de giro del codo; radio exterior 28, interior 8
rho = np.hypot(gx - CX_, gy - CY_)
ang = np.clip(np.arctan2(gx - CX_, CY_ - gy) / (np.pi / 2), 0, 1)[:, :, None]
turn = ang * ang * (3 - 2 * ang)      # la luz pasa del lomo superior al costado izquierdo
put((gx >= CX_) & (gy <= CY_) & (rho <= RO) & (rho >= RO - 20),
    profile(across, (RO - rho) / 20) * (1 - turn) + profile(down, (rho - RO + 20) / 20) * turn)
put((np.abs(gx - PX) <= PR) & (gy > CY_) & (gy < BOX[1] + 2), profile(down, (gx - PX + PR) / 20))
STEEL = np.array([[26, 33, 40], [104, 118, 130], [88, 101, 112], [58, 69, 79], [30, 38, 45], [18, 23, 28]], float)


def flange(x0, y0, x1, y1, horizontal):
    put(plate(x0, y0, x1, y1, 1), np.array([12, 16, 20.]))
    t = (gx - x0) / (x1 - x0) if horizontal else (gy - y0) / (y1 - y0)
    put(plate(x0 + 0.7, y0 + 0.7, x1 - 0.7, y1 - 0.7, 0.8), profile(STEEL, t))


x0, y0, x1, y1 = BOX
put(plate(x0, y0, x1, y1, 3), np.array([13, 18, 22.]))
t = ((gy - y0) / (y1 - y0))[:, :, None]
put(plate(x0 + 1, y0 + 1, x1 - 1, y1 - 1, 2.5), np.array([64, 80, 90.]) * (1 - t) + np.array([34, 45, 52.]) * t)
put(plate(x0 + 2, y0 + 2, x1 - 1, y1 - 1, 2), np.array([49, 62, 71.]) * (1 - t) + np.array([29, 39, 46.]) * t)
put(plate(x0 + 8, y0 + 9, x1 - 8, y1 - 7, 1.5), np.array([17, 23, 28.]))       # registro rehundido
for k in range(3):                    # rejilla, como las de la pared
    put(plate(x0 + 10, y0 + 12 + 4.5 * k, x1 - 21, y0 + 13.8 + 4.5 * k, 0.5), np.array([62, 78, 86.]))
for bx in (x0 + 4.5, x1 - 4.5):       # tornillos
    for by in (y0 + 5, y1 - 4.5):
        put(np.hypot(gx - bx, gy - by) <= 1.7, np.array([14, 18, 22.]))
        put(np.hypot(gx - bx + 0.3, gy - by + 0.4) <= 1.1, np.array([118, 134, 144.]))
flange(CX_ - 6, 115, CX_, 141, False)           # brida de la tubería
flange(PX - PR - 3, CY_, PX + PR + 3, CY_ + 6, True)               # brida del codo
flange(PX - PR - 4, BOX[1] - 5, PX + PR + 4, BOX[1] + 2, True)     # prensaestopas de la caja

img[P0:P1, 70:CX_] = pipe[:, 70:CX_]
small = alpha.reshape(OH, S, OW, S).mean((1, 3))
color = (rgb * alpha[:, :, None]).reshape(OH, S, OW, S, 3).mean((1, 3)) / np.maximum(small, 1e-6)[:, :, None]
cast = blur(np.pad(small, ((3, 0), (3, 0)))[:OH, :OW], 2)    # sombra sobre la pared
cast[:P0 + 2 - OY] = 0                # el techo sobresale: no la recibe
cast[BOX[3] - OY:] *= np.clip((215 - OY - np.arange(BOX[3] - OY, OH)) / 5, 0, 1)[:, None]   # ni el ala
spot = img[OY:OY + OH, OX:OX + OW]
spot *= 1 - 0.55 * cast[:, :, None]
spot += small[:, :, None] * (color - spot)
img[182:182 + P1 - P0, x1 - 13 - R:x1 - 12 + R] += led             # piloto, como las luces de la tubería

# ---------------------------------------------------------------- plataforma del suelo
# Se estira en perspectiva (fuga en x = 960) hasta el nuevo borde y se apoya sobre las losas, que no cambian.
F0, F1 = 440, 534
for y in range(F0, F1):
    s = 1 + 0.047 * (y - 440) / 90
    left, e0 = 960 - 890 * s, 960 - 176 * s     # bordes izquierdo y derecho originales
    e1 = e0 + GROW
    x = np.arange(int(np.ceil(left)), int(e1) + 1)
    u = left + (x - left) * (e0 - left) / (e1 - left)
    i = np.floor(u).astype(int)
    f = (u - i)[:, None]
    row = src[y, i] * (1 - f) + src[y, i + 1] * f
    rim = np.clip(1.1 - np.abs(x + 0.5 - e1 + 0.9), 0, 1)[:, None] * (0.45 if y < 520 else 0)
    row = row * (1 + rim)             # canto iluminado
    w = np.where(x == x[-1], e1 - int(e1), 1)[:, None]
    img[y, x] = row * w + src[y, x] * (1 - w)
    edge = np.arange(x[-1] + 1, x[-1] + 7)      # sombra del canto sobre la losa
    img[y, edge] *= 1 - 0.45 * np.exp(-(edge - x[-1] - 1) / 2)[:, None]

# Sombra de contacto y asiento de cada cápsula, con la misma elipse que su base
shade, ring = Image.new("L", (850 * S, 130 * S)), Image.new("L", (850 * S, 130 * S))
ds, dr = ImageDraw.Draw(shade), ImageDraw.Draw(ring)
for cx in AXIS:
    def box(rx, cy=BASE_CY - 420):
        return [int(S * v) for v in (cx - rx, cy - rx * RATIO, cx + rx, cy + rx * RATIO)]
    ds.ellipse(box(BASE_RX + 5, BASE_CY - 419), fill=115)
    dr.arc(box(BASE_RX + 3), 0, 180, fill=120, width=S)
shade = np.array(shade.filter(ImageFilter.GaussianBlur(3 * S)).resize((850, 130), Image.LANCZOS)) / 255
ring = np.array(ring.resize((850, 130), Image.LANCZOS)) / 255
zone = img[420:550, :850]
zone *= 1 - shade[:, :, None]
zone += ring[:, :, None] * (np.array([92, 190, 205]) - zone)

# ---------------------------------------------------------------- salida y comprobaciones
out = np.clip(np.rint(img), 0, 255).astype(np.uint8)
original = src.astype(np.uint8)
assert (out[:, 850:] == original[:, 850:]).all(), "se ha tocado el emblema o el resto de la sala"
assert (out[215:250, 790:850] == original[215:250, 790:850]).all(), "se ha tocado el ala izquierda"
assert AXIS[-1] + BASE_RX < WING, "la última cápsula tapa el ala"
assert (out[550:] == original[550:]).all(), "se ha tocado el suelo fuera de la bahía"
Image.fromarray(out).convert("RGBA").save(OUT / "bg_room.png", optimize=True)

path = OUT / "layout.json"
layout = json.loads(path.read_text(encoding="utf-8"))
layout["tubes"] = [{"x": cx - 106, "y": TUBE_Y} for cx in AXIS]
layout["labels"]["tubes"] = [[cx, 530] for cx in AXIS]
path.write_text(json.dumps(layout, indent=2, ensure_ascii=False), encoding="utf-8", newline="\n")

code = (ROOT / "Scripts/UI/command_center.gd").read_text(encoding="utf-8")
line = re.search(r"const TUBE_POSITIONS.*", code).group(0)
want = [(cx - 106, TUBE_Y) for cx in AXIS]
same = [(int(a), int(b)) for a, b in re.findall(r"Vector2\((-?\d+), (-?\d+)\)", line)] == want
print("bahía", TUBES, "cápsulas, ejes", AXIS, "caja de conexión", BOX)
if not same:
    print("AVISO: copia en command_center.gd: TUBE_POSITIONS =",
          "[" + ", ".join("Vector2(%d, %d)" % p for p in want) + "]")
    if "--comprobar" in sys.argv:
        sys.exit(1)
