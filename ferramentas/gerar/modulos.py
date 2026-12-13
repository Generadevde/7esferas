"""Gera dados/modulos, dados/materiais_construcao e dados/prefabs (base).

Medidas em metros; origem de cada peça no chão, no meio. As partes são caixas,
cunhas (telhado/rampa), prismas (empena), cilindros (pilar/torre).
"mat": "base" usa o material escolhido para a peça; outro id fixa o material.
"""
import json, math, os, sys

raiz = sys.argv[1]

def caixa(t, p, mat="base", r=None):
    d = {"forma": "caixa", "tam": t, "pos": p, "mat": mat}
    if r: d["rot"] = r
    return d

def cunha(t, p, mat="base", r=None):
    d = {"forma": "cunha", "tam": t, "pos": p, "mat": mat}
    if r: d["rot"] = r
    return d

def prisma(t, p, mat="base"):
    return {"forma": "prisma", "tam": t, "pos": p, "mat": mat}

def cil(raio, alt, p, lados=8, mat="base"):
    return {"forma": "cilindro", "raio": raio, "alt": alt, "pos": p, "lados": lados, "mat": mat}

M = []
def mod(id, nome, cat, partes, mat="madeira", vida=100, **kw):
    d = {"id": id, "nome": nome, "categoria": cat, "partes": partes, "material": mat, "vida": vida}
    d.update(kw)
    M.append(d)

# estrutura
mod("fundacao", "Fundação", "estrutura", [caixa([2, 0.6, 2], [0, 0.3, 0])], "pedra", 300, chao=True)
mod("piso", "Piso", "estrutura", [caixa([2, 0.2, 2], [0, 0.1, 0])], "madeira", 100, chao=True)
mod("parede", "Parede", "estrutura", [caixa([2, 3, 0.2], [0, 1.5, 0])], "madeira", 160, chao=True)
mod("meia_parede", "Meia parede", "estrutura", [caixa([2, 1.2, 0.2], [0, 0.6, 0])], "madeira", 90, chao=True)
mod("parede_porta", "Parede com vão de porta", "estrutura",
    [caixa([0.6, 3, 0.2], [-0.7, 1.5, 0]), caixa([0.6, 3, 0.2], [0.7, 1.5, 0]), caixa([0.8, 0.8, 0.2], [0, 2.6, 0])], "madeira", 130, chao=True)
mod("parede_janela", "Parede com janela", "estrutura",
    [caixa([2, 1.0, 0.2], [0, 0.5, 0]), caixa([2, 0.8, 0.2], [0, 2.6, 0]), caixa([0.6, 1.2, 0.2], [-0.7, 1.6, 0]), caixa([0.6, 1.2, 0.2], [0.7, 1.6, 0])], "madeira", 130, chao=True)
