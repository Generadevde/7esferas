"""Gera dados/especies/bichos.json e dados/golpes/bichos.json.

As 12 espécies são a fauna comum do documento do criador (I-15): galinha,
vaca, ovelha, cabra, porco, cavalo, burro, cão, gato, lobo, urso e águia,
cada uma com o que o documento pede (bando e ovos, leite, lã, escalada,
carga, montaria, guarda, caça, alcateia, território, voo). Tudo é
combinação de forma, atributos, comportamento e produção: nenhum código por
espécie. Medidas em metros (adulto). Densidade: bandos esperados por célula de 128 m.
"""
import json, os, sys
raiz = sys.argv[1]
E = []
def esp(id, nome, tipo, forma, cores, atributos, comp, **kw):
    d = {"id": id, "nome": nome, "tipo": tipo, "bicho": True, "comum": True, "forma": forma, "cores": cores,
         "atributos": atributos, "comportamento": comp}
    d.update(kw)
    E.append(d)

# comportamento: dieta, grupo, tamanho_grupo, medo (0..1), agressividade, territorio (m),
# presas, noturno, raio_medo (m), voa, escala
esp("galinha", "Galinha", "ave",
    {"tronco": [0.3, 0.22, 0.24], "perna": [0.15, 0.028], "pescoco": [0.1, 0.07, 65], "cabeca": [0.09, 0.07, 0.09],
     "bico": [0.045, 0.03], "crista": True, "cauda": [0.12, 0.1, 55], "asas": [0.36], "inclinacao": 8},
    {"corpo": "e8e2d4", "barriga": "efeae0", "pernas": "d9a441", "bico": "d9a441", "crista": "c0392b", "asas": "ddd5c4"},
    {"vida_max": 12, "forca": 1, "agilidade": 14, "resistencia": 1, "percepcao": 12, "velocidade": -6, "estamina_max": 40, "defesa": 0},
    {"dieta": "onivoro", "grupo": "bando", "tamanho_grupo": [3, 7], "medo": 0.95, "agressividade": 0.0, "raio_medo": 5.0, "pasta": True},
    variantes=[{"corpo": "a8683a", "barriga": "b87a48", "asas": "8a5230"}, {"corpo": "2e2a26", "barriga": "3a3430", "asas": "26221e"}],
    biomas=["campos", "floresta_temperada", "savana"], densidade=0.12,
    producao={"item": "ovo", "horas": 24, "metodo": "bota"}, loot=[["carne_crua", 1, 1], ["pena", 1, 3]],
    domesticacao={"comida": ["trigo"], "vezes": 2}, golpes={"soco": "bicada", "chute": "bicada"}, vida_anos=[5, 8], maioridade=0.4)
esp("vaca", "Vaca", "quadrupede",
    {"tronco": [1.6, 0.72, 0.8], "perna": [0.72, 0.15], "pescoco": [0.32, 0.4, 22], "cabeca": [0.46, 0.3, 0.34],
     "focinho": [0.16, 0.27, 0.22], "orelhas": ["lateral", 0.14], "chifres": ["reto", 0.16], "cauda": [0.75, 0.06, -72], "manchas": 5},
    {"corpo": "efeae0", "detalhe": "2a2622", "focinho": "d9a0a0", "chifre": "e8dcc0", "cascos": "2a2420", "nariz": "8a5a5a"},
    {"vida_max": 160, "forca": 14, "agilidade": 4, "resistencia": 16, "percepcao": 8, "velocidade": 0, "estamina_max": 120, "defesa": 4},
    {"dieta": "herbivoro", "grupo": "manada", "tamanho_grupo": [3, 6], "medo": 0.5, "agressividade": 0.05, "raio_medo": 6.0, "pasta": True},
    variantes=[{"corpo": "7a4a2a", "detalhe": "efeae0"}, {"corpo": "2a2622", "detalhe": "efeae0", "focinho": "3a3430"}],
    biomas=["campos", "savana"], densidade=0.1,
    producao={"item": "leite", "horas": 24, "metodo": "ordenhar"}, loot=[["carne_crua", 3, 5], ["couro", 2, 3]],
    domesticacao={"comida": ["trigo", "palha"], "vezes": 3}, golpes={"soco": "investida", "chute": "investida"}, vida_anos=[18, 22], maioridade=2.0)
