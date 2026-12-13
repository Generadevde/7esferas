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
item("carne_crua", "Carne crua", "consumivel", "carne", "a8443a", 3, 0.5, pilha=20, consumivel={"fome": 15})
item("carne_assada", "Carne assada", "consumivel", "carne", "7a3a1c", 8, 0.5, pilha=20, consumivel={"fome": 45, "vida": 10})
item("trigo", "Trigo", "recurso", "feixe", "d8b860", 1, 0.5, pilha=50)
item("ouro_pepita", "Pepita de ouro", "recurso", "pedra", "e2c27a", 25, 0.3, pilha=50)
# o que vem dos bichos (I-10: ovos, leite, lã, penas)
item("ovo", "Ovo", "consumivel", "ovo_comum", "efe6d4", 2, 0.1, pilha=20, consumivel={"fome": 10})
item("leite", "Leite", "consumivel", "frasco", "f4f0e6", 3, 0.5, pilha=10, consumivel={"fome": 15, "estamina": 20})
item("la", "Lã", "recurso", "pano", "ece6d6", 4, 0.4, pilha=50)
item("pena", "Pena", "recurso", "pena", "e8e2d4", 1, 0.05, pilha=50)
item("sela", "Sela", "equipamento", "sela", "6a4026", 40, 6.0, slot="sela", descricao="Põe num bicho de montaria domesticado para poder montar.")
# ferramentas e armas simples
item("machado", "Machado", "arma", "machado", "8d8a84", 18, 2.5, slot="arma", ferramenta="machado", ataque={"dano": 11, "alcance": 1.6, "tipo": "corte", "velocidade": 0.9})
item("picareta", "Picareta", "arma", "picareta", "8d8a84", 18, 3.0, slot="arma", ferramenta="picareta", ataque={"dano": 10, "alcance": 1.5, "tipo": "impacto", "velocidade": 0.85})
item("espada_ferro", "Espada de ferro", "arma", "espada", "b8bcc4", 40, 2.0, slot="arma", ataque={"dano": 14, "alcance": 1.8, "tipo": "corte", "velocidade": 1.0})
item("bastao", "Bastão", "arma", "cajado", "6e4c33", 6, 1.5, slot="arma", ataque={"dano": 8, "alcance": 1.9, "tipo": "impacto", "velocidade": 1.1})
item("roupa_couro", "Roupa de couro", "armadura", "armadura", "7a5232", 30, 4.0, slot="corpo", atributos={"defesa": 4, "resistencia": 1})
item("capuz", "Capuz", "armadura", "capuz", "5a4a3a", 10, 0.5, slot="cabeca", atributos={"defesa": 1, "percepcao": 1})
# os 20 exemplos do documento (I-14)
item("espada_orbital", "Espada orbital", "arma", "espada", "ff8a3a", 300, 2.0, slot="arma", raridade="rara", ataque={"dano": 16, "alcance": 1.8, "tipo": "corte", "velocidade": 1.0},
     poder={"magia": "espadas_do_sentinela", "quando": "usar", "recarga": 20}, descricao="Invoca lâminas que atacam inimigos próximos.")
item("machado_ferramar", "Machado de Ferramar", "arma", "machado", "6a6e76", 220, 3.0, slot="arma", raridade="rara", ferramenta="machado",
     ataque={"dano": 18, "alcance": 1.7, "tipo": "corte", "velocidade": 0.85, "quebra_guarda": True}, descricao="Corta madeira e rompe armaduras.")
item("arco_eco", "Arco do Eco", "arma", "arco", "8a6440", 240, 1.5, slot="arma", raridade="rara", ataque={"dano": 9, "alcance": 1.4, "tipo": "impacto", "velocidade": 1.0},
     poder={"magia": "pulso_arcano", "quando": "usar", "recarga": 4}, descricao="Projéteis retornam ao dono (o retorno entra com o editor de ataques à distância).")
item("cajado_vital", "Cajado vital", "arma", "cajado", "6ab06a", 260, 2.0, slot="arma", raridade="rara", ataque={"dano": 7, "alcance": 1.9, "tipo": "impacto", "velocidade": 1.0},
     poder={"magia": "toque_restaurador", "quando": "usar", "recarga": 8}, descricao="Alterna cura e dano.")