mod("pilar", "Pilar", "estrutura", [caixa([0.35, 3, 0.35], [0, 1.5, 0])], "madeira", 140, chao=True)
mod("viga", "Viga", "estrutura", [caixa([2, 0.25, 0.25], [0, 0.125, 0])], "madeira", 80)
mod("escada", "Escada", "estrutura", [caixa([1.2, 0.375 * (k + 1), 0.25], [0, 0.375 * (k + 1) / 2, -0.875 + 0.25 * k]) for k in range(8)], "madeira", 120, chao=True)
mod("rampa", "Rampa", "estrutura", [cunha([2, 1.5, 2], [0, 0, 0])], "pedra", 200, chao=True)
mod("telhado", "Telhado (água)", "estrutura", [cunha([2.2, 1.2, 2.2], [0, 0, 0])], "palha", 70)
mod("telhado_plano", "Laje", "estrutura", [caixa([2.2, 0.2, 2.2], [0, 0.1, 0])], "madeira", 90)
mod("empena", "Empena", "estrutura", [cunha([0.2, 1.2, 2], [0, 0, 0])], "madeira", 80)
mod("empena_reta", "Empena reta", "estrutura", [caixa([0.2, 1.2, 2], [0, 0.6, 0])], "madeira", 80)
mod("arco", "Arco", "estrutura", [caixa([0.5, 3, 0.5], [-1.25, 1.5, 0]), caixa([0.5, 3, 0.5], [1.25, 1.5, 0]), caixa([3, 0.6, 0.5], [0, 3.3, 0])], "pedra", 350, chao=True)
mod("ponte", "Ponte", "estrutura", [caixa([2, 0.3, 4], [0, 0.15, 0]), caixa([0.1, 0.8, 4], [-0.95, 0.7, 0]), caixa([0.1, 0.8, 4], [0.95, 0.7, 0])], "madeira", 160)
# portas e janelas
mod("porta", "Porta", "porta", [caixa([0.78, 2.18, 0.08], [0, 1.09, 0]), caixa([0.08, 0.08, 0.12], [0.29, 1.05, 0], "ferro")], "madeira", 60, funcao="porta", pivo=[-0.39, 0, 0])
mod("janela", "Janela", "porta", [caixa([0.78, 1.18, 0.06], [0, 0.59, 0])], "madeira", 30, funcao="porta", pivo=[-0.39, 0, 0])
mod("portao", "Portão", "porta", [caixa([1.96, 2.8, 0.12], [0, 1.4, 0]), caixa([1.9, 0.12, 0.16], [0, 0.6, 0], "ferro"), caixa([1.9, 0.12, 0.16], [0, 2.2, 0], "ferro")], "madeira", 220, funcao="porta", pivo=[-0.98, 0, 0])
# defesa
mod("cerca", "Cerca", "defesa", [caixa([0.14, 1.2, 0.14], [-0.93, 0.6, 0]), caixa([2, 0.1, 0.06], [0, 0.45, 0]), caixa([2, 0.1, 0.06], [0, 0.95, 0])], "madeira", 40, chao=True)
mod("cerca_estacas", "Paliçada", "defesa", [caixa([0.3, 2.6 + 0.2 * (k % 2), 0.3], [-0.85 + 0.34 * k, (2.6 + 0.2 * (k % 2)) / 2, 0]) for k in range(6)], "madeira", 150, chao=True)
mod("muro", "Muro", "defesa", [caixa([2, 3.5, 0.8], [0, 1.75, 0])], "pedra", 500, chao=True)
mod("muro_ameia", "Muro com ameias", "defesa", [caixa([2, 3.5, 0.8], [0, 1.75, 0]), caixa([0.6, 0.6, 0.8], [-0.6, 3.8, 0]), caixa([0.6, 0.6, 0.8], [0.6, 3.8, 0])], "pedra", 520, chao=True)
mod("torre", "Torre", "defesa", [cil(2.4, 8, [0, 0, 0], 10), cil(2.7, 0.4, [0, 8, 0], 10)] + [caixa([0.7, 0.8, 0.5], [2.45 * math.cos(k * math.pi / 4), 8.8, 2.45 * math.sin(k * math.pi / 4)], r=[0, -k * 45, 0]) for k in range(8)], "pedra", 1400, chao=True)
mod("guarita", "Guarita", "defesa", [caixa([0.3, 3, 0.3], [x, 1.5, z]) for x in (-0.9, 0.9) for z in (-0.9, 0.9)] + [caixa([2.2, 0.2, 2.2], [0, 3.1, 0]), cunha([2.4, 1.0, 2.4], [0, 3.2, 0])], "madeira", 200, chao=True)
mod("barricada", "Barricada", "defesa", [caixa([2.2, 0.25, 0.25], [0, 0.4, 0], r=[0, 0, 12]), caixa([2.2, 0.25, 0.25], [0, 0.9, 0], r=[0, 0, -10]), caixa([0.25, 1.3, 0.25], [-0.9, 0.65, 0.2]), caixa([0.25, 1.3, 0.25], [0.9, 0.65, -0.2])], "madeira", 90, chao=True)
# móveis e funções
mod("cama", "Cama", "movel", [caixa([1.0, 0.35, 2.0], [0, 0.25, 0]), caixa([0.9, 0.12, 1.9], [0, 0.48, 0], "tecido"), caixa([0.7, 0.12, 0.35], [0, 0.58, -0.75], "tecido_claro"), caixa([1.0, 0.7, 0.08], [0, 0.35, -0.98])], "madeira", 50, funcao="dormir", capacidade=1)
# camas de família (REGRAS: uns 50 por vila, 500 por capital): casal e beliche dormem dois
mod("cama_casal", "Cama de casal", "movel", [caixa([1.6, 0.35, 2.0], [0, 0.25, 0]), caixa([1.5, 0.12, 1.9], [0, 0.48, 0], "tecido"),
    caixa([0.6, 0.12, 0.35], [-0.38, 0.58, -0.75], "tecido_claro"), caixa([0.6, 0.12, 0.35], [0.38, 0.58, -0.75], "tecido_claro"),
    caixa([1.6, 0.8, 0.08], [0, 0.4, -0.98])], "madeira", 60, funcao="dormir", capacidade=2)
