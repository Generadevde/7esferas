#!/usr/bin/env python3
"""Desenha os ícones da interface (HUD, mapa, diário) com cairo e salva em
assets/interface/. Rode de novo se mudar algum desenho:
    python3 ferramentas/gerar_icones.py
"""
import math
import os
import cairocffi as cairo

PASTA = os.path.join(os.path.dirname(__file__), "..", "assets", "interface")
T = 128  # tamanho base

OURO = (0.86, 0.70, 0.36)
OURO_ESC = (0.45, 0.32, 0.12)
CONTORNO = (0.08, 0.06, 0.05)


def superficie(w=T, h=T):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    c = cairo.Context(s)
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    return s, c


def salvar(s, nome):
    os.makedirs(PASTA, exist_ok=True)
    s.write_to_png(os.path.join(PASTA, nome + ".png"))


def degrade(c, x0, y0, x1, y1, cores):
    g = cairo.LinearGradient(x0, y0, x1, y1)
    for i, cor in enumerate(cores):
        g.add_color_stop_rgba(i / (len(cores) - 1), *cor) if len(cor) == 4 else g.add_color_stop_rgb(i / (len(cores) - 1), *cor)
    return g


def radial(c, cx, cy, r, cores):
    g = cairo.RadialGradient(cx - r * 0.3, cy - r * 0.35, r * 0.05, cx, cy, r)
    for i, cor in enumerate(cores):
        g.add_color_stop_rgba(i / (len(cores) - 1), *cor) if len(cor) == 4 else g.add_color_stop_rgb(i / (len(cores) - 1), *cor)
    return g


def contornar(c, cor=CONTORNO, largura=6.0):
    c.set_source_rgb(*cor)
    c.set_line_width(largura)
    c.stroke_preserve()


def brilho(c, x, y, rx, ry, a=0.45):
    c.save()
    c.translate(x, y)
    c.scale(rx, ry)
    c.arc(0, 0, 1, 0, math.tau)
    c.restore()
    g = cairo.RadialGradient(x, y, 0, x, y, max(rx, ry))
    g.add_color_stop_rgba(0, 1, 1, 1, a)
    g.add_color_stop_rgba(1, 1, 1, 1, 0)
    c.set_source(g)
    c.fill()


def coracao():
    s, c = superficie()
    c.move_to(64, 112)
    c.curve_to(20, 80, 6, 52, 18, 32)
    c.curve_to(30, 12, 56, 14, 64, 34)
    c.curve_to(72, 14, 98, 12, 110, 32)
    c.curve_to(122, 52, 108, 80, 64, 112)
    c.close_path()
    c.set_source(radial(c, 64, 60, 62, [(1.0, 0.45, 0.42), (0.86, 0.12, 0.14), (0.45, 0.03, 0.06)]))
    c.fill_preserve()
    contornar(c)
    brilho(c, 40, 40, 14, 9, 0.6)
    salvar(s, "coracao")


def gota():
    s, c = superficie()
    c.move_to(64, 10)
    c.curve_to(64, 10, 108, 62, 104, 84)
    c.curve_to(100, 108, 82, 118, 64, 118)
    c.curve_to(46, 118, 28, 108, 24, 84)
    c.curve_to(20, 62, 64, 10, 64, 10)
    c.close_path()
    c.set_source(radial(c, 64, 80, 52, [(0.55, 0.85, 1.0), (0.15, 0.45, 0.95), (0.05, 0.15, 0.45)]))
    c.fill_preserve()
    contornar(c)
    brilho(c, 48, 76, 9, 16, 0.6)
    salvar(s, "gota")


def raio():
    s, c = superficie()
    pts = [(74, 6), (26, 72), (58, 72), (46, 122), (104, 50), (70, 50), (86, 6)]
    c.move_to(*pts[0])
    for p in pts[1:]:
        c.line_to(*p)
    c.close_path()
    c.set_source(degrade(c, 30, 0, 100, 128, [(1.0, 0.95, 0.55), (1.0, 0.75, 0.12), (0.75, 0.42, 0.02)]))
    c.fill_preserve()
    contornar(c)
    salvar(s, "raio")


