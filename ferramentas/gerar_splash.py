"""Gera assets/splash.png (tela de abertura antes do menu): as sete esferas e o nome.
Formas com cairo, letras com a fonte Cinzel do projeto (PIL)."""
import math, os, sys
import cairocffi as cairo
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 1366, 768
CORES = ["E5484D", "E2862E", "46A758", "9B6CD8", "D6409F", "4C7BE8", "D4B13A"]
DOURADO = (0xc9 / 255, 0xa5 / 255, 0x4a / 255)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def main():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    c = cairo.Context(s)
    g = cairo.LinearGradient(0, 0, 0, H)
    g.add_color_stop_rgb(0, 0x0b / 255, 0x0d / 255, 0x12 / 255)
    g.add_color_stop_rgb(1, 0x1a / 255, 0x17 / 255, 0x12 / 255)
    c.set_source(g)
    c.paint()
    cx, cy = W / 2, H * 0.4
    r = min(W, H) * 0.17
    c.set_line_width(1.5)
    c.set_source_rgba(*[v * 0.55 for v in DOURADO], 1)
    c.arc(cx, cy, r, 0, 2 * math.pi)
    c.stroke()
    c.set_line_width(1.0)
    c.set_source_rgba(*[v * 0.4 for v in DOURADO], 1)
    c.arc(cx, cy, r * 0.6, 0, 2 * math.pi)
    c.stroke()
    for i, h in enumerate(CORES):
        a = -math.pi / 2 + 2 * math.pi * i / 7
        x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
        cr, cg, cb = rgb(h)
        c.set_source_rgba(cr, cg, cb, 0.12)
        c.set_line_width(1)
        c.move_to(cx, cy)
        c.line_to(x, y)
        c.stroke()
        rg = cairo.RadialGradient(x, y, 0, x, y, 26)
        rg.add_color_stop_rgba(0, cr, cg, cb, 0.35)
        rg.add_color_stop_rgba(1, cr, cg, cb, 0)
        c.set_source(rg)
        c.arc(x, y, 26, 0, 2 * math.pi)
        c.fill()
        c.set_source_rgb(cr * 0.8, cg * 0.8, cb * 0.8)
        c.arc(x, y, 11, 0, 2 * math.pi)
        c.fill()
        c.set_source_rgb(min(1, cr * 1.2 + 0.1), min(1, cg * 1.2 + 0.1), min(1, cb * 1.2 + 0.1))
        c.arc(x, y, 7.5, 0, 2 * math.pi)
        c.fill()
        c.set_source_rgba(1, 1, 1, 0.7)
        c.arc(x - 2.5, y - 2.5, 2.5, 0, 2 * math.pi)
        c.fill()
    rg = cairo.RadialGradient(cx, cy, 0, cx, cy, 22)
    rg.add_color_stop_rgba(0, *DOURADO, 0.5)
    rg.add_color_stop_rgba(1, *DOURADO, 0)
    c.set_source(rg)
    c.arc(cx, cy, 22, 0, 2 * math.pi)
    c.fill()
    c.set_source_rgb(min(1, DOURADO[0] * 1.2), min(1, DOURADO[1] * 1.2), min(1, DOURADO[2] * 1.2))
    c.arc(cx, cy, 7, 0, 2 * math.pi)
    c.fill()
    tmp = os.path.join("/tmp", "splash_formas.png")
    s.write_to_png(tmp)
    img = Image.open(tmp).convert("RGB")
    d = ImageDraw.Draw(img)
    fonte = ImageFont.truetype(os.path.join(RAIZ, "assets/fontes/Cinzel.ttf"), 56)
    try:
        fonte.set_variation_by_axes([600])
    except Exception:
        pass
    texto = "7 Esferas"
    caixa = d.textbbox((0, 0), texto, font=fonte)
    tw = caixa[2] - caixa[0]
    yt = cy + r + 82 - 52
    d.text((W / 2 - tw / 2 + 2, yt + 3), texto, font=fonte, fill=(0, 0, 0))
    d.text((W / 2 - tw / 2, yt), texto, font=fonte, fill=(0xef, 0xe2, 0xbf))
    saida = os.path.join(RAIZ, "assets/splash.png")
    img.save(saida)
    print("ok", saida)


if __name__ == "__main__":
    main()