mod("beliche", "Beliche", "movel", [caixa([0.9, 0.3, 1.8], [0, 0.2, 0]), caixa([0.8, 0.1, 1.7], [0, 0.4, 0], "tecido"),
    caixa([0.9, 0.08, 1.8], [0, 1.25, 0]), caixa([0.8, 0.1, 1.7], [0, 1.34, 0], "tecido_claro")]
    + [caixa([0.07, 1.6, 0.07], [x, 0.8, z]) for x in (-0.42, 0.42) for z in (-0.86, 0.86)], "madeira", 55, funcao="dormir", capacidade=2)
mod("mesa", "Mesa", "movel", [caixa([1.6, 0.08, 0.9], [0, 0.78, 0])] + [caixa([0.08, 0.74, 0.08], [x, 0.37, z]) for x in (-0.72, 0.72) for z in (-0.38, 0.38)], "madeira", 40, funcao="comer", capacidade=4)
mod("cadeira", "Cadeira", "movel", [caixa([0.5, 0.06, 0.5], [0, 0.45, 0]), caixa([0.5, 0.55, 0.06], [0, 0.72, -0.22])] + [caixa([0.05, 0.45, 0.05], [x, 0.22, z]) for x in (-0.2, 0.2) for z in (-0.2, 0.2)], "madeira", 20, funcao="sentar", capacidade=1)
mod("bau", "Baú", "movel", [caixa([0.9, 0.5, 0.55], [0, 0.25, 0]), caixa([0.92, 0.12, 0.57], [0, 0.56, 0]), caixa([0.12, 0.14, 0.04], [0, 0.45, 0.29], "ferro")], "madeira", 60, funcao="armazenar", capacidade=1, loot="bau_casa")
mod("barril", "Barril", "movel", [cil(0.38, 1.0, [0, 0, 0], 10)], "madeira", 35, funcao="armazenar")
mod("caixote", "Caixote", "movel", [caixa([0.8, 0.8, 0.8], [0, 0.4, 0])], "madeira", 30, funcao="armazenar")
mod("estante", "Estante", "movel", [caixa([1.2, 2.0, 0.08], [0, 1.0, -0.2])] + [caixa([1.2, 0.05, 0.4], [0, 0.4 + 0.5 * k, 0]) for k in range(4)], "madeira", 40, funcao="armazenar")
mod("lanterna", "Lanterna", "movel", [caixa([0.08, 2.2, 0.08], [0, 1.1, 0], "ferro"), caixa([0.25, 0.3, 0.25], [0, 2.3, 0], "luz")], "ferro", 30, funcao="luz", luz=[1.0, 0.75, 0.45])
mod("lareira", "Lareira", "trabalho", [caixa([1.6, 1.2, 0.6], [0, 0.6, -0.1]), caixa([0.9, 0.6, 0.5], [0, 0.3, 0.05], "fogo"), caixa([0.6, 2.0, 0.5], [0, 2.2, -0.15])], "pedra", 250, funcao="cozinhar", luz=[1.0, 0.55, 0.25])
mod("forja", "Forja", "trabalho", [caixa([1.4, 0.9, 1.0], [0, 0.45, 0]), caixa([0.8, 0.12, 0.6], [0, 0.95, 0], "fogo"), caixa([0.5, 0.35, 0.3], [1.1, 0.6, 0], "ferro")], "pedra", 260, funcao="fabricar", luz=[1.0, 0.5, 0.2])
mod("bancada", "Bancada", "trabalho", [caixa([1.8, 0.1, 0.8], [0, 0.9, 0])] + [caixa([0.1, 0.85, 0.1], [x, 0.42, z]) for x in (-0.8, 0.8) for z in (-0.3, 0.3)] + [caixa([0.3, 0.15, 0.2], [0.4, 1.02, 0], "ferro")], "madeira", 50, funcao="trabalhar", capacidade=1)
mod("altar", "Altar", "trabalho", [caixa([1.4, 1.0, 0.8], [0, 0.5, 0]), caixa([1.6, 0.12, 1.0], [0, 1.06, 0]), caixa([0.3, 0.3, 0.3], [0, 1.3, 0], "cristal")], "pedra", 300, funcao="rezar", luz=[0.6, 0.8, 1.0])
mod("estatua", "Estátua", "decoracao", [caixa([1.0, 0.5, 1.0], [0, 0.25, 0]), cil(0.35, 1.4, [0, 0.5, 0], 8), caixa([0.5, 0.5, 0.5], [0, 2.15, 0])], "pedra", 300)
mod("boneco_treino", "Boneco de treino", "trabalho", [caixa([0.12, 1.8, 0.12], [0, 0.9, 0]), caixa([0.5, 0.7, 0.3], [0, 1.3, 0], "palha"), caixa([1.2, 0.1, 0.1], [0, 1.4, 0])], "madeira", 80, funcao="treinar", capacidade=1)
mod("bebedouro", "Bebedouro", "trabalho", [caixa([1.6, 0.5, 0.6], [0, 0.25, 0]), caixa([1.4, 0.05, 0.45], [0, 0.46, 0], "agua")], "madeira", 50, funcao="beber")
# obstáculos, armadilhas e mecanismos
mod("tronco_caido", "Tronco caído", "obstaculo", [cil(0.35, 4, [0, 0.35, 0], 8)], "madeira", 120, deitado=True)
mod("espinhos", "Espinhos", "armadilha", [caixa([2, 0.1, 2], [0, 0.05, 0])] + [caixa([0.12, 0.5, 0.12], [-0.75 + 0.5 * i, 0.3, -0.75 + 0.5 * j], "ferro", r=[0, 45, 0]) for i in range(4) for j in range(4)], "madeira", 60, funcao="armadilha", dano=12, chao=True)
mod("placa_pressao", "Placa de pressão", "mecanismo", [caixa([1.0, 0.06, 1.0], [0, 0.03, 0])], "pedra", 80, funcao="placa", chao=True)
mod("alavanca", "Alavanca", "mecanismo", [caixa([0.4, 0.3, 0.3], [0, 0.15, 0]), caixa([0.06, 0.7, 0.06], [0, 0.55, 0], "ferro", r=[25, 0, 0])], "pedra", 60, funcao="alavanca", chao=True)
mod("sino", "Sino", "mecanismo", [caixa([0.15, 2.4, 0.15], [-0.6, 1.2, 0]), caixa([0.15, 2.4, 0.15], [0.6, 1.2, 0]), caixa([1.4, 0.15, 0.15], [0, 2.45, 0]), cil(0.3, 0.5, [0, 1.8, 0], 8, "ferro")], "madeira", 80, funcao="sino", chao=True)
mod("cristal_portal", "Cristal de força", "mecanismo", [caixa([0.6, 0.4, 0.6], [0, 0.2, 0], "pedra"), caixa([0.35, 1.2, 0.35], [0, 1.0, 0], "cristal", r=[0, 45, 0])], "cristal", 150, funcao="cristal", luz=[0.6, 0.85, 1.0], chao=True)
# cavernas por peças
mod("caverna_corredor", "Caverna: corredor", "caverna", [caixa([1.2, 3.6, 4], [-2.0, 1.8, 0]), caixa([1.2, 3.6, 4], [2.0, 1.8, 0]), caixa([5.2, 1.2, 4], [0, 4.0, 0]), caixa([1.0, 1.0, 4], [-1.3, 3.2, 0], r=[0, 0, 45]), caixa([1.0, 1.0, 4], [1.3, 3.2, 0], r=[0, 0, 45])], "rocha", 2000, chao=True)
mod("caverna_sala", "Caverna: sala", "caverna", [caixa([1.4, 4.4, 8], [-4.3, 2.2, 0]), caixa([1.4, 4.4, 8], [4.3, 2.2, 0]), caixa([8, 4.4, 1.4], [0, 2.2, -4.3]), caixa([10, 1.4, 10], [0, 5.0, 0]), caixa([2, 1.4, 2], [-3, 4.2, -3], r=[0, 30, 30]), caixa([2, 1.4, 2], [3, 4.2, 3], r=[0, -20, 30])], "rocha", 4000, chao=True)
mod("caverna_entrada", "Caverna: entrada", "caverna", [caixa([2.4, 4.2, 4], [-2.4, 2.1, 0]), caixa([2.4, 4.2, 4], [2.4, 2.1, 0]), cunha([7.2, 2.2, 4.6], [0, 3.8, 0])], "rocha", 3000, chao=True)

