"""Estilo común de la base (Centro de mando): paleta, trazo, piezas pequeñas y conversión de SVG a PNG.
Cada pieza se dibuja en SVG con las medidas de la sala (1920 × 1080) y Chrome la pasa a PNG sin abrir ventana."""
import pathlib, random, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parents[3]
OUT = ROOT / "Assets" / "CommandCenter"
SRC = pathlib.Path(__file__).resolve().parent / "svg"
BROWSERS = [r"C:\Program Files\Google\Chrome\Application\chrome.exe",
            r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"]

# ---- paleta: luz, base, sombra, fondo. Tonos apagados a propósito: la sala no debe competir con la interfaz ----
INK = "#1b2536"                                                    # contorno de todo
STEEL = ("#a9bfc6", "#728e9c", "#516c7c", "#35495a", "#233141")     # metal gris azulado
NAVY = ("#6b829e", "#435872", "#33455b", "#253346", "#192534")      # máquinas y pantallas apagadas
OLIVE = ("#aab687", "#7d8c60", "#5f6e4c", "#47553b", "#343f2e")     # material militar
WOOD = ("#d3a676", "#ad7a4b", "#885838", "#623f2a", "#452e21")
GOLD = ("#f1d798", "#dbae58", "#b5833c", "#82592c", "#5a3c1f")
CREAM = ("#fffaf0", "#fbeccb", "#e6cd9b", "#bf9f6c", "#8c7049")
RED = ("#eb9f8b", "#cf6250", "#a4463e", "#763236", "#4e2129")
TEAL = ("#c6efe7", "#6accbf", "#38988f", "#25696b", "#1b4850")      # holograma y pantallas encendidas
CRYO = ("#e0f3f7", "#a3d5e0", "#68a9bf", "#447c98", "#305a77")      # líquido criogénico
GREEN = ("#d0e8b8", "#88c46b", "#5a9755", "#3f6b46", "#2b4836")
AMBER = "#e6ac4a"

# Trazos: SIL silueta, PART piezas dentro de la silueta, DET detalle, HAIR rayas finas
SIL, PART, DET, HAIR = 5, 4, 3, 2
TITLE = "'Showcard Gothic'"          # rótulos grandes, como los botones del juego
TEXT = "'Arial Rounded MT'"          # letra pequeña (con este nombre la encuentra Chrome)


def path(d, fill="none", w=PART, stroke=INK, extra=""):
    return f'<path d="{d}" fill="{fill}" stroke="{stroke if w else "none"}" stroke-width="{w}" {extra}/>'


def flat(d, fill, op=1.0, extra=""):
    """Mancha sin contorno: luz o sombra dentro de una pieza."""
    return f'<path d="{d}" fill="{fill}" stroke="none" opacity="{op}" {extra}/>'


def line(d, color=INK, w=DET, op=1.0, extra=""):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" opacity="{op}" {extra}/>'


def rect(x, y, w, h, fill, r=0, sw=PART, stroke=INK, extra=""):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" stroke="{stroke if sw else "none"}" stroke-width="{sw}" {extra}/>'


def circle(x, y, r, fill, sw=DET, stroke=INK, extra=""):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" stroke="{stroke if sw else "none"}" stroke-width="{sw}" {extra}/>'


def ellipse(x, y, rx, ry, fill, sw=PART, stroke=INK, extra=""):
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{fill}" stroke="{stroke if sw else "none"}" stroke-width="{sw}" {extra}/>'


def group(body, extra=""):
    return f"<g {extra}>{body}</g>"


def clip(id_, shape, body):
    """Recorta `body` con la forma `shape` (cualquier etiqueta SVG)."""
    return f'<clipPath id="{id_}">{shape}</clipPath><g clip-path="url(#{id_})">{body}</g>'


def text(x, y, s, size, fill, font=TITLE, outline=0, ink=INK, spacing=0, anchor="middle", extra=""):
    """Rótulo. `y` es el centro óptico de las mayúsculas. `outline` = grosor del borde oscuro."""
    base = y + size * 0.355
    st = f'stroke="{ink}" stroke-width="{outline * 2}" paint-order="stroke"' if outline else 'stroke="none"'
    if font == TEXT and "font-weight" not in extra:
        extra += ' font-weight="bold"'
    return (f'<text x="{x}" y="{base:.2f}" font-family="{font}" font-size="{size}" text-anchor="{anchor}" '
            f'letter-spacing="{spacing}" fill="{fill}" {st} {extra}>{s}</text>')


def screw(x, y, r=5):
    return circle(x, y, r, STEEL[0], 2.5) + line(f"M{x-r*.45} {y+r*.45}L{x+r*.45} {y-r*.45}", STEEL[3], 1.8)


def led(x, y, color, r=7):
    """Piloto encendido con brillo."""
    return circle(x, y, r * 1.9, color, 0, extra='opacity=".22"') + circle(x, y, r, color, 2.8) + \
        circle(x - r * .3, y - r * .35, r * .32, "#fff", 0, extra='opacity=".9"')


def hazard(x, y, w, h, id_, sw=PART, step=44, slant=.8):
    """Banda de peligro amarilla y oscura."""
    s = "".join(flat(f"M{x+i} {y+h}l{h*slant} {-h}h{step/2}l{-h*slant} {h}Z", "#2c3444")
                for i in range(int(-h * slant - step), int(w + step), step))
    return rect(x, y, w, h, GOLD[1], 0, 0) + clip(id_, rect(x, y, w, h, "#fff", 0, 0), s +
        flat(f"M{x} {y}h{w}v{h*.22}h{-w}Z", "#fff", .2) + flat(f"M{x} {y+h*.74}h{w}v{h*.26}h{-w}Z", INK, .18)) + \
        (rect(x, y, w, h, "none", 0, sw) if sw else "")


def plate(x, y, w, h, s, size, fill=GOLD, color=INK, r=5, font=TITLE, screws=True, spacing=1):
    """Placa atornillada con rótulo centrado en (x + w/2, y + h/2)."""
    b = rect(x, y, w, h, fill[1], r) + flat(f"M{x+4} {y+3}h{w-8}v{h*.22:.1f}h{8-w}Z", fill[0], .9) + \
        flat(f"M{x+4} {y+h-3-h*.16:.1f}h{w-8}v{h*.16:.1f}h{8-w}Z", fill[2], .9)
    if screws:
        b += screw(x + 11, y + h / 2, 3.6) + screw(x + w - 11, y + h / 2, 3.6)
    return b + text(x + w / 2, y + h / 2, s, size, color, font, spacing=spacing)


def shadow(cx, cy, rx, ry, op=.3):
    """Sombra de contacto en el suelo: dos óvalos planos, como los de las tropas."""
    return ellipse(cx, cy, rx, ry, INK, 0, extra=f'opacity="{op*.55}"') + \
        ellipse(cx, cy, rx * .92, ry * .8, INK, 0, extra=f'opacity="{op*.6}"')


def render(name, body, w, h, scale=1.5, x=0, y=0, out=None):
    """Guarda el SVG fuente y su PNG transparente de (w × h) × scale."""
    SRC.mkdir(exist_ok=True)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{x} {y} {w} {h}" '
           f'stroke-linejoin="round" stroke-linecap="round">\n{body}\n</svg>')
    (SRC / f"{name}.svg").write_text(svg.replace("><", ">\n<"), encoding="utf-8")
    browser = next(b for b in BROWSERS if pathlib.Path(b).exists())
    dest = pathlib.Path(out or OUT / f"{name}.png")
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        page = pathlib.Path(tmp) / "p.html"
        page.write_text(f"<!DOCTYPE html><meta charset=utf-8><style>*{{margin:0}}html{{overflow:hidden}}svg{{display:block}}</style>{svg}", encoding="utf-8")
        subprocess.run([browser, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
                        f"--user-data-dir={tmp}\\u", "--default-background-color=00000000",
                        f"--force-device-scale-factor={scale}", f"--window-size={max(w, 520)},{h + 200}",
                        f"--screenshot={tmp}\\s.png", page.as_uri()], check=True, capture_output=True, timeout=90)
        from PIL import Image
        im = Image.open(f"{tmp}\\s.png").convert("RGBA").crop((0, 0, round(w * scale), round(h * scale)))
        # De golpe: si Godot importa a la vez, nunca ve la imagen a medio escribir
        part = dest.with_suffix(".part")
        im.save(part, "PNG", optimize=True)
        part.replace(dest)
    print(name, im.size, dest.stat().st_size // 1024, "KB")
    return im