def coxa(cheia):
    s, c = superficie()
    c.save()
    c.translate(64, 64)
    c.rotate(-0.75)
    # osso
    osso = (0.96, 0.93, 0.84) if cheia else (0.55, 0.55, 0.55)
    c.rectangle(-8, 10, 16, 40)
    for dx in (-9, 9):
        c.arc(dx, 52, 10, 0, math.tau)
    c.set_source_rgb(*osso)
    c.fill()
    c.rectangle(-8, 10, 16, 40)
    for dx in (-9, 9):
        c.new_sub_path()
        c.arc(dx, 52, 10, 0, math.tau)
    c.set_source_rgb(*CONTORNO)
    c.set_line_width(4)
    c.stroke()
    # carne
    c.save()
    c.scale(1.0, 1.25)
    c.arc(0, -16, 34, 0, math.tau)
    c.restore()
    if cheia:
        c.set_source(radial(c, 0, -20, 44, [(0.98, 0.62, 0.32), (0.80, 0.36, 0.12), (0.45, 0.18, 0.06)]))
    else:
        c.set_source(radial(c, 0, -20, 44, [(0.45, 0.45, 0.45), (0.30, 0.30, 0.30), (0.18, 0.18, 0.18)]))
    c.fill_preserve()
    contornar(c, largura=5)
    c.restore()
    if cheia:
        brilho(c, 52, 40, 12, 8, 0.5)
    salvar(s, "coxa_cheia" if cheia else "coxa_vazia")


def sol():
    s, c = superficie()
    for i in range(12):
        a = i * math.tau / 12
        c.move_to(64 + math.cos(a - 0.13) * 34, 64 + math.sin(a - 0.13) * 34)
        c.line_to(64 + math.cos(a) * 60, 64 + math.sin(a) * 60)
        c.line_to(64 + math.cos(a + 0.13) * 34, 64 + math.sin(a + 0.13) * 34)
        c.close_path()
    c.set_source(radial(c, 64, 64, 62, [(1.0, 0.95, 0.6), (1.0, 0.7, 0.15)]))
    c.fill_preserve()
    contornar(c, largura=3)
    c.new_path()
    c.arc(64, 64, 32, 0, math.tau)
    c.set_source(radial(c, 64, 64, 32, [(1.0, 0.98, 0.75), (1.0, 0.8, 0.2), (0.95, 0.5, 0.05)]))
    c.fill_preserve()
    contornar(c, largura=4)
    salvar(s, "sol")


def lua():
    s, c = superficie()
    c.arc(60, 66, 48, 0, math.tau)
    c.set_source_rgb(*CONTORNO)
    c.fill()
    c.arc(60, 66, 45, 0, math.tau)
    c.set_source(radial(c, 50, 60, 50, [(0.97, 0.97, 1.0), (0.72, 0.8, 0.96), (0.42, 0.48, 0.72)]))
    c.fill()
    c.set_operator(cairo.OPERATOR_CLEAR)
    c.arc(88, 48, 40, 0, math.tau)
    c.fill()
    c.set_operator(cairo.OPERATOR_OVER)
    salvar(s, "lua")


def exclamacao():
    s, c = superficie()
    c.arc(64, 64, 54, 0, math.tau)
    c.set_source(radial(c, 64, 64, 56, [(1.0, 0.88, 0.5), (0.85, 0.6, 0.18), (0.45, 0.3, 0.08)]))
    c.fill_preserve()
    contornar(c, largura=5)
    c.new_path()
    c.move_to(54, 26)
    c.line_to(74, 26)
    c.line_to(69, 76)
    c.line_to(59, 76)
    c.close_path()
    c.arc(64, 94, 9, 0, math.tau)
    c.set_source_rgb(0.12, 0.08, 0.04)
    c.fill()
    salvar(s, "exclamacao")


def capacete():
    s, c = superficie()
    c.move_to(24, 100)
    c.curve_to(18, 50, 34, 18, 64, 16)
    c.curve_to(94, 18, 110, 50, 104, 100)
    c.line_to(80, 100)
    c.line_to(78, 70)
    c.line_to(50, 70)
    c.line_to(48, 100)
    c.close_path()
    c.set_source(degrade(c, 20, 10, 110, 110, [(0.9, 0.9, 0.92), (0.6, 0.62, 0.66), (0.3, 0.31, 0.35)]))
    c.fill_preserve()
    contornar(c)
    c.new_path()
    c.move_to(64, 18)
    c.line_to(64, 68)
    c.set_source_rgb(*OURO)
    c.set_line_width(7)
    c.stroke()
    brilho(c, 44, 44, 9, 16, 0.5)
    salvar(s, "capacete")


def bolsa():
    s, c = superficie()
    c.move_to(30, 50)
    c.curve_to(16, 70, 18, 112, 64, 114)
    c.curve_to(110, 112, 112, 70, 98, 50)
    c.close_path()
    c.set_source(radial(c, 60, 80, 60, [(0.88, 0.72, 0.5), (0.62, 0.45, 0.26), (0.35, 0.24, 0.12)]))
    c.fill_preserve()
    contornar(c)
    c.new_path()
    c.move_to(30, 50)
    c.curve_to(40, 30, 56, 40, 64, 26)
    c.curve_to(72, 40, 88, 30, 98, 50)
    c.close_path()
    c.set_source(degrade(c, 30, 20, 98, 50, [(0.75, 0.58, 0.36), (0.5, 0.36, 0.2)]))
    c.fill_preserve()
    contornar(c)
    c.new_path()
    c.move_to(36, 54)
    c.curve_to(52, 62, 76, 62, 92, 54)
    c.set_source_rgb(*OURO)
    c.set_line_width(5)
    c.stroke()
    salvar(s, "bolsa")