esp("ovelha", "Ovelha", "quadrupede",
    {"tronco": [0.95, 0.56, 0.55], "perna": [0.4, 0.07], "pescoco": [0.18, 0.22, 30], "cabeca": [0.28, 0.18, 0.22],
     "focinho": [0.08, 0.13, 0.13], "orelhas": ["lateral", 0.1], "cauda": [0.12, 0.1, -60], "la": True},
    {"corpo": "3a3430", "pele": "c8bcb0", "la": "ece6d6", "pernas": "3a3430", "focinho": "3a3430", "detalhe": "3a3430", "cascos": "2a2420"},
    {"vida_max": 60, "forca": 4, "agilidade": 8, "resistencia": 6, "percepcao": 9, "velocidade": -2, "estamina_max": 80, "defesa": 3},
    {"dieta": "herbivoro", "grupo": "manada", "tamanho_grupo": [4, 8], "medo": 0.85, "agressividade": 0.0, "raio_medo": 7.0, "pasta": True},
    variantes=[{"la": "d8d0c0"}, {"la": "3a3430", "corpo": "2a2420"}],
    biomas=["campos", "montanha", "pinheiros"], densidade=0.12,
    producao={"item": "la", "horas": 72, "metodo": "tosquiar"}, loot=[["carne_crua", 2, 3], ["la", 1, 2]],
    domesticacao={"comida": ["trigo", "palha"], "vezes": 2}, golpes={"soco": "investida", "chute": "investida"}, vida_anos=[10, 12], maioridade=1.0)
esp("cabra", "Cabra", "quadrupede",
    {"tronco": [0.9, 0.4, 0.48], "perna": [0.5, 0.065], "pescoco": [0.28, 0.15, 48], "cabeca": [0.28, 0.16, 0.2],
     "focinho": [0.08, 0.11, 0.12], "orelhas": ["lateral", 0.1], "chifres": ["curvo_tras", 0.22], "barba": True, "cauda": [0.12, 0.05, 45]},
    {"corpo": "d8cdb8", "detalhe": "8a6a4a", "focinho": "c8bca8", "chifre": "8a7a62", "cascos": "3a3028"},
    {"vida_max": 60, "forca": 7, "agilidade": 16, "resistencia": 8, "percepcao": 11, "velocidade": 6, "estamina_max": 120, "defesa": 3},
    {"dieta": "herbivoro", "grupo": "manada", "tamanho_grupo": [2, 5], "medo": 0.6, "agressividade": 0.2, "raio_medo": 6.0, "pasta": True, "escala": True},
    variantes=[{"corpo": "8a6a4a", "detalhe": "3a3028"}, {"corpo": "2e2a26", "detalhe": "efeae0"}],
    biomas=["montanha", "campos", "savana"], densidade=0.1,
    producao={"item": "leite", "horas": 24, "metodo": "ordenhar"}, loot=[["carne_crua", 1, 2], ["couro", 1, 1]],
    domesticacao={"comida": ["trigo", "palha"], "vezes": 2}, golpes={"soco": "investida", "chute": "investida"}, vida_anos=[12, 15], maioridade=1.0)
esp("porco", "Porco", "quadrupede",
    {"tronco": [1.05, 0.55, 0.55], "perna": [0.27, 0.1], "pescoco": [0.08, 0.42, 8], "cabeca": [0.3, 0.34, 0.32],
     "focinho": [0.09, 0.17, 0.13], "orelhas": ["pontuda", 0.12], "cauda": [0.12, 0.03, 25]},
    {"corpo": "e6a8a0", "focinho": "d88a84", "nariz": "b86a64", "cascos": "8a5a5a"},
    {"vida_max": 80, "forca": 7, "agilidade": 6, "resistencia": 10, "percepcao": 10, "velocidade": -2, "estamina_max": 90, "defesa": 4},
    {"dieta": "onivoro", "grupo": "bando", "tamanho_grupo": [2, 4], "medo": 0.6, "agressividade": 0.15, "raio_medo": 5.0, "pasta": True, "abrigo": True},
    variantes=[{"corpo": "4a3a32", "focinho": "3a2e28"}, {"corpo": "c89a8a", "manchas": True}],
    biomas=["floresta_temperada", "campos", "pantano"], densidade=0.08,
    loot=[["carne_crua", 3, 4], ["couro", 1, 1]],
    domesticacao={"comida": ["trigo", "pao_rustico", "carne_crua"], "vezes": 2}, golpes={"soco": "mordida", "chute": "investida"}, vida_anos=[12, 15], maioridade=0.6)
esp("cavalo", "Cavalo", "quadrupede",
    {"tronco": [1.55, 0.52, 0.72], "perna": [0.95, 0.1], "pescoco": [0.75, 0.26, 55], "cabeca": [0.58, 0.2, 0.26],
     "orelhas": ["pontuda", 0.12], "crina": True, "cauda": [0.8, 0.12, -55], "cabeca_angulo": 38},
    {"corpo": "7a4a2a", "crina": "2a1e16", "cascos": "2a2420", "focinho": "6a4026", "nariz": "1e1612"},
    {"vida_max": 180, "forca": 16, "agilidade": 12, "resistencia": 14, "percepcao": 12, "velocidade": 40, "estamina_max": 220, "defesa": 4},
    {"dieta": "herbivoro", "grupo": "manada", "tamanho_grupo": [3, 6], "medo": 0.7, "agressividade": 0.05, "raio_medo": 10.0, "pasta": True},
    variantes=[{"corpo": "2a2420", "crina": "1a1614"}, {"corpo": "d8ccb4", "crina": "efeae0"}, {"corpo": "8a8278", "crina": "3a3430", "manchas": True}],
    biomas=["campos", "savana"], densidade=0.06,
    loot=[["carne_crua", 3, 4], ["couro", 2, 3]],
    domesticacao={"comida": ["trigo", "palha"], "vezes": 4}, montaria={"carga": 60, "sela": True},
    golpes={"soco": "mordida", "chute": "investida"}, vida_anos=[25, 30], maioridade=3.0)
