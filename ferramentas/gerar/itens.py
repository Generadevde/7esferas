"""Gera dados/itens, dados/loot e dados/receitas (base).

Os 20 itens de exemplo são os do documento de itens do criador (seção 14),
montados com os componentes do editor. Os recursos e comidas básicas são de
uso geral (madeira, pedra, ferro, pão…).
"""
import json, os, sys
raiz = sys.argv[1]
I = []
def item(id, nome, tipo, forma, cor, valor, peso=1.0, **kw):
    d = {"id": id, "nome": nome, "tipo": tipo, "forma": forma, "cor": cor, "valor": valor, "peso": peso}
    d.update(kw)
    I.append(d)

# recursos e coisas do dia a dia
item("tora", "Tora de madeira", "recurso", "tora", "8a6440", 2, 3.0, pilha=50)
item("pedra_bruta", "Pedra bruta", "recurso", "pedra", "8d8a84", 1, 4.0, pilha=50)
item("minerio_ferro", "Minério de ferro", "recurso", "pedra", "6a5a52", 4, 4.0, pilha=50)
item("lingote_ferro", "Lingote de ferro", "recurso", "lingote", "7a7e86", 10, 2.0, pilha=50)
item("palha", "Feixe de palha", "recurso", "feixe", "c8a85a", 1, 1.0, pilha=50)
item("couro", "Couro", "recurso", "pano", "7a5232", 6, 1.0, pilha=50)
item("tecido", "Tecido", "recurso", "pano", "b8b0a0", 5, 0.5, pilha=50)
item("carne_crua", "Carne crua", "consumivel", "carne", "a8443a", 3, 0.5, pilha=20, consumivel={"fome": 15, "estraga_em": 24})
item("carne_assada", "Carne assada", "consumivel", "carne", "7a3a1c", 8, 0.5, pilha=20, consumivel={"fome": 45, "vida": 10, "estraga_em": 48})
item("trigo", "Trigo", "recurso", "feixe", "d8b860", 1, 0.5, pilha=50)
item("ouro_pepita", "Pepita de ouro", "recurso", "pedra", "e2c27a", 25, 0.3, pilha=50)
# o que vem dos bichos (I-10: ovos, leite, lã, penas)
item("ovo", "Ovo", "consumivel", "ovo_comum", "efe6d4", 2, 0.1, pilha=20, consumivel={"fome": 10, "estraga_em": 120})
item("leite", "Leite", "consumivel", "frasco", "f4f0e6", 3, 0.5, pilha=10, consumivel={"fome": 15, "sede": 25, "estamina": 20, "estraga_em": 24, "uso": "beber"})
item("la", "Lã", "recurso", "pano", "ece6d6", 4, 0.4, pilha=50)
item("pena", "Pena", "recurso", "pena", "e8e2d4", 1, 0.05, pilha=50)
item("sela", "Sela", "equipamento", "sela", "6a4026", 40, 6.0, slot="sela", descricao="Põe num bicho de montaria domesticado para poder montar.")
# ferramentas e armas simples
item("machado", "Machado", "arma", "machado", "8d8a84", 18, 2.5, slot="arma", ferramenta="machado", ataque={"dano": 11, "alcance": 1.6, "tipo": "corte", "velocidade": 0.9})
item("picareta", "Picareta", "arma", "picareta", "8d8a84", 18, 3.0, slot="arma", ferramenta="picareta", ataque={"dano": 10, "alcance": 1.5, "tipo": "impacto", "velocidade": 0.85})
item("espada_ferro", "Espada de ferro", "arma", "espada", "b8bcc4", 40, 2.0, slot="arma", ataque={"dano": 14, "alcance": 1.8, "tipo": "corte", "velocidade": 1.0})
item("bastao", "Bastão", "arma", "cajado", "6e4c33", 6, 1.5, slot="arma", ataque={"dano": 8, "alcance": 1.9, "tipo": "impacto", "velocidade": 1.1})
# consumíveis (ITENS 05): os exemplos do documento e o de uso geral
item("frasco_vazio", "Frasco vazio", "recurso", "frasco", "c8d8e0", 2, 0.2, pilha=20, descricao="Encha na água (F dentro do rio ou do lago).")
item("agua", "Água", "consumivel", "frasco", "8ab8e0", 1, 0.5, pilha=10, consumivel={"sede": 35, "uso": "beber", "devolve": "frasco_vazio", "efeitos": [{"tipo": "estado", "id": "veneno", "duracao": 6, "chance": 0.15}]}, descricao="Água do rio: mata a sede, mas às vezes faz mal. Ferva para purificar.")
item("agua_purificada", "Água purificada", "consumivel", "frasco", "bfe4ff", 3, 0.5, pilha=10, consumivel={"sede": 50, "temperatura": -8, "uso": "beber", "devolve": "frasco_vazio"}, descricao="Fervida: mata a sede sem risco e refresca.")
item("pao_ferramar", "Pão de Ferramar", "consumivel", "pao", "d0a050", 8, 0.4, pilha=20, consumivel={"fome": 55, "estamina": 20, "estraga_em": 96}, descricao="Pão firme de viagem: sustenta e dá fôlego.")
item("fruta_luminescente", "Fruta luminescente", "consumivel", "fruta", "9ff0d0", 6, 0.2, pilha=20, consumivel={"fome": 15, "sede": 15, "estraga_em": 48, "efeitos": [{"tipo": "luz", "valor": 1.4, "alcance": 8, "duracao": 120}, {"tipo": "atributo", "atributo": "percepcao", "op": "somar", "valor": 3, "duracao": 60}]}, descricao="Quem come brilha por um tempo e enxerga melhor.")
item("pocao_regeneracao", "Poção de regeneração", "consumivel", "frasco", "e05a6a", 25, 0.3, pilha=10, consumivel={"uso": "beber", "devolve": "frasco_vazio", "efeitos": [{"tipo": "vida", "valor": 6, "modo": "periodico", "cada": 2, "vezes": 8}]}, descricao="Fecha as feridas aos poucos.")
item("antidoto_verdelume", "Antídoto de Verdelume", "consumivel", "frasco", "7ad07a", 30, 0.3, pilha=10, consumivel={"uso": "beber", "devolve": "frasco_vazio", "tirar_estado": "veneno", "efeitos": [{"tipo": "imune", "id": "veneno", "duracao": 120}]}, descricao="Tira o veneno e protege dele por um tempo.")
item("elixir_metamorfose", "Elixir de metamorfose", "consumivel", "frasco", "b07ae0", 80, 0.3, pilha=5, consumivel={"uso": "beber", "devolve": "frasco_vazio", "efeitos": [{"tipo": "transformar", "escala": 1.35, "duracao": 60, "atributos": {"forca": 1.3, "resistencia": 1.25, "velocidade": 0.85}, "depois": [{"tipo": "estado", "id": "fraqueza", "duracao": 30}]}]}, descricao="O corpo cresce e fica mais forte por um minuto; depois vem a fraqueza.")
item("sal_conservacao", "Sal de conservação", "recurso", "pedra", "f0f0ea", 4, 0.2, pilha=20, descricao="No inventário, conserve uma comida: ela dura três vezes mais.")
item("sopa", "Sopa", "consumivel", "frasco", "c0803a", 10, 0.6, pilha=5, consumivel={"fome": 50, "sede": 25, "temperatura": 15, "estraga_em": 24}, descricao="Quente: alimenta, mata a sede e esquenta no frio.")
item("veneno_lamina", "Veneno de lâmina", "consumivel", "frasco", "5a8a3a", 20, 0.2, pilha=10, consumivel={"untar": {"estado": "veneno", "golpes": 5}, "devolve": "frasco_vazio"}, descricao="Unte a arma: os próximos cinco golpes envenenam.")
item("frasco_cura", "Frasco de cura", "consumivel", "frasco", "ff8aa0", 35, 0.3, pilha=5, consumivel={"uso": "arremessar", "arremessavel": True, "raio": 3.0, "vida": 30}, descricao="Jogue: quebra e cura todo mundo perto de onde cair.")
# livros de receitas (ITENS 06: receita aprendida por livro)
item("caderno_ferramar", "Caderno de receitas de Ferramar", "livro", "livro", "b08a4a", 40, 0.3, ensina_receitas=["pao_ferramar"], descricao="Ensina a assar o pão de Ferramar.")
item("manual_armeiro", "Manual do armeiro", "livro", "livro", "6a6e76", 60, 0.5, ensina_receitas=["virotes"], descricao="Ensina a fazer virotes.")
# famílias de armas (ITENS 03): uma de cada, mais munição e arremessáveis
item("adaga_ferro", "Adaga de ferro", "arma", "adaga", "b8bcc4", 22, 0.6, slot="arma", familia="adaga", critico=0.08, ataque={"dano": 8, "alcance": 1.2, "tipo": "corte", "velocidade": 1.3})
item("lanca_ferro", "Lança de ferro", "arma", "lanca", "b8bcc4", 35, 2.5, slot="arma", familia="lanca", maos="duas", ataque={"dano": 12, "alcance": 2.4, "tipo": "perfura", "velocidade": 0.95})
item("martelo_guerra", "Martelo de guerra", "arma", "martelo", "8d8a84", 48, 5.0, slot="arma", familia="martelo", maos="duas", ataque={"dano": 18, "alcance": 1.7, "tipo": "impacto", "velocidade": 0.75, "estrutural": 2.0})
item("foice", "Foice", "arma", "foice", "9a9ea6", 30, 3.0, slot="arma", familia="foice", maos="duas", ferramenta="foice", ataque={"dano": 12, "alcance": 2.0, "tipo": "corte", "velocidade": 0.9})
item("chicote", "Chicote", "arma", "chicote", "6a4026", 18, 0.8, slot="arma", familia="chicote", ataque={"dano": 6, "alcance": 3.2, "tipo": "corte", "velocidade": 1.1})
item("garras_ferro", "Garras de ferro", "arma", "garras", "7a7e86", 28, 0.8, slot="arma", familia="garras", critico=0.1, ataque={"dano": 7, "alcance": 1.1, "tipo": "corte", "velocidade": 1.4})
item("arco_caca", "Arco de caça", "arma", "arco", "8a6440", 30, 1.2, slot="arma", familia="arco", maos="duas", municao="flecha", ataque={"dano": 12, "alcance": 1.2, "tipo": "perfura", "velocidade": 1.0})
item("besta", "Besta", "arma", "besta", "6a4a2a", 60, 3.5, slot="arma", familia="besta", maos="duas", municao="virote", perfura_alvos=2, ataque={"dano": 20, "alcance": 1.2, "tipo": "perfura", "velocidade": 1.0})
item("flecha", "Flecha", "municao", "flecha", "8a6a46", 1, 0.05, pilha=50)
item("virote", "Virote", "municao", "virote", "5a4632", 2, 0.08, pilha=50)
item("faca_arremesso", "Faca de arremesso", "arma", "faca", "b8bcc4", 6, 0.2, slot="arma", familia="arremesso", pilha=10, ataque={"dano": 7, "alcance": 1.0, "tipo": "perfura", "velocidade": 1.3})
item("machadinha", "Machadinha", "arma", "machadinha", "8d8a84", 10, 0.7, slot="arma", familia="arremesso", pilha=5, ataque={"dano": 10, "alcance": 1.2, "tipo": "corte", "velocidade": 1.0})
item("escudo_madeira", "Escudo de madeira", "armadura", "escudo", "8a6440", 20, 3.0, slot="mao_esquerda", familia="escudo", atributos={"defesa": 3}, material="madeira")
# (roupa de couro e capuz: viraram peças do conjunto de couro, lá embaixo)
# os 20 exemplos do documento (I-14)
item("espada_orbital", "Espada orbital", "arma", "espada", "ff8a3a", 300, 2.0, slot="arma", raridade="rara", poder_carregado="corte_espacial", recarga_poder=6, cor_trilha="ffb070", ataque={"dano": 16, "alcance": 1.8, "tipo": "corte", "velocidade": 1.0},
     poder={"magia": "espadas_do_sentinela", "quando": "usar", "recarga": 20}, descricao="Invoca lâminas que atacam inimigos próximos.")
