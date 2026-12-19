"""Genera los iconos y el logo de arranque. Requiere Pillow y resvg-py."""
from io import BytesIO
from pathlib import Path

from PIL import Image
from resvg_py import svg_to_bytes

OUT = Path(__file__).resolve().parents[2] / "Assets" / "Branding"
BG = "#16243d"

DEFS = """
<defs>
  <linearGradient id="sky" x2="0" y2="1">
    <stop stop-color="#1673a8"/><stop offset=".6" stop-color="#38c9d6"/>
    <stop offset="1" stop-color="#92f3dc"/>
  </linearGradient>
  <linearGradient id="shell" x1=".2" y1="0" x2=".6" y2="1">
    <stop stop-color="#b5db67"/><stop offset=".45" stop-color="#83b94a"/>
    <stop offset="1" stop-color="#438155"/>
  </linearGradient>
  <linearGradient id="skin" x2="0" y2="1">
    <stop stop-color="#ff9957"/><stop offset="1" stop-color="#ffcc88"/>
  </linearGradient>
  <linearGradient id="gold" x2="0" y2="1">
    <stop stop-color="#fff199"/><stop offset=".58" stop-color="#ffcf32"/>
    <stop offset="1" stop-color="#ff9224"/>
  </linearGradient>
</defs>
"""

TILE = """
<rect x="3" y="3" width="506" height="506" rx="117" fill="#10192e"/>
<rect x="16" y="16" width="480" height="480" rx="105" fill="#96f8fa"/>
<rect x="16" y="24" width="480" height="472" rx="105" fill="url(#sky)"/>
<path d="M22 425Q193 316 496 310V391Q496 496 391 496H121Q45 496 22 425" fill="#146f92" opacity=".27"/>
"""

# Silueta de tres cuartos. La visera y las insignias siguen la curva del casco.
HEAD = """
<g stroke="#191627" stroke-linecap="round" stroke-linejoin="round" stroke-width="16">
  <path fill="#62352c" d="M86 236L407 166Q441 218 418 270L365 397
    L175 428L127 432L136 409L95 405L106 374Q71 362 66 334L91 335Q60 296 86 236Z"/>
  <path fill="#b35131" stroke="none" d="M82 282L196 263L161 314L135 288L112 322Z"/>
  <path fill="#dc7041" d="M145 312L182 228L390 199Q431 232 421 311
    Q422 330 436 344Q450 362 427 378Q409 445 326 458Q234 474 175 407
    Q104 414 105 352Q104 318 145 312Z"/>
  <path fill="url(#skin)" stroke="none" d="M199 302L403 246Q418 270 413 307
    Q411 331 430 350Q440 362 420 372Q387 429 306 433Q238 434 203 381Z"/>
  <path fill="#b04b32" opacity=".75" stroke="none" d="M179 243L399 214L413 264
    Q319 250 202 328Z"/>
  <path fill="#703524" stroke-width="13" d="M136 275L250 236L231 305L209 293L191 352
    L171 353L152 317Z"/>
  <path fill="#ffb571" stroke-width="13" d="M189 346C175 297 106 307 109 357Q114 405 169 400"/>
  <path fill="none" stroke="#bc5838" stroke-width="13" d="M137 362Q142 339 161 354"/>
  <!-- Mirada y sonrisa -->
  <path fill="white" stroke="none" d="M272 289Q328 286 331 318C337 375 249 382 248 334Q246 305 272 289Z"/>
  <ellipse cx="303" cy="324" rx="25" ry="38" fill="#191627" stroke="none"/>
  <circle cx="310" cy="311" r="8" fill="white" stroke="none"/>
  <path fill="white" stroke="none" d="M372 295Q403 263 409 303Q415 341 392 344Q372 343 372 295Z"/>
  <ellipse cx="395" cy="307" rx="14" ry="32" fill="#191627" stroke="none"/>
  <circle cx="399" cy="295" r="5" fill="white" stroke="none"/>
  <path fill="#191627" stroke-width="7" d="M237 273L250 259L338 297L332 308ZM369 288L403 251L410 265L374 299Z"/>
  <path d="M316 393Q349 409 379 379" stroke-width="13" fill="none"/>
  <path d="M227 363L253 375M217 380L240 391" stroke-width="10" stroke="#823e34"/>
  <!-- Casco con reflejo en el canto -->
  <path fill="#28514b" d="M68 279Q34 86 209 52Q385 15 439 220L435 237L120 294Z"/>
  <path fill="url(#shell)" stroke="none" d="M77 221Q78 83 220 58Q358 34 419 194Q230 193 77 221Z"/>
  <path fill="#ccee82" stroke="none" d="M78 206Q87 69 242 55Q308 49 360 112Q205 22 78 206Z"/>
  <path fill="#3c7854" stroke="none" d="M198 65Q144 123 161 222L126 226Q117 108 198 65Z"/>
  <path fill="none" stroke="#f0ffb3" stroke-width="13" d="M198 131Q208 112 233 100"/>
  <path fill="url(#gold)" stroke-width="11" d="M260 136L311 97L373 124L379 151L315 126L264 166Z"/>
  <path fill="url(#gold)" stroke-width="11" d="M267 181L316 143L380 168L385 194L320 173L270 212Z"/>
  <path fill="#386357" d="M58 254Q218 194 434 193Q458 195 459 219Q460 239 437 238
    Q240 241 83 300Q55 311 48 282Q44 264 58 254Z"/>
  <path fill="#8bc662" stroke="none" d="M57 274Q55 265 71 259Q229 203 430 201
    Q450 201 450 217Q230 218 57 280Z"/>
  <path stroke="#e0f897" stroke-width="8" d="M113 250Q164 234 221 225"/>
  <circle cx="94" cy="271" r="10" stroke-width="7" fill="#ffc549"/>
</g>
"""


def render(art):
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="2048" height="2048" viewBox="0 0 512 512">{DEFS}{art}</svg>'
    return Image.open(BytesIO(svg_to_bytes(svg_string=svg))).convert("RGBA")


def resize(image, side):
    return image.resize((side, side), Image.Resampling.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    head = render(HEAD)
    tile = render(TILE)
    tile.alpha_composite(head)
    for side in (1024, 192, 256, 512):
        name = "icon" if side == 1024 else f"icon_{side}"
        resize(tile, side).save(OUT / f"{name}.png")
    resize(tile, 256).save(OUT / "icon.ico", sizes=[(n, n) for n in (16, 24, 32, 48, 64, 128, 256)])

    # Android aplica su propia máscara a las dos capas de 108 dp.
    bg = render('<rect width="512" height="512" fill="url(#sky)"/>')
    resize(bg, 432).convert("RGB").save(OUT / "android_bg_432.png")
    fg = Image.new("RGBA", (432, 432))
    fg.alpha_composite(resize(head, 292), (70, 70))
    fg.save(OUT / "android_fg_432.png")

    logo = resize(head, 256)
    logo.save(OUT / "soldier.png")
    splash = Image.new("RGB", (1152, 648), BG)
    splash.paste(logo, (448, 196), logo)
    splash.save(OUT / "splash.png")


if __name__ == "__main__":
    main()