esp("burro", "Burro", "quadrupede",
    {"tronco": [1.1, 0.44, 0.58], "perna": [0.62, 0.085], "pescoco": [0.48, 0.22, 48], "cabeca": [0.48, 0.19, 0.24],
     "orelhas": ["pontuda", 0.28], "crina": True, "cauda": [0.55, 0.06, -65], "cara_clara": True, "cabeca_angulo": 32},
    {"corpo": "8a8278", "barriga": "d8d0c4", "crina": "3a3430", "cascos": "2a2420", "focinho": "c8c0b4"},
    {"vida_max": 150, "forca": 14, "agilidade": 8, "resistencia": 18, "percepcao": 10, "velocidade": 18, "estamina_max": 280, "defesa": 4},
    {"dieta": "herbivoro", "grupo": "manada", "tamanho_grupo": [1, 3], "medo": 0.45, "agressividade": 0.1, "raio_medo": 6.0, "pasta": True},
    variantes=[{"corpo": "6a5a4a"}],
    biomas=["savana", "deserto", "campos", "montanha"], densidade=0.04,
    loot=[["carne_crua", 2, 3], ["couro", 2, 2]],
    domesticacao={"comida": ["trigo", "palha"], "vezes": 3}, montaria={"carga": 120, "sela": True},
    golpes={"soco": "mordida", "chute": "investida"}, vida_anos=[30, 40], maioridade=3.0)
esp("cao", "Cão", "quadrupede",
    {"tronco": [0.68, 0.27, 0.3], "perna": [0.4, 0.065], "pescoco": [0.2, 0.14, 50], "cabeca": [0.22, 0.17, 0.17],
     "focinho": [0.13, 0.1, 0.1], "orelhas": ["caida", 0.1], "cauda": [0.35, 0.05, 35]},
    {"corpo": "b8864e", "barriga": "e8d0a8", "detalhe": "8a5a2e", "focinho": "a07040"},
    {"vida_max": 70, "forca": 8, "agilidade": 18, "resistencia": 8, "percepcao": 20, "velocidade": 26, "estamina_max": 140, "defesa": 2},
    {"dieta": "carnivoro", "grupo": "bando", "tamanho_grupo": [1, 3], "medo": 0.35, "agressividade": 0.3, "raio_medo": 4.0, "guarda": True},
    variantes=[{"corpo": "2e2a26", "barriga": "8a6a4a"}, {"corpo": "efeae0", "detalhe": "3a3430", "focinho": "d8d0c4"}],
    biomas=["campos", "floresta_temperada"], densidade=0.04,
    loot=[["carne_crua", 1, 1]],
    domesticacao={"comida": ["carne_crua", "carne_assada"], "vezes": 2}, golpes={"soco": "mordida", "chute": "mordida"}, vida_anos=[11, 14], maioridade=1.0)
esp("gato", "Gato", "quadrupede",
    {"tronco": [0.42, 0.17, 0.19], "perna": [0.24, 0.04], "pescoco": [0.07, 0.1, 60], "cabeca": [0.13, 0.13, 0.12],
     "focinho": [0.04, 0.07, 0.06], "orelhas": ["pontuda", 0.06], "cauda": [0.4, 0.03, 55]},
    {"corpo": "7a7a7a", "barriga": "c8c8c8", "focinho": "c8c8c8", "olhos": "c8b030"},
    {"vida_max": 30, "forca": 3, "agilidade": 26, "resistencia": 3, "percepcao": 22, "velocidade": 22, "estamina_max": 90, "defesa": 1},
    {"dieta": "carnivoro", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.7, "agressividade": 0.1, "raio_medo": 4.0,
     "presas": ["galinha"], "noturno": True},
    variantes=[{"corpo": "d8883a", "barriga": "efe0c8"}, {"corpo": "1e1c1a", "barriga": "1e1c1a", "focinho": "2a2826"}],
    biomas=["campos", "floresta_temperada", "savana"], densidade=0.05,
    loot=[["carne_crua", 1, 1]],
    domesticacao={"comida": ["carne_crua"], "vezes": 3}, golpes={"soco": "mordida", "chute": "mordida"}, vida_anos=[13, 17], maioridade=1.0)