item("machado_ferramar", "Machado de Ferramar", "arma", "machado", "6a6e76", 220, 3.0, slot="arma", raridade="rara", perfura_armadura=0.5, ferramenta="machado",
     ataque={"dano": 18, "alcance": 1.7, "tipo": "corte", "velocidade": 0.85, "quebra_guarda": True}, descricao="Corta madeira e rompe armaduras.")
item("arco_eco", "Arco do Eco", "arma", "arco", "8a6440", 240, 1.5, slot="arma", raridade="rara", familia="arco", maos="duas", municao="flecha", retorna=True, ataque={"dano": 9, "alcance": 1.4, "tipo": "impacto", "velocidade": 1.0},
     poder={"magia": "pulso_arcano", "quando": "usar", "recarga": 4}, descricao="Projéteis retornam ao dono (o retorno entra com o editor de ataques à distância).")
item("cajado_vital", "Cajado vital", "arma", "cajado", "6ab06a", 260, 2.0, slot="arma", raridade="rara", ataque={"dano": 7, "alcance": 1.9, "tipo": "impacto", "velocidade": 1.0},
     poder={"magia": "toque_restaurador", "quando": "usar", "recarga": 8}, descricao="Alterna cura e dano.")
item("escudo_horizonte", "Escudo do Horizonte", "armadura", "escudo", "d9a441", 280, 4.0, slot="mao_esquerda", raridade="rara", familia="escudo", atributos={"defesa": 6},
     poder={"magia": "reflexo_radiante", "quando": "usar", "recarga": 25}, descricao="Reflete magias elegíveis.")