def livro():
    s, c = superficie()
    c.rectangle(22, 22, 84, 88)
    c.set_source(degrade(c, 22, 22, 106, 110, [(0.55, 0.22, 0.2), (0.35, 0.1, 0.1)]))
    c.fill_preserve()
    contornar(c)
    c.new_path()
    c.rectangle(30, 22, 8, 88)
    c.set_source_rgb(*OURO_ESC)
    c.fill()
    c.new_path()
    c.move_to(64, 44)
    for i in range(8):
        a = -math.pi / 2 + i * math.tau / 8
        r = 22 if i % 2 == 0 else 9
        c.line_to(68 + math.cos(a) * r, 66 + math.sin(a) * r)
    c.close_path()
    c.set_source_rgb(*OURO)
    c.fill_preserve()
    contornar(c, largura=3)
    salvar(s, "livro")


def mapa():
    s, c = superficie()
    c.move_to(16, 30)
    c.line_to(46, 20)
    c.line_to(82, 30)
    c.line_to(112, 20)
    c.line_to(112, 98)
    c.line_to(82, 108)
    c.line_to(46, 98)
    c.line_to(16, 108)
    c.close_path()
    c.set_source(degrade(c, 16, 20, 112, 108, [(0.95, 0.88, 0.7), (0.8, 0.68, 0.45)]))
    c.fill_preserve()
    contornar(c)
    c.new_path()
    for x in (46, 82):
        c.move_to(x, 22)
        c.line_to(x, 100)
    c.set_source_rgba(0.4, 0.3, 0.15, 0.6)
    c.set_line_width(3)
    c.stroke()
    c.new_path()
    c.move_to(28, 86)
    c.curve_to(46, 60, 66, 80, 92, 46)
    c.set_source_rgb(0.7, 0.2, 0.15)
    c.set_line_width(4)
    c.set_dash([7, 6])
    c.stroke()
    c.set_dash([])
    c.move_to(84, 40)
    c.line_to(100, 56)
    c.move_to(100, 40)
    c.line_to(84, 56)
    c.set_line_width(6)
    c.stroke()
    salvar(s, "mapa")


def pergaminho():
    s, c = superficie()
    c.rectangle(30, 24, 68, 80)
    c.set_source(degrade(c, 30, 24, 98, 104, [(0.96, 0.9, 0.74), (0.82, 0.7, 0.48)]))
    c.fill_preserve()
    contornar(c)
    for y in (24, 104):
        c.new_path()
        c.save()
        c.translate(64, y)
        c.scale(40, 8)
        c.arc(0, 0, 1, 0, math.tau)
        c.restore()
        c.set_source_rgb(0.72, 0.58, 0.36)
        c.fill_preserve()
        contornar(c, largura=4)
    c.new_path()
    for y in (46, 60, 74, 88):
        c.move_to(42, y)
        c.line_to(86, y)
    c.set_source_rgba(0.35, 0.25, 0.12, 0.7)
    c.set_line_width(4)
    c.stroke()
    salvar(s, "pergaminho")


def emblema(nome, cor):
    s, c = superficie()
    r, g, b = cor
    c.arc(64, 64, 56, 0, math.tau)
    c.set_source(radial(c, 64, 64, 58, [(min(1, r * 1.6), min(1, g * 1.6), min(1, b * 1.6)), (r, g, b), (r * 0.3, g * 0.3, b * 0.3)]))
    c.fill_preserve()
    contornar(c, largura=5)
    c.new_path()
    for i in range(14):
        a = -math.pi / 2 + i * math.tau / 14
        rr = 40 if i % 2 == 0 else 15
        c.line_to(64 + math.cos(a) * rr, 64 + math.sin(a) * rr)
    c.close_path()
    c.set_source_rgba(1, 1, 1, 0.92)
    c.fill_preserve()
    contornar(c, cor=(r * 0.25, g * 0.25, b * 0.25), largura=3)
    salvar(s, "emblema_" + nome)


def hex_cor(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


if __name__ == "__main__":
    coracao()
    gota()
    raio()
    coxa(True)
    coxa(False)
    sol()
    lua()
    exclamacao()
    capacete()
    bolsa()
    livro()
    mapa()
    pergaminho()
    for nome, h in {"energia": "E5484D", "materia": "E2862E", "vida": "46A758", "ancestralidade": "9B6CD8",
                    "peculiaridade": "D6409F", "espaco": "4C7BE8", "tempo": "D4B13A"}.items():
        emblema(nome, hex_cor(h))
    print("ícones em", os.path.abspath(PASTA))