esp("lobo", "Lobo", "quadrupede",
    {"tronco": [1.0, 0.33, 0.4], "perna": [0.55, 0.08], "pescoco": [0.24, 0.2, 38], "cabeca": [0.28, 0.21, 0.21],
     "focinho": [0.17, 0.11, 0.11], "orelhas": ["pontuda", 0.12], "cauda": [0.5, 0.09, -28], "cauda_cheia": True},
    {"corpo": "6e6a64", "barriga": "c8c0b4", "focinho": "8a8278", "olhos": "c8a030"},
    {"vida_max": 90, "forca": 11, "agilidade": 18, "resistencia": 10, "percepcao": 22, "velocidade": 30, "estamina_max": 160, "defesa": 3},
    {"dieta": "carnivoro", "grupo": "alcateia", "tamanho_grupo": [3, 5], "medo": 0.3, "agressividade": 0.6, "raio_medo": 0.0,
     "presas": ["ovelha", "cabra", "galinha", "porco", "pessoa"], "noturno": True, "raio_caca": 30.0},
    variantes=[{"corpo": "4a4642", "barriga": "8a8278"}, {"corpo": "e8e2d8", "barriga": "efeae0", "focinho": "d8d0c4"}],
    biomas=["floresta_temperada", "pinheiros", "tundra", "neve"], densidade=0.07,
    loot=[["carne_crua", 2, 2], ["couro", 2, 2]],
    golpes={"soco": "mordida", "chute": "mordida_forte"}, vida_anos=[8, 12], maioridade=1.5)
esp("urso", "Urso", "quadrupede",
    {"tronco": [1.55, 0.78, 0.82], "perna": [0.52, 0.2], "pescoco": [0.2, 0.46, 18], "cabeca": [0.42, 0.4, 0.36],
     "focinho": [0.18, 0.2, 0.16], "orelhas": ["redonda", 0.1], "cauda": [0.1, 0.08, 0]},
    {"corpo": "5e4230", "focinho": "8a6a4a", "nariz": "1a1210"},
    {"vida_max": 260, "forca": 22, "agilidade": 8, "resistencia": 20, "percepcao": 14, "velocidade": 22, "estamina_max": 160, "defesa": 10},
    {"dieta": "onivoro", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.15, "agressividade": 0.4, "territorio": 9.0,
     "presas": ["porco", "cabra", "ovelha"], "raio_medo": 0.0},
    variantes=[{"corpo": "2a2420"}, {"corpo": "6a4a30"}],
    biomas=["pinheiros", "floresta_temperada", "tundra", "montanha"], densidade=0.025,
    loot=[["carne_crua", 5, 6], ["couro", 3, 4]],
    golpes={"soco": "patada", "chute": "mordida_forte"}, vida_anos=[20, 25], maioridade=3.0)
esp("aguia", "Águia", "ave",
    {"tronco": [0.42, 0.24, 0.24], "perna": [0.13, 0.04], "pescoco": [0.06, 0.1, 60], "cabeca": [0.13, 0.11, 0.11],
     "bico": [0.07, 0.04], "bico_curvo": True, "cauda": [0.22, 0.16, -8], "asas": [1.6], "inclinacao": 38},
    {"corpo": "4a3426", "barriga": "5a4230", "pernas": "d9b030", "bico": "d9b030", "asas": "3e2c20", "cauda": "efeae0", "olhos": "c89020"},
    {"vida_max": 35, "forca": 6, "agilidade": 24, "resistencia": 4, "percepcao": 30, "velocidade": 30, "estamina_max": 200, "defesa": 1},
    {"dieta": "carnivoro", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.6, "agressividade": 0.1, "raio_medo": 12.0,
     "presas": ["galinha"], "voa": True, "altura_voo": 24.0, "raio_caca": 40.0},
    biomas=["montanha", "campos", "savana", "pinheiros"], densidade=0.04,
    loot=[["pena", 2, 4]],
    golpes={"soco": "garra", "chute": "garra"}, vida_anos=[20, 30], maioridade=2.0)

# ---------------------------------------------------------------- fauna fantástica (I-15)
# Os 12 exemplos do documento. Não nascem sozinhos no mundo (comum=False):
# aparecem quando o criador põe, por evento, invocação ou como chefes.
# As habilidades são magias do catálogo (o mesmo executor das pessoas).
def fant(id, nome, tipo, forma, cores, atributos, comp, magias, **kw):
    esp(id, nome, tipo, forma, cores, atributos, comp, magias=magias, **kw)
    E[-1]["comum"] = False
    E[-1]["fantastico"] = True
    E[-1]["fonte"] = "Fauna fantástica (I-15); corpo, números e magias do Claude, editáveis"

