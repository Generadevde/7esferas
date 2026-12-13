"""Gera dados/lojas (modelos de loja) e dados/servicos (base).

Os modelos são os da seção 17 do documento de itens (ferreiro, armeiro,
alfaiate, alquimista, taverna, mercado, mercearia, estábulo, vendedor de
animais, livreiro, joalheiro, mercador arcano e vendedor ambulante). Os
serviços são os iniciais da seção 19 que já têm sistema por trás
(descansar, curar, treinar, aprender função, contratar guarda, viajar,
treinar montaria) e a compra de bichos. Tudo editável no editor de itens.
"""
import json, os, sys
raiz = sys.argv[1]

def loja(id, nome, profs, estoque, caixa, horario=(7, 19), compra=(), revenda=0.45, servicos=()):
    return {"id": id, "nome": nome, "profissoes": list(profs), "estoque": [list(e) for e in estoque], "caixa": caixa,
            "horario": list(horario), "compra": list(compra), "revenda": revenda, "servicos": list(servicos)}

L = [
    loja("ferreiro", "Ferraria", ["ferreiro"], [["machado", 1], ["picareta", 1], ["espada_ferro", 1], ["lingote_ferro", 5], ["bastao", 2],
         ["elmo_ferro", 1], ["peitoral_ferro", 1], ["escudo_ferro", 1]], 220, compra=["recurso", "arma", "ferramenta", "armadura"], servicos=["consertar", "ensinar_receita"]),
    loja("armeiro", "Armeiro", [], [["espada_ferro", 2], ["adaga_ferro", 2], ["lanca_ferro", 1], ["martelo_guerra", 1], ["arco_caca", 1], ["besta", 1],
        ["flecha", 40], ["virote", 20], ["faca_arremesso", 10], ["escudo_madeira", 1], ["chicote", 1], ["garras_ferro", 1], ["roupa_couro", 2], ["capuz", 2], ["bastao", 2], ["elmo_ferro", 1], ["peitoral_ferro", 1],
         ["grevas_ferro", 1], ["manoplas_ferro", 1], ["botas_ferro", 1], ["ombreiras_ferro", 1], ["escudo_ferro", 1]], 260, compra=["arma", "armadura"],
         servicos=["consertar"]),
    loja("alfaiate", "Alfaiate", ["artesao"], [["tecido", 5], ["roupa_couro", 1], ["capuz", 2], ["couro", 3], ["bastao", 2], ["tunica_tecido", 2],
         ["calcas_tecido", 2], ["capa_tecido", 1], ["capuz_tecido", 1], ["calcas_couro", 1], ["botas_couro", 1], ["capa_couro", 1]], 120,
         compra=["recurso", "armadura", "roupa"], servicos=["consertar"]),
    loja("alquimista", "Alquimista", [], [["antidoto_verde", 4], ["elixir_lua", 3], ["nectar_eco", 1], ["pocao_regeneracao", 3], ["antidoto_verdelume", 2],
        ["elixir_metamorfose", 1], ["frasco_cura", 2], ["veneno_lamina", 2], ["frasco_vazio", 6]], 200, compra=["consumivel"]),
    loja("taverna", "Taverna", ["taverneiro"], [["pao_rustico", 10], ["carne_assada", 6], ["leite", 4], ["elixir_lua", 1], ["sopa", 6], ["agua_purificada", 8],
        ["pao_ferramar", 4]], 140,
         horario=(8, 23), compra=["consumivel"], servicos=["descansar", "ensinar_receita"]),
    loja("mercado", "Mercado", ["comerciante"], [["tecido", 5], ["couro", 4], ["antidoto_verde", 3], ["capuz", 1], ["roupa_couro", 1], ["pao_rustico", 5],
         ["trigo", 8], ["sela", 1], ["sal_conservacao", 4], ["frasco_vazio", 4], ["fruta_luminescente", 2]], 300, servicos=["viajar"]),
    loja("mercearia", "Mercearia", ["lavrador"], [["trigo", 10], ["carne_crua", 3], ["palha", 6], ["ovo", 6], ["leite", 3]], 60,
         horario=(6, 18), compra=["consumivel", "recurso"]),
    loja("estabulo", "Estábulo", [], [["sela", 2], ["palha", 10], ["trigo", 10]], 150, compra=["recurso"], servicos=["treinar_montaria"]),
    loja("vendedor_animais", "Vendedor de animais", [], [["trigo", 6], ["palha", 6]], 120, compra=["recurso"],
         servicos=["comprar_galinha", "comprar_ovelha", "comprar_cao", "comprar_cavalo"]),
    loja("livreiro", "Livreiro", [], [["tomo_vortice", 1], ["caderno_ferramar", 1], ["manual_armeiro", 1]], 200, compra=["livro"]),
    loja("joalheiro", "Joalheiro", [], [["anel_cronologico", 1], ["ouro_pepita", 3], ["rubi", 2], ["safira", 2], ["topazio", 2], ["esmeralda", 1],
         ["ametista", 1], ["runa_protecao", 2], ["runa_firmeza", 1], ["runa_vento", 1]], 400, compra=["acessorio", "recurso", "gema", "runa"]),
    loja("mercador_arcano", "Mercador arcano", [], [["elixir_lua", 3], ["cajado_vital", 1], ["tomo_vortice", 1]], 400, compra=["consumivel", "livro"],
         servicos=["aprender_magia"]),
    loja("ambulante", "Vendedor ambulante", [], [["pao_rustico", 3], ["antidoto_verde", 2], ["tecido", 2], ["couro", 2]], 80, horario=(0, 24)),
]
# itens únicos (raros e lendários) não voltam sozinhos ao estoque: a regra está no código (raridade).