item("martelo_tectonico", "Martelo tectônico", "arma", "martelo", "6f6a62", 320, 5.0, slot="arma", raridade="rara", ataque={"dano": 20, "alcance": 1.7, "tipo": "impacto", "velocidade": 0.75, "estrutural": 3.0},
     poder={"magia": "terremoto_local", "quando": "usar", "recarga": 30}, descricao="Gera impacto e dano estrutural.")
item("adaga_ocular", "Adaga ocular", "arma", "adaga", "9a6cff", 300, 0.8, slot="arma", raridade="rara", ataque={"dano": 9, "alcance": 1.2, "tipo": "corte", "velocidade": 1.35},
     poder={"magia": "teleporte_ocular", "quando": "usar", "recarga": 12}, descricao="Teleporta ao alvo visado válido.")
item("lanca_estelar", "Lança estelar", "arma", "lanca", "c8ecff", 300, 2.5, slot="arma", raridade="rara", perfura_alvos=4, ataque={"dano": 13, "alcance": 2.4, "tipo": "perfura", "velocidade": 0.95, "perfura": True},
     descricao="Penetra múltiplos alvos.")
item("manto_ancestral", "Manto ancestral", "armadura", "manto", "4a3a6a", 200, 1.5, slot="capa", raridade="rara", atributos={"percepcao": 4}, material="tecido",
     cor2="b89ad8", durabilidade=140, clima={"frio": 0.15}, descricao="Revela espíritos.")
item("botas_gravitacionais", "Botas gravitacionais", "armadura", "botas", "5a5e66", 200, 1.5, slot="pes", raridade="rara", atributos={"agilidade": 2}, queda_leve=True,
     material="ferro", durabilidade=220, defesas={"impacto": 6}, descricao="Alteram a queda (sem dano de queda).")
item("armadura_dragao", "Armadura do Dragão", "armadura", "armadura", "9a3a2a", 600, 8.0, slot="corpo", raridade="lendaria", atributos={"defesa": 8, "resistencia": 3},
     material="escama", cor2="e0b860", conjunto="dragao", durabilidade=420, encaixes=2, defesas={"fogo": 25, "corte": 22, "perfura": 18, "impacto": 12}, absorcao=1.0, impacto=10,
     ruido=2.0, descricao="Concede a Marca de força (Marca do Dragão) enquanto o conjunto do Dragão está completo.")