fant("grifo", "Grifo", "quadrupede",
     {"tronco": [1.6, 0.6, 0.75], "perna": [0.8, 0.12], "pescoco": [0.45, 0.28, 50], "cabeca": [0.38, 0.28, 0.3], "bico": [0.18, 0.1], "bico_curvo": True,
      "asas": [2.4], "cauda": [0.9, 0.12, -40], "cauda_cheia": True},
     {"corpo": "c8a060", "barriga": "e8d8b0", "detalhe": "6a4a2a", "pernas": "c8a060", "bico": "d9b030", "asas": "8a6a3a", "cascos": "3a2a1a"},
     {"vida_max": 320, "forca": 22, "agilidade": 18, "resistencia": 16, "percepcao": 24, "velocidade": 36, "estamina_max": 260, "defesa": 6},
     {"dieta": "carnivoro", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.25, "agressividade": 0.3, "raio_medo": 10.0, "voa": True, "altura_voo": 20.0},
     [], biomas=[], densidade=0.0, loot=[["pena", 3, 6]], domesticacao={"comida": ["carne_crua", "carne_assada"], "vezes": 6},
     montaria={"carga": 80, "sela": True, "voa": True}, golpes={"soco": "garra", "chute": "patada"}, vida_anos=[60, 90], maioridade=4.0)
fant("dracono", "Dracono", "quadrupede",
     {"tronco": [1.9, 0.75, 0.75], "perna": [0.6, 0.16], "pescoco": [0.6, 0.3, 30], "cabeca": [0.5, 0.32, 0.36], "focinho": [0.2, 0.24, 0.2],
      "chifres": ["curvo_tras", 0.3], "crista": True, "cauda": [1.6, 0.18, -15]},
     {"corpo": "a83a22", "barriga": "e8a050", "detalhe": "3a1a12", "chifre": "2a1a12", "cascos": "2a1a12", "crista": "f0a030"},
     {"vida_max": 420, "forca": 24, "agilidade": 10, "resistencia": 24, "percepcao": 12, "velocidade": 18, "estamina_max": 240, "defesa": 10},
     {"dieta": "carnivoro", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.15, "agressividade": 0.35, "raio_medo": 8.0},
     ["bola_de_fogo"], esfera="materia", imune=["queimadura"], biomas=[], densidade=0.0, loot=[["couro", 3, 5]],
     domesticacao={"comida": ["carne_crua"], "vezes": 6}, montaria={"carga": 140, "sela": True}, golpes={"soco": "mordida_forte", "chute": "patada"},
     vida_anos=[80, 120], maioridade=5.0)
fant("serpente_das_brumas", "Serpente das brumas", "quadrupede",
     {"tronco": [3.0, 0.32, 0.3], "perna": [0.06, 0.05], "pescoco": [0.4, 0.2, 20], "cabeca": [0.34, 0.24, 0.16], "cauda": [1.8, 0.14, -5]},
     {"corpo": "5a7a6a", "barriga": "b8c8b0", "detalhe": "2a3a32", "cascos": "2a3a32", "focinho": "5a7a6a"},
     {"vida_max": 140, "forca": 12, "agilidade": 22, "resistencia": 8, "percepcao": 18, "velocidade": 12, "estamina_max": 160, "defesa": 3},
     {"dieta": "carnivoro", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.4, "agressividade": 0.5, "raio_medo": 6.0, "noturno": True},
     ["veneno_progressivo", "nevoa_de_vapor"], esfera="vida", biomas=[], densidade=0.0, loot=[["couro", 1, 2]],
     golpes={"soco": "mordida", "chute": "mordida_forte"}, vida_anos=[30, 50], maioridade=2.0)
fant("golem_de_minerio", "Golem de minério", "quadrupede",
     {"tronco": [1.4, 1.1, 1.1], "perna": [0.8, 0.32], "pescoco": [0.1, 0.5, 5], "cabeca": [0.55, 0.45, 0.45], "manchas": 6},
     {"corpo": "6e6a66", "barriga": "5a5652", "detalhe": "c8a050", "pernas": "5e5a56", "cascos": "3e3a36", "focinho": "6e6a66"},
     {"vida_max": 600, "forca": 30, "agilidade": 2, "resistencia": 34, "percepcao": 6, "velocidade": -6, "estamina_max": 400, "defesa": 18},
     {"dieta": "nenhuma", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.0, "agressividade": 0.2, "raio_medo": 4.0},
     ["terremoto_local"], esfera="materia", biomas=[], densidade=0.0, loot=[["pedra_bruta", 6, 12], ["minerio_ferro", 2, 5]],
     domesticacao={"comida": ["minerio_ferro"], "vezes": 5}, montaria={"carga": 300, "sela": False}, golpes={"soco": "patada", "chute": "investida"},
     vida_anos=[500, 900], maioridade=1.0)