MAT = [
    {"id": "madeira", "nome": "Madeira", "cor": "8a6440", "cor2": "a27a50", "vida": 1.0, "fogo": 2.0, "corte": 1.2, "impacto": 1.0, "magia": 1.0, "inflamavel": True, "som": "acerto"},
    {"id": "madeira_escura", "nome": "Madeira escura", "cor": "5a3e2a", "cor2": "6e4c33", "vida": 1.1, "fogo": 1.8, "corte": 1.1, "impacto": 1.0, "magia": 1.0, "inflamavel": True, "som": "acerto"},
    {"id": "palha", "nome": "Palha", "cor": "c8a85a", "cor2": "d8bb6c", "vida": 0.5, "fogo": 4.0, "corte": 1.5, "impacto": 1.2, "magia": 1.0, "inflamavel": True, "som": "passo"},
    {"id": "pedra", "nome": "Pedra", "cor": "8d8a84", "cor2": "a29e96", "vida": 2.5, "fogo": 0.15, "corte": 0.4, "impacto": 1.0, "magia": 0.9, "inflamavel": False, "som": "passo_pedra"},
    {"id": "rocha", "nome": "Rocha", "cor": "6f6a62", "cor2": "7e786f", "vida": 3.0, "fogo": 0.1, "corte": 0.3, "impacto": 0.9, "magia": 0.9, "inflamavel": False, "som": "passo_pedra"},
    {"id": "tijolo", "nome": "Tijolo", "cor": "9a5a40", "cor2": "a8664a", "vida": 2.0, "fogo": 0.2, "corte": 0.5, "impacto": 1.0, "magia": 0.9, "inflamavel": False, "som": "passo_pedra"},
    {"id": "ferro", "nome": "Ferro", "cor": "5a5e66", "cor2": "6a6e76", "vida": 4.0, "fogo": 0.1, "corte": 0.3, "impacto": 0.7, "magia": 1.0, "inflamavel": False, "som": "defesa"},
    {"id": "cristal", "nome": "Cristal", "cor": "9fd8ff", "cor2": "c8ecff", "vida": 1.5, "fogo": 0.3, "corte": 0.8, "impacto": 1.5, "magia": 0.4, "inflamavel": False, "som": "aparar", "brilho": 1.2},
    {"id": "tecido", "nome": "Tecido", "cor": "7a3a3a", "cor2": "8a4444", "vida": 0.4, "fogo": 3.0, "corte": 2.0, "impacto": 1.0, "magia": 1.0, "inflamavel": True, "som": "passo"},
    {"id": "tecido_claro", "nome": "Tecido claro", "cor": "d8cfc0", "cor2": "e4dccf", "vida": 0.4, "fogo": 3.0, "corte": 2.0, "impacto": 1.0, "magia": 1.0, "inflamavel": True, "som": "passo"},
    {"id": "fogo", "nome": "Brasa", "cor": "ff7a22", "cor2": "ffb347", "vida": 1.0, "fogo": 0.0, "corte": 1.0, "impacto": 1.0, "magia": 1.0, "inflamavel": False, "som": "passo", "brilho": 2.0},
    {"id": "luz", "nome": "Luz", "cor": "ffd89a", "cor2": "ffe8c0", "vida": 1.0, "fogo": 0.0, "corte": 1.0, "impacto": 1.0, "magia": 1.0, "inflamavel": False, "som": "aparar", "brilho": 1.6},
    {"id": "agua", "nome": "Água", "cor": "4a8aa0", "cor2": "5a9ab0", "vida": 1.0, "fogo": 0.0, "corte": 1.0, "impacto": 1.0, "magia": 1.0, "inflamavel": False, "som": "passo"},
    {"id": "barreira_magica", "nome": "Barreira mágica", "cor": "8a6cff", "cor2": "b09cff", "vida": 2.0, "fogo": 0.5, "corte": 0.5, "impacto": 0.5, "magia": 1.5, "inflamavel": False, "som": "aparar", "brilho": 0.9},
]