item("anel_cronologico", "Anel cronológico", "acessorio", "anel", "d9b860", 260, 0.1, slot="anel", raridade="rara", recarga_mult=0.8, cor2="d9b860", descricao="Reduz recarga (as magias recarregam 20% mais rápido).")
item("pao_rustico", "Pão rústico", "consumivel", "pao", "c8963a", 4, 0.3, pilha=20, consumivel={"fome": 40, "estraga_em": 72}, descricao="Recupera fome.")
item("elixir_lua", "Elixir da Lua", "consumivel", "frasco", "7fb2e0", 30, 0.3, pilha=10, consumivel={"efeitos": [{"tipo": "energia", "valor": 50, "modo": "gradual", "duracao": 20}], "devolve": "frasco_vazio"}, descricao="Restaura mana aos poucos.")
item("nectar_eco", "Néctar do Eco", "consumivel", "frasco", "e8d06a", 40, 0.3, pilha=10, consumivel={"fome": 5, "uso": "beber", "efeitos": [{"tipo": "atributo", "atributo": "percepcao", "op": "somar", "valor": 6, "duracao": 60, "depois": [{"tipo": "atributo", "atributo": "dominio", "op": "multiplicar", "valor": 0.8, "duracao": 30}]}], "substancia": {"id": "nectar_eco", "saturacao": 35, "tolerancia": 0.1, "dependencia": 0.06, "intoxica": 100, "abstinencia": {"horas": 36, "atributos": {"percepcao": 0.9}}}, "devolve": "frasco_vazio"}, descricao="Percepção e saciedade fictícias.")
item("antidoto_verde", "Antídoto verde", "consumivel", "frasco", "5ab05a", 20, 0.3, pilha=10, consumivel={"tirar_estado": "veneno", "devolve": "frasco_vazio"}, descricao="Remove venenos.")
item("ovo_cristalino", "Ovo cristalino", "especial", "ovo", "9fd8ff", 500, 1.0, descricao="Choca criatura (com os bichos).")
item("tomo_vortice", "Tomo do Vórtice", "livro", "livro", "4a6aa0", 400, 1.0, ensina="buraco_negro", descricao="Ensina uma função de Espaço.")
item("chave_mutavel", "Chave mutável", "chave", "chave", "d9b860", 120, 0.1, chave="*", descricao="Abre fechaduras compatíveis.")
item("bolsa_dimensional", "Bolsa dimensional", "acessorio", "bolsa", "6a4a9a", 350, 0.5, slot="cinto", armazenamento=20, descricao="Amplia o armazenamento.")

# ---- ITENS 04: armaduras e acessórios ----
# o resto do conjunto da Armadura do Dragão (a Marca vem com o conjunto completo)
DRAGAO = dict(material="escama", cor2="e0b860", conjunto="dragao", raridade="lendaria", ruido=1.0)
item("elmo_dragao", "Elmo do Dragão", "armadura", "elmo", "9a3a2a", 300, 3.0, slot="cabeca", atributos={"defesa": 4}, detalhe="chifres", durabilidade=300, encaixes=1,
     defesas={"fogo": 15, "corte": 12, "perfura": 10, "impacto": 6}, descricao="Peça do conjunto do Dragão.", **DRAGAO)
item("manoplas_dragao", "Manoplas do Dragão", "armadura", "luvas", "9a3a2a", 220, 2.0, slot="maos", atributos={"defesa": 2, "forca": 1}, durabilidade=250,
     defesas={"fogo": 8, "corte": 6, "perfura": 5}, descricao="Peça do conjunto do Dragão.", **DRAGAO)
item("grevas_dragao", "Grevas do Dragão", "armadura", "calca", "9a3a2a", 260, 4.0, slot="pernas", atributos={"defesa": 3}, durabilidade=300,
     defesas={"fogo": 12, "corte": 10, "perfura": 8, "impacto": 5}, descricao="Peça do conjunto do Dragão.", **DRAGAO)
item("botas_dragao", "Botas do Dragão", "armadura", "botas", "9a3a2a", 200, 2.5, slot="pes", atributos={"defesa": 2}, durabilidade=250,
     defesas={"fogo": 8, "impacto": 5}, descricao="Peça do conjunto do Dragão.", **DRAGAO)
# os outros dois exemplos funcionais do documento de itens (04)
item("manto_vazio", "Manto do Vazio", "armadura", "manto", "2a2244", 380, 1.2, slot="capa", raridade="rara", material="tecido", cor2="9a7aff", durabilidade=160,
     defesas={"espaco": 40}, poder={"magia": "atravessar_barreiras", "quando": "usar", "recarga": 30},
     descricao="Reduz dano espacial e permite atravessar barreiras elegíveis por tempo limitado.")
item("botas_cronavia", "Botas de Cronávia", "armadura", "botas", "3a5a8a", 340, 1.6, slot="pes", raridade="rara", material="couro", visual="botas", cor2="a0d8ff",
     durabilidade=180, atributos={"agilidade": 1}, defesas={"tempo": 15}, especiais=["imagem_residual"],
     descricao="Deixam uma imagem residual ao esquivar: ela leva o próximo golpe.")