item("escudo_horizonte", "Escudo do Horizonte", "armadura", "escudo", "d9a441", 280, 4.0, slot="mao_esquerda", raridade="rara", atributos={"defesa": 6},
     poder={"magia": "reflexo_radiante", "quando": "usar", "recarga": 25}, descricao="Reflete magias elegíveis.")
item("martelo_tectonico", "Martelo tectônico", "arma", "martelo", "6f6a62", 320, 5.0, slot="arma", raridade="rara", ataque={"dano": 20, "alcance": 1.7, "tipo": "impacto", "velocidade": 0.75, "estrutural": 3.0},
     poder={"magia": "terremoto_local", "quando": "usar", "recarga": 30}, descricao="Gera impacto e dano estrutural.")
item("adaga_ocular", "Adaga ocular", "arma", "adaga", "9a6cff", 300, 0.8, slot="arma", raridade="rara", ataque={"dano": 9, "alcance": 1.2, "tipo": "corte", "velocidade": 1.35},
     poder={"magia": "teleporte_ocular", "quando": "usar", "recarga": 12}, descricao="Teleporta ao alvo visado válido.")
item("lanca_estelar", "Lança estelar", "arma", "lanca", "c8ecff", 300, 2.5, slot="arma", raridade="rara", ataque={"dano": 13, "alcance": 2.4, "tipo": "perfura", "velocidade": 0.95, "perfura": True},
     descricao="Penetra múltiplos alvos.")
item("manto_ancestral", "Manto ancestral", "armadura", "manto", "4a3a6a", 200, 1.5, slot="costas", raridade="rara", atributos={"percepcao": 4}, descricao="Revela espíritos.")
item("botas_gravitacionais", "Botas gravitacionais", "armadura", "botas", "5a5e66", 200, 1.5, slot="pes", raridade="rara", atributos={"agilidade": 2}, queda_leve=True, descricao="Alteram a queda (sem dano de queda).")
item("armadura_dragao", "Armadura do Dragão", "armadura", "armadura", "9a3a2a", 600, 8.0, slot="corpo", raridade="lendaria", atributos={"defesa": 8, "resistencia": 3},
     marca="marca_do_dragao", descricao="Concede a Marca de força.")
item("anel_cronologico", "Anel cronológico", "acessorio", "anel", "d9b860", 260, 0.1, slot="acessorio", raridade="rara", recarga_mult=0.8, descricao="Reduz recarga (as magias recarregam 20% mais rápido).")
item("pao_rustico", "Pão rústico", "consumivel", "pao", "c8963a", 4, 0.3, pilha=20, consumivel={"fome": 40}, descricao="Recupera fome.")
item("elixir_lua", "Elixir da Lua", "consumivel", "frasco", "7fb2e0", 30, 0.3, pilha=10, consumivel={"estado": "regenerar", "energia": 30}, descricao="Restaura mana aos poucos.")
item("nectar_eco", "Néctar do Eco", "consumivel", "frasco", "e8d06a", 40, 0.3, pilha=10, consumivel={"estado": "fortalecer", "fome": 10}, descricao="Percepção e saciedade fictícias.")
item("antidoto_verde", "Antídoto verde", "consumivel", "frasco", "5ab05a", 20, 0.3, pilha=10, consumivel={"tirar_estado": "veneno"}, descricao="Remove venenos.")
item("ovo_cristalino", "Ovo cristalino", "especial", "ovo", "9fd8ff", 500, 1.0, descricao="Choca criatura (com os bichos).")
item("tomo_vortice", "Tomo do Vórtice", "livro", "livro", "4a6aa0", 400, 1.0, ensina="buraco_negro", descricao="Ensina uma função de Espaço.")
item("chave_mutavel", "Chave mutável", "chave", "chave", "d9b860", 120, 0.1, chave="*", descricao="Abre fechaduras compatíveis.")
item("bolsa_dimensional", "Bolsa dimensional", "acessorio", "bolsa", "6a4a9a", 350, 0.5, slot="cinto", armazenamento=20, descricao="Amplia o armazenamento.")