fant("cervo_luminoso", "Cervo luminoso", "quadrupede",
     {"tronco": [1.3, 0.45, 0.62], "perna": [0.85, 0.08], "pescoco": [0.5, 0.2, 55], "cabeca": [0.4, 0.18, 0.22], "orelhas": ["pontuda", 0.14],
      "chifres": ["reto", 0.5], "cauda": [0.15, 0.08, 40], "cabeca_angulo": 30},
     {"corpo": "e8e0c8", "barriga": "fffaf0", "detalhe": "f0d070", "chifre": "fff0a0", "cascos": "c8b890", "focinho": "e8e0c8"},
     {"vida_max": 160, "forca": 8, "agilidade": 24, "resistencia": 10, "percepcao": 26, "velocidade": 34, "estamina_max": 260, "defesa": 4},
     {"dieta": "herbivoro", "grupo": "manada", "tamanho_grupo": [1, 3], "medo": 0.8, "agressividade": 0.0, "raio_medo": 14.0, "pasta": True},
     ["circulo_de_regeneracao", "toque_restaurador"], esfera="vida", biomas=[], densidade=0.0, loot=[],
     domesticacao={"comida": ["trigo"], "vezes": 8}, golpes={"soco": "investida", "chute": "investida"}, vida_anos=[40, 70], maioridade=2.0)
fant("corvo_ancestral", "Corvo ancestral", "ave",
     {"tronco": [0.4, 0.2, 0.2], "perna": [0.12, 0.03], "pescoco": [0.06, 0.09, 50], "cabeca": [0.12, 0.1, 0.1], "bico": [0.08, 0.035],
      "cauda": [0.2, 0.12, -10], "asas": [1.2], "inclinacao": 30},
     {"corpo": "1a1820", "barriga": "2a2632", "pernas": "2a2632", "bico": "2a2632", "asas": "141218", "cauda": "1a1820", "olhos": "9ac8ff"},
     {"vida_max": 50, "forca": 4, "agilidade": 26, "resistencia": 4, "percepcao": 40, "velocidade": 28, "estamina_max": 200, "defesa": 1},
     {"dieta": "onivoro", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.5, "agressividade": 0.0, "raio_medo": 10.0, "voa": True, "altura_voo": 18.0},
     ["farol_vivo", "sussurro_do_medo"], esfera="ancestralidade", biomas=[], densidade=0.0, loot=[["pena", 1, 3]],
     domesticacao={"comida": ["carne_crua", "trigo"], "vezes": 4}, golpes={"soco": "bicada", "chute": "garra"}, vida_anos=[100, 200], maioridade=1.0)
fant("lobo_temporal", "Lobo temporal", "quadrupede",
     {"tronco": [1.1, 0.4, 0.5], "perna": [0.6, 0.08], "pescoco": [0.28, 0.2, 35], "cabeca": [0.34, 0.2, 0.24], "focinho": [0.18, 0.12, 0.12],
      "orelhas": ["pontuda", 0.14], "cauda": [0.55, 0.12, -25], "cauda_cheia": True},
     {"corpo": "c8b880", "barriga": "efe6c8", "detalhe": "6a5a30", "cascos": "3a3020", "focinho": "e8dcb0", "nariz": "2a2018", "olhos": "fff0a0"},
     {"vida_max": 150, "forca": 14, "agilidade": 24, "resistencia": 10, "percepcao": 20, "velocidade": 26, "estamina_max": 220, "defesa": 4},
     {"dieta": "carnivoro", "grupo": "alcateia", "tamanho_grupo": [2, 4], "medo": 0.2, "agressividade": 0.6, "raio_medo": 8.0},
     ["passado_fantasma", "aceleracao_pessoal"], esfera="tempo", biomas=[], densidade=0.0, loot=[["couro", 1, 2]],
     domesticacao={"comida": ["carne_crua"], "vezes": 6}, golpes={"soco": "mordida", "chute": "mordida_forte"}, vida_anos=[30, 50], maioridade=1.5)
fant("peixe_dimensional", "Peixe dimensional", "quadrupede",
     {"tronco": [0.9, 0.22, 0.4], "perna": [0.03, 0.03], "cabeca": [0.25, 0.2, 0.3], "cauda": [0.35, 0.3, 0], "crista": True},
     {"corpo": "4a5acd", "barriga": "c0c8ff", "detalhe": "8a6cff", "crista": "b0a0ff", "cascos": "4a5acd", "focinho": "4a5acd"},
     {"vida_max": 40, "forca": 2, "agilidade": 30, "resistencia": 4, "percepcao": 16, "velocidade": 20, "estamina_max": 200, "defesa": 1},
     {"dieta": "herbivoro", "grupo": "bando", "tamanho_grupo": [2, 6], "medo": 0.9, "agressividade": 0.0, "raio_medo": 8.0, "nada": True},
     ["portal_gemeo"], esfera="espaco", biomas=[], densidade=0.0, loot=[["carne_crua", 1, 1]], golpes={"soco": "bicada", "chute": "bicada"},
     vida_anos=[8, 15], maioridade=0.5)