# conjuntos de exemplo por material, em todos os lugares do corpo
FATOR = {"cabeca": 0.5, "ombros": 0.35, "corpo": 1.0, "maos": 0.3, "cinto": 0.2, "pernas": 0.6, "pes": 0.3, "capa": 0.25, "mao_esquerda": 0.7}
MAT = {
    "tecido": {"cor": "b8a888", "defesa": 1.0, "def": {"corte": 6, "impacto": 3, "perfura": 3, "gelo": 6}, "peso": 0.8, "ruido": -1.0, "dur": 60,
               "clima": {"frio": 0.12, "calor": 0.04}, "valor": 8, "estacao": "trabalhar", "insumo": "tecido"},
    "couro": {"cor": "7a5232", "defesa": 2.5, "def": {"corte": 10, "impacto": 8, "perfura": 8, "raio": 4, "fogo": 3}, "peso": 2.0, "ruido": 0.5, "dur": 110,
              "clima": {"frio": 0.1}, "valor": 18, "estacao": "trabalhar", "insumo": "couro"},
    "ferro": {"cor": "8d9098", "defesa": 5.0, "def": {"corte": 20, "impacto": 12, "perfura": 16, "raio": -12, "gelo": -4}, "peso": 5.0, "ruido": 3.0, "dur": 200,
              "clima": {"calor": -0.08}, "valor": 45, "estacao": "fabricar", "insumo": "lingote_ferro", "encaixes": 1},
}
PECAS_MAT = {
    "tecido": [("capuz_tecido", "Capuz de tecido", "cabeca", "capuz"), ("mantelete_tecido", "Mantelete de tecido", "ombros", "pano"),
               ("tunica_tecido", "Túnica de tecido", "corpo", "armadura"), ("luvas_tecido", "Luvas de tecido", "maos", "luvas"),
               ("faixa_tecido", "Faixa de tecido", "cinto", "cinto"), ("calcas_tecido", "Calças de tecido", "pernas", "calca"),
               ("sapatos_tecido", "Sapatos de tecido", "pes", "botas"), ("capa_tecido", "Capa de tecido", "capa", "manto")],
    "couro": [("capuz", "Capuz de couro", "cabeca", "capuz"), ("ombreiras_couro", "Ombreiras de couro", "ombros", "ombreira"),
              ("roupa_couro", "Roupa de couro", "corpo", "armadura"), ("bracadeiras_couro", "Braçadeiras de couro", "maos", "luvas"),
              ("cinto_couro", "Cinto de couro", "cinto", "cinto"), ("calcas_couro", "Calças de couro", "pernas", "calca"),
              ("botas_couro", "Botas de couro", "pes", "botas"), ("capa_couro", "Capa de couro", "capa", "manto")],
    "ferro": [("elmo_ferro", "Elmo de ferro", "cabeca", "elmo"), ("ombreiras_ferro", "Ombreiras de ferro", "ombros", "ombreira"),
              ("peitoral_ferro", "Peitoral de ferro", "corpo", "armadura"), ("manoplas_ferro", "Manoplas de ferro", "maos", "luvas"),
              ("cinturao_ferro", "Cinturão de ferro", "cinto", "cinto"), ("grevas_ferro", "Grevas de ferro", "pernas", "calca"),
              ("botas_ferro", "Botas de ferro", "pes", "botas"), ("escudo_ferro", "Escudo de ferro", "mao_esquerda", "escudo")],
}
REC_ARMADURA = []
for mat, pecas in PECAS_MAT.items():
    m = MAT[mat]
    for (iid, nome, slot, forma) in pecas:
        f = FATOR[slot]
        defesas = {k: round(v * f) for k, v in m["def"].items() if round(v * f) != 0}
        kw = dict(slot=slot, material=mat, atributos={"defesa": round(m["defesa"] * f, 1)}, defesas=defesas,
                  durabilidade=round(m["dur"] * (0.6 + 0.4 * f)), ruido=round(m["ruido"] * f, 1),
                  clima={k: round(v * f, 2) for k, v in m["clima"].items()}, descricao="Peça do conjunto de %s." % mat)
        if m.get("encaixes") and slot in ("corpo", "cabeca", "mao_esquerda"):
            kw["encaixes"] = m["encaixes"]
        if slot == "mao_esquerda":
            kw["impacto"] = 15
            kw["cor2"] = "6a5a4a"
        if iid == "capuz":
            kw["atributos"]["percepcao"] = 1
        item(iid, nome, "armadura", forma, m["cor"], round(m["valor"] * (0.5 + f)), round(m["peso"] * f + 0.2, 1), **kw)
        qtd = max(1, round(4 * f + 0.4))
        entradas = [{"id": m["insumo"], "qtd": qtd}]
        if mat == "ferro" and slot in ("corpo", "maos", "pes", "mao_esquerda"):
            entradas.append({"id": "couro", "qtd": 1})
        REC_ARMADURA.append({"id": "fazer_" + iid, "nome": ("Forjar " if mat == "ferro" else "Fazer ") + nome[0].lower() + nome[1:],
                             "estacao": m["estacao"], "entradas": entradas, "saida": {"id": iid, "qtd": 1}, "minutos": round(30 + 60 * f)})

item("amuleto_ametista", "Amuleto de ametista", "acessorio", "gema", "8a4ac0", 90, 0.1, slot="amuleto", atributos={"energia_max": 10}, encaixes=1,
     descricao="Um amuleto simples com encaixe para mais uma gema.")

# gemas e runas (encaixes), com as regras de acúmulo
item("rubi", "Rubi", "gema", "gema", "c0303a", 60, 0.05, pilha=10, encaixe={"defesas": {"fogo": 10}, "regra": "somar"}, descricao="Defesa contra fogo; somam.")
item("safira", "Safira", "gema", "gema", "3050c0", 60, 0.05, pilha=10, encaixe={"defesas": {"gelo": 10}, "regra": "somar"}, descricao="Defesa contra gelo; somam.")
item("topazio", "Topázio", "gema", "gema", "e0b030", 60, 0.05, pilha=10, encaixe={"defesas": {"raio": 10}, "regra": "somar"}, descricao="Defesa contra raio; somam.")
item("esmeralda", "Esmeralda", "gema", "gema", "30a060", 80, 0.05, pilha=10, encaixe={"atributos_mult": {"regen_vida": 1.15}, "regra": "multiplicar"},
     descricao="Vida volta 15% mais rápido; multiplicam.")
item("ametista", "Ametista", "gema", "gema", "8a4ac0", 80, 0.05, pilha=10, encaixe={"atributos": {"energia_max": 15}, "regra": "maior"}, descricao="+15 de energia; só a maior vale.")
item("runa_protecao", "Runa de proteção", "runa", "runa", "a0a090", 50, 0.1, pilha=10, encaixe={"atributos": {"defesa": 3}, "regra": "limitar", "limite": 6},
     descricao="+3 de defesa; somam até 6.")
item("runa_firmeza", "Runa de firmeza", "runa", "runa", "8a7a6a", 50, 0.1, pilha=10, encaixe={"impacto": 25, "regra": "nao_acumular"}, descricao="25% menos empurrão; não acumula.")
item("runa_vento", "Runa do vento", "runa", "runa", "a8d0c8", 50, 0.1, pilha=10, encaixe={"atributos": {"velocidade": 2}, "regra": "substituir"},
     descricao="+2 de velocidade; a última encaixada substitui as outras.")