def serv(id, nome, preco, acao, prestadores=(), descricao="", **kw):
    d = {"id": id, "nome": nome, "preco": preco, "acao": acao, "prestadores": list(prestadores), "descricao": descricao}
    d.update(kw)
    return d

S = [
    serv("descansar", "Pernoitar", 8, "descansar", [], "Dorme até de manhã: vida e estamina cheias, fome mais alta."),
    serv("curar", "Ser curado", 12, "curar", ["sacerdote"], "Vida cheia e tira venenos e males."),
    serv("treinar", "Treinar com quem sabe", 15, "treinar", ["guarda", "soldado"], "Uma hora de treino: força e agilidade sobem com o tempo.", minutos=60),
    serv("aprender_magia", "Aprender uma função", 60, "ensinar", ["sacerdote", "aventureiro"],
         "Aprende uma função que o mestre sabe, da sua esfera. Cobra só se der para aprender; preço sobe com o poder."),
    serv("contratar_guarda", "Contratar como escolta", 20, "contratar", ["guarda", "soldado", "aventureiro"],
         "Vai com você por um dia (conta como companheiro).", dias=1),
    serv("viajar", "Viajar com caravana", 10, "viajar", [], "Leva até um povoado conhecido; o preço e o tempo crescem com a distância."),
    serv("ensinar_receita", "Aprender uma receita", 30, "ensinar_receita", ["ferreiro", "artesao", "taverneiro"],
         "Ensina uma receita que ele sabe e você não (do ofício dele)."),
    serv("consertar", "Consertar o equipamento", 3, "consertar", ["ferreiro"],
         "Deixa como novo tudo o que você veste e carrega gasto. O preço cresce com o estrago e o valor das peças."),
    serv("treinar_montaria", "Treinar seu bicho", 20, "treinar_bicho", [], "Seu bicho que está com você fica mais rápido e resistente (até 5 vezes)."),
    serv("comprar_galinha", "Comprar galinha", 12, "dar_bicho", [], "Já domesticada.", especie="galinha"),
    serv("comprar_ovelha", "Comprar ovelha", 30, "dar_bicho", [], "Já domesticada.", especie="ovelha"),
    serv("comprar_cao", "Comprar cão", 45, "dar_bicho", [], "Já domesticado; guarda você.", especie="cao"),
    serv("comprar_cavalo", "Comprar cavalo", 160, "dar_bicho", [], "Já domesticado; precisa de sela para montar.", especie="cavalo"),
    serv("trocar_moedas", "Trocar moedas", 0, "trocar_moedas", ["comerciante", "taverneiro"],
         "Troca ouro pela moeda do reino (ou o contrário), com a taxa da moeda. Só onde o reino tem moeda própria."),
]

for pasta, lista in [("lojas", L), ("servicos", S)]:
    os.makedirs(os.path.join(raiz, "dados", pasta), exist_ok=True)
    with open(os.path.join(raiz, "dados", pasta, "base.json"), "w", encoding="utf-8") as f:
        json.dump({"lista": lista}, f, ensure_ascii=False, indent="\t")
print(len(L), "lojas,", len(S), "serviços")