fant("tartaruga_colossal", "Tartaruga colossal", "quadrupede",
     {"tronco": [3.6, 2.6, 1.4], "perna": [0.7, 0.45], "pescoco": [0.8, 0.5, 15], "cabeca": [0.7, 0.55, 0.5], "cauda": [0.6, 0.3, -20], "manchas": 10},
     {"corpo": "5a6a3a", "barriga": "c8b880", "detalhe": "3a4a22", "pernas": "7a8a5a", "cascos": "3a4a22", "focinho": "7a8a5a"},
     {"vida_max": 2400, "forca": 40, "agilidade": 1, "resistencia": 60, "percepcao": 8, "velocidade": -12, "estamina_max": 600, "defesa": 30},
     {"dieta": "herbivoro", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.0, "agressividade": 0.0, "raio_medo": 3.0, "pasta": True},
     [], biomas=[], densidade=0.0, loot=[["couro", 8, 12]], domesticacao={"comida": ["trigo", "palha"], "vezes": 10},
     montaria={"carga": 2000, "sela": True}, golpes={"soco": "investida", "chute": "investida"}, vida_anos=[300, 500], maioridade=20.0)
fant("dragao_de_tempestade", "Dragão de tempestade", "quadrupede",
     {"tronco": [3.0, 1.1, 1.2], "perna": [1.1, 0.26], "pescoco": [1.4, 0.4, 45], "cabeca": [0.8, 0.45, 0.5], "focinho": [0.35, 0.34, 0.3],
      "chifres": ["curvo_tras", 0.6], "crista": True, "asas": [5.0], "cauda": [2.8, 0.28, -10]},
     {"corpo": "3e5a8a", "barriga": "a8c0e0", "detalhe": "1e2a44", "chifre": "e8e8f0", "cascos": "1e2a44", "crista": "7ad0ff", "asas": "2e4a7a", "focinho": "4e6a9a"},
     {"vida_max": 3000, "forca": 60, "agilidade": 18, "resistencia": 50, "percepcao": 30, "velocidade": 40, "estamina_max": 900, "defesa": 26},
     {"dieta": "carnivoro", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.0, "agressividade": 0.7, "raio_medo": 0.0, "voa": True, "altura_voo": 30.0},
     ["relampago_em_cadeia", "trovao_ascendente"], esfera="energia", imune=["atordoar"], nivel=40, biomas=[], densidade=0.0, loot=[["couro", 10, 16], ["ouro_pepita", 4, 10]],
     golpes={"soco": "mordida_forte", "chute": "patada"}, vida_anos=[800, 1200], maioridade=50.0,
     chefe={"titulo": "Senhor das tempestades", "fases": [{"vida": 0.6, "magia": "trovao_ascendente", "aviso": "O céu responde ao dragão."},
                                                            {"vida": 0.3, "magia": "c01_aurora_do_fim", "aviso": "A luz se apaga."}]})
fant("colosso_do_vazio", "Colosso do Vazio", "quadrupede",
     {"tronco": [3.4, 2.0, 2.2], "perna": [1.6, 0.5], "pescoco": [0.4, 0.8, 10], "cabeca": [1.0, 0.8, 0.8], "chifres": ["reto", 0.8], "crista": True},
     {"corpo": "2e2450", "barriga": "4a3a7a", "detalhe": "8a6cff", "pernas": "241c40", "cascos": "8a6cff", "focinho": "2e2450", "olhos": "d0c0ff", "chifre": "b0a0ff", "crista": "8a6cff"},
     {"vida_max": 5000, "forca": 80, "agilidade": 4, "resistencia": 80, "percepcao": 20, "velocidade": -6, "estamina_max": 1200, "defesa": 40},
     {"dieta": "nenhuma", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.0, "agressividade": 0.8, "raio_medo": 0.0},
     ["buraco_negro", "pressao_gravitacional", "repulsor_de_massa"], esfera="espaco", nivel=60, biomas=[], densidade=0.0, loot=[["ouro_pepita", 10, 20]],
     golpes={"soco": "patada", "chute": "investida"}, vida_anos=[5000, 9000], maioridade=100.0,
     chefe={"titulo": "Colosso do Vazio", "fases": [{"vida": 0.7, "magia": "constelacao_de_singularidades", "aviso": "O chão começa a cair para dentro dele."},
                                                     {"vida": 0.35, "magia": "c11_singularidade_soberana", "aviso": "O Vazio abre a boca."}]})