CONJUNTOS = [
    {"id": "dragao", "nome": "Conjunto do Dragão", "criterio": {"campo": "conjunto", "valor": "dragao"}, "total": 5,
     "niveis": [{"pecas": 2, "defesas": {"fogo": 10}}, {"pecas": 3, "atributos": {"resistencia": 3}}, {"pecas": 5, "marca": "marca_do_dragao"}]},
    {"id": "conjunto_tecido", "nome": "Conjunto de tecido", "criterio": {"campo": "material", "valor": "tecido"}, "total": 8,
     "niveis": [{"pecas": 4, "atributos": {"agilidade": 2}}, {"pecas": 7, "clima": {"frio": 0.3}}]},
    {"id": "conjunto_couro", "nome": "Conjunto de couro", "criterio": {"campo": "material", "valor": "couro"}, "total": 8,
     "niveis": [{"pecas": 4, "atributos": {"agilidade": 1, "defesa": 2}}, {"pecas": 7, "defesas": {"perfura": 10, "corte": 5}}]},
    {"id": "conjunto_ferro", "nome": "Conjunto de ferro", "criterio": {"campo": "material", "valor": "ferro"}, "total": 8,
     "niveis": [{"pecas": 4, "atributos": {"defesa": 4}}, {"pecas": 7, "defesas": {"corte": 10, "impacto": 10}, "impacto": 20}]},
]