# prefabs ------------------------------------------------------------------
def p(m, x, y, z, r=0, mat=None):
    d = {"m": m, "p": [x, y, z], "r": r}
    if mat: d["mat"] = mat
    return d

def casa(L, C, andares=1, telhado_mat="palha", parede_mat="madeira", base_mat="pedra", porta_lado="s", janelas=True, vaos=()):
    """Casa retangular de L x C módulos (2 m cada). vaos: pedaços de piso que
    ficam abertos nos andares de cima (o vão da escada)."""
    ps = []
    w = L * 2.0
    d = C * 2.0
    x0 = -w / 2 + 1
    z0 = -d / 2 + 1
    for i in range(L):
        for j in range(C):
            ps.append(p("fundacao", x0 + 2 * i, 0, z0 + 2 * j, 0, base_mat))
    for a in range(andares):
        y = 0.6 + 3.0 * a
        if a > 0:
            for i in range(L):
                for j in range(C):
                    if (i, j) not in vaos:
                        ps.append(p("piso", x0 + 2 * i, y - 0.2, z0 + 2 * j))
        for i in range(L):
            meio = i == L // 2
            # sul (z+) e norte (z-)
            tipo_s = "parede_porta" if (a == 0 and meio and porta_lado == "s") else ("parede_janela" if janelas and i % 2 == 1 else "parede")
            ps.append(p(tipo_s, x0 + 2 * i, y, d / 2 - 0.1, 0, parede_mat))
            tipo_n = "parede_janela" if janelas and i % 2 == 0 and L > 1 else "parede"
            ps.append(p(tipo_n, x0 + 2 * i, y, -d / 2 + 0.1, 0, parede_mat))
            if tipo_s == "parede_porta":
                ps.append(p("porta", x0 + 2 * i, y, d / 2 - 0.1, 0))
        for j in range(C):
            tipo = "parede_janela" if janelas and j % 2 == 1 else "parede"
            ps.append(p(tipo, w / 2 - 0.1, y, z0 + 2 * j, 90, parede_mat))
            ps.append(p(tipo, -w / 2 + 0.1, y, z0 + 2 * j, 90, parede_mat))
        for x in (-w / 2 + 0.1, w / 2 - 0.1):
            for z in (-d / 2 + 0.1, d / 2 - 0.1):
                ps.append(p("pilar", x, y, z, 0, "madeira_escura"))
    topo = 0.6 + 3.0 * andares
    # telhado em duas águas ao longo de x: cunhas viradas para sul e norte
    for j in range(C):
        zc = z0 + 2 * j
        if C % 2 == 1 and j == C // 2:
            y, r, peca, ponta = topo + 1.2 * j, 0, "telhado_plano", "empena_reta"
            for i in range(L):
                ps.append(p(peca, x0 + 2 * i, y, zc, r, telhado_mat))
            for xe in (-w / 2 + 0.1, w / 2 - 0.1):
                ps.append(p(ponta, xe, topo, zc, r, parede_mat))
            continue
        elif j < C / 2.0:
            y, r, peca, ponta = topo + 1.2 * j, 180, "telhado", "empena"
        else:
            y, r, peca, ponta = topo + 1.2 * (C - 1 - j), 0, "telhado", "empena"
        for i in range(L):
            ps.append(p(peca, x0 + 2 * i, y, zc, r, telhado_mat))
        for xe in (-w / 2 + 0.1, w / 2 - 0.1):
            ps.append(p(ponta, xe, y, zc, r, parede_mat))
    return ps