fant("devorador_de_eras", "Devorador de Eras", "quadrupede",
     {"tronco": [4.0, 1.8, 2.0], "perna": [1.4, 0.45], "pescoco": [1.0, 0.7, 25], "cabeca": [1.1, 0.8, 0.9], "focinho": [0.5, 0.6, 0.5],
      "chifres": ["reto", 1.0], "crista": True, "cauda": [3.0, 0.4, -10]},
     {"corpo": "5a4a2a", "barriga": "d8c27a", "detalhe": "fff4c8", "chifre": "fff4c8", "cascos": "2a2010", "crista": "d8c27a", "olhos": "fff4c8"},
     {"vida_max": 8000, "forca": 90, "agilidade": 8, "resistencia": 90, "percepcao": 30, "velocidade": 0, "estamina_max": 1500, "defesa": 45},
     {"dieta": "nenhuma", "grupo": "solitario", "tamanho_grupo": [1, 1], "medo": 0.0, "agressividade": 0.8, "raio_medo": 0.0},
     ["prisao_temporal", "relogio_quebrado", "campo_de_lentidao"], esfera="tempo", nivel=80, biomas=[], densidade=0.0, loot=[["ouro_pepita", 20, 40]],
     golpes={"soco": "patada", "chute": "mordida_forte"}, vida_anos=[9000, 9999], maioridade=500.0,
     chefe={"titulo": "Devorador de Eras", "fases": [{"vida": 0.66, "magia": "duelo_fora_do_tempo", "aviso": "O tempo em volta para."},
                                                      {"vida": 0.33, "magia": "", "evento": "", "aviso": "As eras tremem."}]})

GOLPES = [
    {"id": "mordida", "nome": "Mordida", "ordem": 20, "tipo": "soco", "anim": "morder", "velocidade": 1.0, "duracao": 0.5,
     "janela": [0.38, 0.5], "combo": [9, 9], "proximo": "", "dano": 8, "alcance": 1.3, "angulo": 60, "empurrao": 0.6,
     "estamina": 6, "risco": 0.0, "som": "soco", "efeito": "faisca", "avanco": 0.4, "bicho": True},
    {"id": "mordida_forte", "nome": "Mordida forte", "ordem": 21, "tipo": "chute", "anim": "morder", "velocidade": 0.8, "duracao": 0.7,
     "janela": [0.48, 0.62], "combo": [9, 9], "proximo": "", "dano": 13, "alcance": 1.5, "angulo": 50, "empurrao": 1.2,
     "estamina": 10, "risco": 0.15, "som": "soco", "efeito": "faisca_forte", "avanco": 0.9, "bicho": True},
    {"id": "bicada", "nome": "Bicada", "ordem": 22, "tipo": "soco", "anim": "morder", "velocidade": 1.3, "duracao": 0.4,
     "janela": [0.26, 0.36], "combo": [9, 9], "proximo": "", "dano": 2, "alcance": 0.6, "angulo": 60, "empurrao": 0.1,
     "estamina": 3, "risco": 0.0, "som": "soco", "efeito": "faisca", "avanco": 0.1, "bicho": True},
    {"id": "investida", "nome": "Investida", "ordem": 23, "tipo": "soco", "anim": "investir", "velocidade": 1.0, "duracao": 0.6,
     "janela": [0.42, 0.56], "combo": [9, 9], "proximo": "", "dano": 10, "alcance": 1.6, "angulo": 50, "empurrao": 3.0,
     "estamina": 10, "risco": 0.2, "som": "soco", "efeito": "faisca_forte", "avanco": 1.2, "bicho": True},
    {"id": "patada", "nome": "Patada", "ordem": 24, "tipo": "soco", "anim": "patada", "velocidade": 1.0, "duracao": 0.7,
     "janela": [0.45, 0.6], "combo": [9, 9], "proximo": "", "dano": 16, "alcance": 1.8, "angulo": 70, "empurrao": 3.5,
     "estamina": 12, "risco": 0.25, "som": "soco", "efeito": "faisca_forte", "avanco": 0.6, "bicho": True},
    {"id": "garra", "nome": "Garra", "ordem": 25, "tipo": "soco", "anim": "morder", "velocidade": 1.1, "duracao": 0.45,
     "janela": [0.3, 0.42], "combo": [9, 9], "proximo": "", "dano": 6, "alcance": 1.1, "angulo": 70, "empurrao": 0.5,
     "estamina": 5, "risco": 0.0, "som": "soco", "efeito": "faisca", "avanco": 0.3, "bicho": True},
]

def salvar(pasta, nome, lista):
    os.makedirs(os.path.join(raiz, "dados", pasta), exist_ok=True)
    with open(os.path.join(raiz, "dados", pasta, nome), "w", encoding="utf-8") as f:
        json.dump({"lista": lista}, f, ensure_ascii=False, indent="\t")
salvar("especies", "bichos.json", E)
salvar("golpes", "bichos.json", GOLPES)
print(len(E), "espécies,", len(GOLPES), "golpes")