LOOT = [
    {"id": "bau_comum", "nome": "Baú comum", "rolagens": 3, "ouro": [3, 25], "itens": [
        {"id": "pao_rustico", "chance": 0.6, "qtd": [1, 3]}, {"id": "tora", "chance": 0.3, "qtd": [1, 4]}, {"id": "tecido", "chance": 0.3, "qtd": [1, 2]},
        {"id": "antidoto_verde", "chance": 0.15, "qtd": [1, 1]}, {"id": "lingote_ferro", "chance": 0.15, "qtd": [1, 2]}, {"id": "capuz", "chance": 0.08, "qtd": [1, 1]}]},
    {"id": "bau_raro", "nome": "Baú raro", "rolagens": 2, "ouro": [40, 120], "itens": [
        {"id": "elixir_lua", "chance": 0.5, "qtd": [1, 2]}, {"id": "anel_cronologico", "chance": 0.12, "qtd": [1, 1]}, {"id": "adaga_ocular", "chance": 0.08, "qtd": [1, 1]},
        {"id": "tomo_vortice", "chance": 0.05, "qtd": [1, 1]}, {"id": "ouro_pepita", "chance": 0.4, "qtd": [1, 3]}]},
    {"id": "pessoa_comum", "nome": "O que uma pessoa leva", "rolagens": 1, "ouro": [0, 12], "itens": [{"id": "pao_rustico", "chance": 0.4, "qtd": [1, 1]}]},
]
REC = [
    {"id": "lingote", "nome": "Fundir ferro", "estacao": "fabricar", "entradas": [{"id": "minerio_ferro", "qtd": 2}], "saida": {"id": "lingote_ferro", "qtd": 1}, "minutos": 30},
    {"id": "espada", "nome": "Forjar espada de ferro", "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 3}, {"id": "tora", "qtd": 1}], "saida": {"id": "espada_ferro", "qtd": 1}, "minutos": 90},
    {"id": "machado", "nome": "Forjar machado", "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 2}, {"id": "tora", "qtd": 1}], "saida": {"id": "machado", "qtd": 1}, "minutos": 60},
    {"id": "picareta", "nome": "Forjar picareta", "estacao": "fabricar", "entradas": [{"id": "lingote_ferro", "qtd": 2}, {"id": "tora", "qtd": 1}], "saida": {"id": "picareta", "qtd": 1}, "minutos": 60},
    {"id": "bastao", "nome": "Fazer bastão", "estacao": "trabalhar", "entradas": [{"id": "tora", "qtd": 1}], "saida": {"id": "bastao", "qtd": 1}, "minutos": 20},
    {"id": "roupa_couro", "nome": "Costurar roupa de couro", "estacao": "trabalhar", "entradas": [{"id": "couro", "qtd": 3}, {"id": "tecido", "qtd": 1}], "saida": {"id": "roupa_couro", "qtd": 1}, "minutos": 60},
    {"id": "pao", "nome": "Assar pão", "estacao": "cozinhar", "entradas": [{"id": "trigo", "qtd": 2}], "saida": {"id": "pao_rustico", "qtd": 2}, "minutos": 30},
    {"id": "fiar", "nome": "Fiar lã em tecido", "estacao": "trabalhar", "entradas": [{"id": "la", "qtd": 2}], "saida": {"id": "tecido", "qtd": 1}, "minutos": 30},
    {"id": "sela", "nome": "Fazer sela", "estacao": "trabalhar", "entradas": [{"id": "couro", "qtd": 4}, {"id": "tora", "qtd": 1}], "saida": {"id": "sela", "qtd": 1}, "minutos": 90},
    {"id": "carne", "nome": "Assar carne", "estacao": "cozinhar", "entradas": [{"id": "carne_crua", "qtd": 1}], "saida": {"id": "carne_assada", "qtd": 1}, "minutos": 15},
    {"id": "consertar", "nome": "Desmontar espada (volta ferro)", "estacao": "fabricar", "entradas": [{"id": "espada_ferro", "qtd": 1}], "saida": {"id": "lingote_ferro", "qtd": 2}, "minutos": 30},
]
def salvar(tipo, lista):
    pasta = os.path.join(raiz, "dados", tipo)
    os.makedirs(pasta, exist_ok=True)
    with open(os.path.join(pasta, "base.json"), "w", encoding="utf-8") as f:
        json.dump({"lista": lista}, f, ensure_ascii=False, indent=1)
salvar("itens", I)
salvar("loot", LOOT)
salvar("receitas", REC)
print(len(I), "itens,", len(LOOT), "tabelas,", len(REC), "receitas")