def mobiliar(ps, itens):
    for it in itens:
        ps.append(p(*it))
    return ps

PREF = []
def pref(id, nome, cat, pecas, **kw):
    d = {"id": id, "nome": nome, "categoria": cat, "pecas": pecas}
    d.update(kw)
    PREF.append(d)

PALETAS = {
    "Madeira e palha": {},
    "Pedra e telha": {"madeira": "pedra", "palha": "tijolo"},
    "Madeira escura": {"madeira": "madeira_escura", "palha": "madeira_escura"},
}
pref("cabana", "Cabana", "casa", mobiliar(casa(1, 2, janelas=False), [("cama", 0, 0.6, -1.0, 0), ("bau", -0.6, 0.6, 1.3, 90)]), paletas=PALETAS)
pref("casa", "Casa", "casa", mobiliar(casa(2, 2), [("cama_casal", -1.05, 0.6, -0.9, 0), ("beliche", -1.4, 0.6, 0.95, 0), ("mesa", 1.45, 0.6, -0.35, 90), ("cadeira", 0.75, 0.6, -0.35, 90), ("bau", 0.25, 0.6, -1.55, 0), ("lareira", 1.2, 0.6, -1.55, 0)]), paletas=PALETAS)
# a escada sobe ao longo da parede do fundo pelo vão aberto no piso e chega no piso do lado
pref("casa_grande", "Casa de dois andares", "casa", mobiliar(casa(3, 2, andares=2, telhado_mat="tijolo", parede_mat="madeira", vaos=((0, 0), (1, 0))),
    [("mesa", 1.6, 0.6, 0.85, 0), ("cadeira", 1.2, 0.6, 1.5, 180), ("cadeira", 2.0, 0.6, 1.5, 180), ("lareira", -2.2, 0.6, -1.55, 0), ("escada", 0, 0.6, -1.2, 90),
     ("cama_casal", -1.85, 3.6, 1.0, 90), ("beliche", 0.3, 3.6, 1.35, 90), ("cama", 2.2, 3.6, -0.85, 0)]), paletas=PALETAS)