LOOT = [
    {"id": "bau_comum", "nome": "Baú comum", "rolagens": 3, "ouro": [3, 25], "itens": [
        {"id": "pao_rustico", "chance": 0.6, "qtd": [1, 3]}, {"id": "tora", "chance": 0.3, "qtd": [1, 4]}, {"id": "tecido", "chance": 0.3, "qtd": [1, 2]},
        {"id": "antidoto_verde", "chance": 0.15, "qtd": [1, 1]}, {"id": "lingote_ferro", "chance": 0.15, "qtd": [1, 2]}, {"id": "capuz", "chance": 0.08, "qtd": [1, 1]}]},
    {"id": "bau_raro", "nome": "Baú raro", "rolagens": 2, "ouro": [40, 120], "itens": [
        {"id": "elixir_lua", "chance": 0.5, "qtd": [1, 2]}, {"id": "anel_cronologico", "chance": 0.12, "qtd": [1, 1]}, {"id": "adaga_ocular", "chance": 0.08, "qtd": [1, 1]},
        {"id": "tomo_vortice", "chance": 0.05, "qtd": [1, 1]}, {"id": "ouro_pepita", "chance": 0.4, "qtd": [1, 3]},
        {"id": "rubi", "chance": 0.12, "qtd": [1, 1]}, {"id": "safira", "chance": 0.12, "qtd": [1, 1]}, {"id": "runa_protecao", "chance": 0.08, "qtd": [1, 1]}]},
    {"id": "pessoa_comum", "nome": "O que uma pessoa leva", "rolagens": 1, "ouro": [0, 12], "itens": [{"id": "pao_rustico", "chance": 0.4, "qtd": [1, 1]}]},
    # por quem cai (ITENS 06: tabelas com pesos, grupos, garantidos, condições)
    {"id": "bandido", "nome": "Bandido", "rolagens": [1, 2], "ouro": [5, 40], "itens": [
        {"nada": True, "peso": 30},
        {"id": "pao_rustico", "peso": 25, "qtd": [1, 2]}, {"id": "carne_assada", "peso": 15},
        {"id": "antidoto_verde", "peso": 8}, {"id": "ouro_pepita", "peso": 8, "qtd": [1, 2]},
        {"de": {"tipo": "arma", "raridade": "incomum"}, "peso": 6, "grupo": "arma"},
        {"de": {"raridade": "rara"}, "peso": 2, "grupo": "raro"},
        {"tabela": "regiao", "peso": 10}]},
    {"id": "soldado", "nome": "Soldado", "rolagens": 1, "ouro": [8, 30], "garantidos": [{"id": "pao_rustico", "qtd": [1, 1]}], "itens": [
        {"nada": True, "peso": 40}, {"id": "lingote_ferro", "peso": 15}, {"id": "elixir_lua", "peso": 6},
        {"de": {"material": "ferro"}, "peso": 10, "grupo": "peca"}, {"id": "runa_protecao", "peso": 3}]},
    {"id": "guarda", "nome": "Guarda", "rolagens": 1, "ouro": [10, 35], "itens": [
        {"nada": True, "peso": 45}, {"id": "chave_mutavel", "peso": 2, "limite": 1}, {"id": "pao_rustico", "peso": 25},
        {"de": {"material": "couro"}, "peso": 10, "grupo": "peca"}, {"id": "antidoto_verde", "peso": 10}]},
    {"id": "comerciante", "nome": "Comerciante", "rolagens": [2, 3], "ouro": [30, 120], "itens": [
        {"id": "tecido", "peso": 20, "qtd_pesos": {"1": 50, "2": 30, "4": 20}}, {"id": "ouro_pepita", "peso": 15, "qtd": [1, 3]},
        {"de": {"tipo": "gema"}, "peso": 10}, {"id": "nectar_eco", "peso": 8}, {"id": "elixir_lua", "peso": 8},
        {"de": {"raridade": "rara"}, "peso": 3, "grupo": "raro"}]},
    {"id": "viajante", "nome": "Viajante", "rolagens": 1, "ouro": [2, 25], "itens": [
        {"nada": True, "peso": 30}, {"id": "pao_rustico", "peso": 30, "qtd": [1, 3]}, {"id": "leite", "peso": 10},
        {"id": "couro", "peso": 10}, {"tabela": "regiao", "peso": 20}]},
    # do lugar: cada coisa só aparece no bioma certo (condição)
    {"id": "regiao", "nome": "Achados da região", "rolagens": 1, "itens": [
        {"id": "tora", "peso": 10, "qtd": [1, 3], "condicao": {"bioma": ["floresta_temperada", "pinheiros", "floresta_tropical", "mangue"]}},
        {"id": "pena", "peso": 10, "qtd": [1, 4], "condicao": {"bioma": ["campos", "savana", "floresta_temperada", "praia"]}},
        {"id": "topazio", "peso": 4, "condicao": {"bioma": ["deserto", "savana"]}},
        {"id": "ouro_pepita", "peso": 6, "condicao": {"bioma": ["deserto", "montanha", "vulcao"]}},
        {"id": "minerio_ferro", "peso": 10, "qtd": [1, 3], "condicao": {"bioma": ["montanha", "vulcao", "tundra"]}},
        {"id": "ametista", "peso": 3, "condicao": {"bioma": ["montanha", "zona_cristalina"]}},
        {"id": "la", "peso": 10, "qtd": [1, 3], "condicao": {"bioma": ["tundra", "neve"]}},
        {"id": "couro", "peso": 8, "condicao": {"bioma": ["neve", "tundra", "savana"]}},
        {"id": "antidoto_verde", "peso": 6, "condicao": {"bioma": ["pantano", "mangue", "floresta_cogumelos"]}},
        {"id": "elixir_lua", "peso": 3, "condicao": {"noite": True}},
        {"id": "pao_rustico", "peso": 4}]},
    # chefe: o melhor, com garantido e única
    {"id": "chefe", "nome": "Chefe", "rolagens": 2, "ouro": [150, 400], "sorte": 1.0,
     "garantidos": [{"de": {"raridade": "rara"}}], "itens": [
        {"de": {"raridade": "epica"}, "peso": 10, "grupo": "topo"}, {"de": {"raridade": "lendaria"}, "peso": 3, "grupo": "topo"},
        {"id": "armadura_dragao", "peso": 1, "unico": True, "grupo": "topo"},
        {"de": {"tipo": "gema"}, "peso": 15, "qtd": [1, 2]}, {"id": "elixir_lua", "peso": 15, "qtd": [1, 3]}]},
    # baús de acampamento e de casa
    {"id": "acampamento", "nome": "Caixote do acampamento", "rolagens": [2, 4], "ouro": [10, 80], "itens": [
        {"id": "pao_rustico", "peso": 20, "qtd": [1, 3]}, {"id": "carne_assada", "peso": 12, "qtd": [1, 2]},
        {"id": "ouro_pepita", "peso": 10, "qtd": [1, 3]}, {"id": "lingote_ferro", "peso": 8},
        {"de": {"tipo": "arma"}, "peso": 6, "grupo": "arma"}, {"de": {"raridade": "rara"}, "peso": 2, "grupo": "raro", "limite": 1},
        {"tabela": "regiao", "peso": 8}]},
    {"id": "provisoes", "nome": "Barril de provisões", "rolagens": [1, 3], "itens": [
        {"id": "pao_rustico", "peso": 30, "qtd": [1, 3]}, {"id": "trigo", "peso": 20, "qtd": [2, 5]}, {"id": "leite", "peso": 10},
        {"id": "ovo", "peso": 15, "qtd": [1, 4]}, {"id": "carne_crua", "peso": 15, "qtd": [1, 2]}]},
    {"id": "bau_casa", "nome": "Baú de casa", "rolagens": [1, 3], "ouro": [0, 20], "itens": [
        {"nada": True, "peso": 20}, {"id": "tecido", "peso": 20}, {"id": "pao_rustico", "peso": 25, "qtd": [1, 2]},
        {"de": {"material": "tecido"}, "peso": 8, "grupo": "roupa"}, {"id": "antidoto_verde", "peso": 6}, {"id": "la", "peso": 10}]},
]
REC = [
    {"id": "lingote", "nome": "Fundir ferro", "tipo": "refinar", "estacao": "fabricar", "saidas": [{"id": "ouro_pepita", "qtd": 1, "chance": 0.05}], "entradas": [{"id": "minerio_ferro", "qtd": 2}], "saida": {"id": "lingote_ferro", "qtd": 1}, "minutos": 30},
    {"id": "espada", "nome": "Forjar espada de ferro", "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 3}, {"id": "tora", "qtd": 1}], "saida": {"id": "espada_ferro", "qtd": 1}, "minutos": 90},
    {"id": "machado", "nome": "Forjar machado", "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 2}, {"id": "tora", "qtd": 1}], "saida": {"id": "machado", "qtd": 1}, "minutos": 60},
    {"id": "picareta", "nome": "Forjar picareta", "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 2}, {"id": "tora", "qtd": 1}], "saida": {"id": "picareta", "qtd": 1}, "minutos": 60},
    {"id": "bastao", "nome": "Fazer bastão", "estacao": "trabalhar", "entradas": [{"id": "tora", "qtd": 1}], "saida": {"id": "bastao", "qtd": 1}, "minutos": 20},
    {"id": "pao", "nome": "Assar pão", "estacao": "cozinhar", "entradas": [{"id": "trigo", "qtd": 2}], "saida": {"id": "pao_rustico", "qtd": 2}, "minutos": 30},
    {"id": "fiar", "nome": "Fiar lã em tecido", "estacao": "trabalhar", "entradas": [{"id": "la", "qtd": 2}], "saida": {"id": "tecido", "qtd": 1}, "minutos": 30},
    {"id": "sela", "nome": "Fazer sela", "estacao": "trabalhar", "entradas": [{"id": "couro", "qtd": 4}, {"id": "tora", "qtd": 1}], "saida": {"id": "sela", "qtd": 1}, "minutos": 90},
    {"id": "carne", "nome": "Assar carne", "estacao": "cozinhar", "entradas": [{"id": "carne_crua", "qtd": 1}], "saida": {"id": "carne_assada", "qtd": 1}, "minutos": 15},
    # cozinha (ITENS 05)
    {"id": "purificar", "nome": "Ferver água", "tipo": "refinar", "estacao": "cozinhar", "entradas": [{"id": "agua", "qtd": 1}], "saida": {"id": "agua_purificada", "qtd": 1}, "minutos": 15},
    {"id": "pao_ferramar", "nome": "Assar pão de Ferramar", "aprender": "livro", "estacao": "cozinhar", "entradas": [{"id": "trigo", "qtd": 2}, {"id": "ovo", "qtd": 1}], "saida": {"id": "pao_ferramar", "qtd": 2}, "minutos": 40},
    {"id": "sopa", "nome": "Fazer sopa", "aprender": "experimentar", "estacao": "cozinhar", "entradas": [{"id": "carne_crua", "qtd": 1}, {"id": "trigo", "qtd": 1}, {"id": "agua", "qtd": 1}], "saida": {"id": "sopa", "qtd": 2}, "minutos": 30},
    # armas novas (ITENS 03)
    {"id": "flechas", "nome": "Fazer flechas", "estacao": "trabalhar", "entradas": [{"id": "tora", "qtd": 1}, {"id": "pena", "qtd": 2}], "saida": {"id": "flecha", "qtd": 10}, "minutos": 30},
    {"id": "virotes", "nome": "Fazer virotes", "aprender": "livro", "estacao": "fabricar", "entradas": [{"id": "tora", "qtd": 1}, {"id": "lingote_ferro", "qtd": 1}], "saida": {"id": "virote", "qtd": 10}, "minutos": 40},
    {"id": "adaga", "nome": "Forjar adaga", "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 1}, {"id": "couro", "qtd": 1}], "saida": {"id": "adaga_ferro", "qtd": 1}, "minutos": 45},
    {"id": "lanca", "nome": "Forjar lança", "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 1}, {"id": "tora", "qtd": 2}], "saida": {"id": "lanca_ferro", "qtd": 1}, "minutos": 60},
    {"id": "martelo", "nome": "Forjar martelo de guerra", "dificuldade": 0.15, "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 4}, {"id": "tora", "qtd": 1}], "saida": {"id": "martelo_guerra", "qtd": 1}, "minutos": 120},
    {"id": "foice", "nome": "Forjar foice", "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 2}, {"id": "tora", "qtd": 2}], "saida": {"id": "foice", "qtd": 1}, "minutos": 75},
    {"id": "garras", "nome": "Forjar garras", "aprender": "experimentar", "dificuldade": 0.25, "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 2}, {"id": "couro", "qtd": 1}], "saida": {"id": "garras_ferro", "qtd": 1}, "minutos": 60},
    {"id": "facas", "nome": "Forjar facas de arremesso", "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 1}], "saida": {"id": "faca_arremesso", "qtd": 4}, "minutos": 40},
    {"id": "arco", "nome": "Fazer arco", "estacao": "trabalhar", "entradas": [{"id": "tora", "qtd": 2}, {"id": "couro", "qtd": 1}], "saida": {"id": "arco_caca", "qtd": 1}, "minutos": 60},
    {"id": "besta", "nome": "Fazer besta", "aprender": "npc", "dificuldade": 0.3, "estacao": "trabalhar", "entradas": [{"id": "tora", "qtd": 2}, {"id": "lingote_ferro", "qtd": 2}], "saida": {"id": "besta", "qtd": 1}, "minutos": 120},
    {"id": "chicote", "nome": "Trançar chicote", "estacao": "trabalhar", "entradas": [{"id": "couro", "qtd": 3}], "saida": {"id": "chicote", "qtd": 1}, "minutos": 45},
    {"id": "escudo", "nome": "Fazer escudo de madeira", "estacao": "trabalhar", "entradas": [{"id": "tora", "qtd": 3}, {"id": "couro", "qtd": 1}], "saida": {"id": "escudo_madeira", "qtd": 1}, "minutos": 50},
    {"id": "consertar", "nome": "Desmontar espada (volta ferro)", "tipo": "desmontar", "estacao": "fabricar", "entradas": [{"id": "espada_ferro", "qtd": 1}], "saida": {"id": "lingote_ferro", "qtd": 2}, "minutos": 30},
]
# raridade em todo item (ITENS 06): quem não disse, ganha pelo valor
def raridade_auto(d):
    v = d.get("valor", 0)
    if v <= 12: return "comum"
    if v <= 60: return "incomum"
    if v <= 280: return "rara"
    return "epica"
for d in I:
    d.setdefault("raridade", raridade_auto(d))
# armas gastam (ITENS 03): durabilidade pelo valor; arremessável e munição não
for d in I:
    if d["tipo"] == "arma" and d.get("familia") != "arremesso":
        d.setdefault("durabilidade", 120 if d["valor"] < 50 else (200 if d["valor"] < 250 else 320))
# relíquias: uma só no mundo
for d in I:
    if d["id"] in ("armadura_dragao", "tomo_vortice", "ovo_cristalino"):
        d["unico"] = True

def salvar(tipo, lista):
    pasta = os.path.join(raiz, "dados", tipo)
    os.makedirs(pasta, exist_ok=True)
    with open(os.path.join(pasta, "base.json"), "w", encoding="utf-8") as f:
        json.dump({"lista": lista}, f, ensure_ascii=False, indent=1)
salvar("itens", I)
salvar("loot", LOOT)
salvar("receitas", REC + REC_ARMADURA)
salvar("conjuntos", CONJUNTOS)
print(len(I), "itens,", len(LOOT), "tabelas,", len(REC) + len(REC_ARMADURA), "receitas,", len(CONJUNTOS), "conjuntos")