pref("taverna", "Taverna", "comercio", mobiliar(casa(4, 3, telhado_mat="madeira_escura", parede_mat="madeira"), [("mesa", -2, 0.6, 0, 0), ("mesa", 1.5, 0.6, 0.5, 0), ("cadeira", -2, 0.6, 0.8, 180), ("cadeira", -2, 0.6, -0.8, 0), ("cadeira", 1.5, 0.6, 1.3, 180), ("barril", 3.2, 0.6, -2.2, 0), ("barril", 2.4, 0.6, -2.2, 0), ("lareira", -3.2, 0.6, -2.55, 0), ("estante", 0.5, 0.6, -2.6, 0)]), paletas=PALETAS)
pref("celeiro", "Celeiro", "trabalho", mobiliar(casa(3, 3, janelas=False, parede_mat="madeira_escura"), [("caixote", -2, 0.6, -1.5, 0), ("caixote", -2, 1.4, -1.5, 15), ("barril", 2, 0.6, -2, 0), ("bebedouro", 1.5, 0.6, 1.5, 0)]), paletas=PALETAS)
pref("oficina", "Oficina do ferreiro", "trabalho", mobiliar(casa(2, 2, telhado_mat="tijolo"), [("forja", -0.8, 0.6, -1.2, 0), ("bancada", 1.0, 0.6, 0.6, 90), ("barril", -1.4, 0.6, 1.2, 0)]), paletas=PALETAS)
pref("templo", "Templo", "religiao", [p("fundacao", x, 0, z, 0, "pedra") for x in (-2, 0, 2) for z in (-3, -1, 1, 3)] + [p("pilar", x, 0.6, z, 0, "pedra") for x in (-2.8, 2.8) for z in (-3.8, -1.3, 1.3, 3.8)] + [p("telhado_plano", x, 3.6, z, 0, "pedra") for x in (-2, 0, 2) for z in (-3, -1, 1, 3)] + [p("altar", 0, 0.6, -3, 0), p("estatua", -2, 0.6, -3.5, 0), p("estatua", 2, 0.6, -3.5, 0)], paletas={"Pedra": {}, "Cristal": {"pedra": "cristal"}})
pref("torre_vigia", "Torre de vigia", "defesa", [p("torre", 0, 0, 0, 0)], paletas={"Pedra": {}, "Tijolo": {"pedra": "tijolo"}})
pref("torre_madeira", "Torre de madeira", "defesa", [p("pilar", x, y, z, 0, "madeira_escura") for y in (0, 3) for x in (-0.85, 0.85) for z in (-0.85, 0.85)] + [p("piso", 0, 6.0, 0, 0), p("cerca", 0, 6.2, -0.95, 0), p("cerca", 0, 6.2, 0.95, 0), p("cerca", -0.95, 6.2, 0, 90), p("cerca", 0.95, 6.2, 0, 90), p("escada", 0, 0, 2.0, 180), p("escada", 0, 3.0, 2.0, 180)], paletas=PALETAS)
pref("guarita", "Guarita", "defesa", [p("guarita", 0, 0, 0, 0), p("sino", 0, 0, 2.2, 0)], paletas=PALETAS)
pref("ruina", "Ruína", "ruina", [x for k, x in enumerate(casa(3, 2, telhado_mat="pedra", parede_mat="pedra")) if k % 3 != 1 and x["m"] not in ("telhado", "porta")] + [p("tronco_caido", 2.0, 0.6, 3.0, 30)], paletas={"Pedra": {}, "Tijolo": {"pedra": "tijolo"}})
pref("acampamento", "Acampamento", "acampamento", [p("barricada", -3, 0, 0, 90), p("barricada", 3, 0, 0, 90), p("caixote", 1, 0, -2, 20), p("barril", -1, 0, -2.4, 0), p("lareira", 0, 0, 1.5, 0), p("cama", -2, 0, 3, 90)], paletas=PALETAS, loot={"2": "acampamento", "3": "provisoes"})
pref("caverna", "Caverna pequena", "caverna", [p("caverna_entrada", 0, 0, 6, 0), p("caverna_corredor", 0, 0, 2, 0), p("caverna_sala", 0, 0, -4, 0), p("bau", 0, 0, -6, 0)], paletas={"Rocha": {}})

def salvar(tipo, lista):
    pasta = os.path.join(raiz, "dados", tipo)
    os.makedirs(pasta, exist_ok=True)
    def arred(v):
        if isinstance(v, float): return round(v, 3)
        if isinstance(v, list): return [arred(x) for x in v]
        if isinstance(v, dict): return {k: arred(x) for k, x in v.items()}
        return v
    with open(os.path.join(pasta, "base.json"), "w", encoding="utf-8") as f:
        json.dump({"lista": arred(lista)}, f, ensure_ascii=False, indent=1)

salvar("modulos", M)
salvar("materiais_construcao", MAT)
salvar("prefabs", PREF)
print(len(M), "módulos,", len(MAT), "materiais,", len(PREF), "prefabs")
