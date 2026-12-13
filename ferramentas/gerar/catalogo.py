"""Gera dados/magias/catalogo.json: os poderes do catálogo da especificação
(001–200) que ainda não existiam como magia, montados só com as peças
genéricas do editor (nenhum script exclusivo). Nome e descrição são os do
catálogo; as peças e os números são propostas do Claude, editáveis no editor
de magias. Cada um leva "catalogo": número, situação e nota (o que a peça
genérica ainda não faz). Também escreve docs/CATALOGO.md com a matriz.

uso: python3 ferramentas/gerar/catalogo.py <raiz do projeto>
"""
import json, os, re, sys, glob, unicodedata

raiz = sys.argv[1]


def slug(s):
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "_", s).strip("_")


# ---------------------------------------------------------------- peças
def P(tipo, **k):
    d = {"tipo": tipo}
    d.update(k)
    return d

def condensar(**k): return P("condensar", **{"origem": "mao", "duracao": 0.6, "tamanho": 0.45, **k})
def lancar(**k): return P("lancar", **{"velocidade": 32, "alcance": 60, "dano": 14, **k})
def explodir(**k): return P("explodir", **{"raio": 4, "dano": 22, **k})
def feixe(**k): return P("feixe", **{"origem": "mao", "alcance": 40, "duracao": 1.2, "dano": 24, **k})
def onda(**k): return P("onda", **{"origem": "si", "raio": 8, "dano": 8, **k})
def campo(**k): return P("campo", **{"origem": "mira", "raio": 5, "duracao": 5, "dano": 4, **k})
def barreira(**k): return P("barreira", **{"origem": "si", **k})
def avancar(**k): return P("avancar", **k)
def orbitais(**k): return P("orbitais", **{"origem": "si", **k})
def corrente(**k): return P("corrente", **k)
def efeito(**k): return P("efeito", **{"origem": "si", **k})
def marcar(**k): return P("marcar", **{"origem": "si", **k})
def esperar(**k): return P("esperar", **k)
def tempo(**k): return P("tempo", **{"origem": "si", **k})
def portal(**k): return P("portal", **{"origem": "si", **k})
def trocar(**k): return P("trocar", **k)
def gravidade(**k): return P("gravidade", **{"origem": "mira", **k})
def invocar(**k): return P("invocar", **{"origem": "si", **k})
def anular(**k): return P("anular", **{"origem": "si", **k})
def ambiente(**k): return P("ambiente", **{"origem": "si", **k})


M = {}

## Cor de cada aparência quando a peça não diz a sua: gelo é azul em qualquer
## esfera, fogo é laranja etc. (plasma fica com a cor da esfera).
CORES = {"fogo": ("FF6A2A", "FFD27A"), "gelo": ("8FD8FF", "EFFBFF"), "agua": ("3A9BE0", "BFEFFF"), "natureza": ("5CC46A", "D8FFB0"),
         "metal": ("9AA3AD", "E6EBF0"), "lava": ("E0461A", "FFB050"), "sombra": ("3A2A5A", "9A7ACA"), "vazio": ("1A1030", "8A6CFF"),
         "cosmica": ("6A5ACD", "E0D8FF"), "espiritual": ("9AC8FF", "F0F8FF"), "temporal": ("D8C27A", "FFF4C8"), "eletricidade": ("7AD0FF", "FFFFFF"),
         "cristal": ("A0E8FF", "FFFFFF")}

def m(num, nome, pecas, tipo="funcao", rar="comum", custo=20, recarga=6, sit="aprovado", nota="", escala="area", aprender=None, cargas=1):
    M[num] = {"nome": nome, "pecas": pecas, "tipo": tipo, "raridade": rar, "custo": custo, "recarga": recarga,
              "situacao": sit, "nota": nota, "escala": escala,
              "aprender": aprender or ("meditacao" if rar == "lendaria" else "ensinavel"), "cargas": cargas}


# ================================================================ Energia
E = "energia"
m(6, "Muralha de Luz", [barreira(forma="parede", raio=5, duracao=10, vida=220, segue=False, visual="plasma", origem="mira")], custo=26, recarga=14,
  sit="parcial", nota="a parede bloqueia todos; passagem só de aliados ainda não existe")
m(7, "Flechas Autônomas", [orbitais(quantidade=5, forma="lanca", raio_orbita=1.2, duracao=12, alcance_busca=24, dano=10, velocidade=34, intervalo=0.6, visual="plasma")],
  custo=24, recarga=12, sit="parcial", nota="perseguem o inimigo mais perto; a marcação manual de alvos ainda não existe")
m(11, "Lâmina Fotônica", [marcar(alvo="si", comportamento="reativa", gatilho="ao_causar_dano", magia_gatilho="pulso_arcano", chance=100, recarga_interna=1.2,
  atributo1="forca", op1="multiplicar", valor1=1.15, duracao=30, dreno=2, simbolo="mao", visual="plasma")], tipo="marca", custo=22, recarga=20)
m(14, "Prisma Divisor", [condensar(forma="cristal", tamanho=0.6, duracao=0.7, origem="mao"), feixe(origem="anterior", alcance=30, largura=0.35, duracao=1.0, dano=14, seguir_mira=False, angulo=-18),
  feixe(quando="junto", origem="anterior", alcance=30, largura=0.35, duracao=1.0, dano=14, seguir_mira=False),
  feixe(quando="junto", origem="anterior", alcance=30, largura=0.35, duracao=1.0, dano=14, seguir_mira=False, angulo=18)], custo=28, recarga=9)
m(16, "Farol Vivo", [orbitais(quantidade=1, forma="esfera", raio_orbita=1.0, duracao=60, alcance_busca=10, dano=0, velocidade=10, intervalo=2.0, visual="plasma", brilho=2.4)],
  custo=12, recarga=30, sit="parcial", nota="a luz acompanha; revelar ocultos depende de um sistema de furtividade que ainda não existe")
m(17, "Corte de Sombra", [lancar(visual="sombra", velocidade=40, dano=16, tamanho=0.6, estado="fraqueza"),
  explodir(quando="ao_acertar", condicao="alvo_com_estado", condicao_estado="fraqueza", raio=2.5, dano=30, visual="sombra")], custo=20, recarga=5)
m(18, "Trovão Ascendente", [esperar(segundos=0.6, runas=True, raio_runas=1.2, origem="mira"), feixe(origem="chao", alcance=30, largura=1.2, duracao=0.5, dano=36, visual="eletricidade", seguir_mira=False, estado="atordoar"),
  corrente(saltos=3, alcance_salto=10, dano=18, queda=25, visual="eletricidade")], custo=30, recarga=10,
  sit="parcial", nota="o pilar sai do chão na mira e salta para os vizinhos; vários pilares de uma vez pedem marcação de alvos")
m(19, "Manto de Fótons", [efeito(alvo="si", estado="pressa", duracao=8, atributo="defesa", op="multiplicar", valor=1.4, visual="plasma"),
  ambiente(tinta=0.25, escurecer=0.1, duracao=8)], custo=18, recarga=20, sit="parcial", nota="ainda não há visibilidade reduzida para a IA")
m(20, "Rede Voltaica", [campo(raio=6, duracao=8, intervalo=0.4, dano=6, estado="lentidao", visual="eletricidade", cupula=False)], custo=26, recarga=14,
  sit="parcial", nota="área com descarga; as quatro linhas entre nós ainda são um campo único")
m(21, "Selo Luminoso", [barreira(origem="si", forma="cupula", raio=1.6, duracao=15, vida=90, segue=True, visual="plasma"),
  explodir(quando="depois", origem="si", raio=5, dano=28, empurrao=10, visual="plasma")], custo=24, recarga=16,
  sit="parcial", nota="protege quem lança; marcar um aliado pede alvo aliado na barreira")
m(22, "Orbe de Vigília", [orbitais(origem="mira", quantidade=1, forma="esfera", raio_orbita=0.3, duracao=20, alcance_busca=16, dano=9, velocidade=30, intervalo=1.2, visual="plasma")],
  custo=22, recarga=18)
m(23, "Chicote de Plasma", [feixe(alcance=10, largura=0.3, duracao=0.6, dano=14, empurrao=-14, visual="plasma", seguir_mira=True)], custo=14, recarga=4)
m(26, "Maré de Escuridão", [onda(raio=16, velocidade=14, dano=6, empurrao=3, altura=0.5, estado="fraqueza", visual="sombra"), ambiente(tinta=0.35, escurecer=0.35, duracao=12)],
  custo=24, recarga=14)
m(27, "Fusão de Núcleos", [condensar(tamanho=0.35, duracao=0.4), condensar(quando="junto", origem="mao", tamanho=0.35, duracao=0.4),
  condensar(tamanho=0.9, duracao=0.5, origem="anterior"), lancar(tamanho=0.9, dano=26, velocidade=26), explodir(raio=5.5, dano=40, empurrao=12, cratera=1.0)],
  custo=32, recarga=9)
m(29, "Constelação Guardiã", [orbitais(quantidade=7, forma="cristal", raio_orbita=1.8, duracao=18, alcance_busca=6, dano=6, velocidade=26, intervalo=0.9, visual="cosmica"),
  barreira(quando="junto", forma="cupula", raio=1.9, duracao=18, vida=70, segue=True, absorve=30, visual="cosmica")], custo=30, recarga=22,
  sit="parcial", nota="interceptar ataques usa a barreira; as estrelas atacam quem chega perto")
m(30, "Coroa do Alvorecer", [condensar(origem="si", forma="anel", tamanho=1.4, duracao=1.2, circulo=True, brilho=2.4, cor="FFC94A", cor2="FFF3C0"),
  onda(origem="si", raio=9, velocidade=8, dano=0, empurrao=0, altura=0.4, visual="plasma", brilho=1.8, cor="FFC94A", cor2="FFF3C0"),
  onda(origem="si", raio=14, velocidade=10, dano=0, empurrao=0, altura=0.3, visual="plasma", brilho=1.4, cor="FF9A4A", cor2="FFF3C0"), ambiente(tinta=0.35, escurecer=0.0, duracao=6)],
  custo=10, recarga=10, rar="rara")

# ================================================================ Matéria
m(33, "Lanças de Gelo", [esperar(origem="mira", segundos=0.7, runas=True, raio_runas=1.4), explodir(origem="chao", raio=2.2, dano=30, empurrao=4, levantar=True, visual="gelo", estado="gelo")],
  custo=20, recarga=6)
m(34, "Muralha de Pedra", [barreira(origem="mira", forma="parede", raio=6, duracao=20, vida=400, segue=False, visual="metal", cor="8A7A66")], custo=24, recarga=14,
  sit="parcial", nota="bloqueia a passagem; a navegação dos NPCs ainda não desvia dela")
m(35, "Prisão Glacial", [lancar(visual="gelo", velocidade=36, dano=6, estado="gelo"), campo(quando="ao_acertar", origem="anterior", raio=1.4, duracao=4, intervalo=0.5, dano=0, estado="gelo", visual="gelo")],
  custo=22, recarga=10)
m(36, "Rio Ascendente", [onda(origem="si", raio=12, velocidade=16, dano=6, empurrao=22, altura=2.5, visual="agua")], custo=20, recarga=8)
m(37, "Armadura de Granito", [marcar(alvo="si", comportamento="passiva", atributo1="defesa", op1="multiplicar", valor1=2.2, atributo2="velocidade", op2="multiplicar", valor2=0.75,
  duracao=40, dreno=3, simbolo="peito", visual="metal", cor="8A7A66")], tipo="marca", custo=24, recarga=30)
m(38, "Punhos de Magma", [marcar(alvo="si", comportamento="reativa", gatilho="ao_causar_dano", magia_gatilho="coluna_de_chamas", chance=100, recarga_interna=1.5,
  duracao=30, dreno=3, simbolo="mao", visual="lava")], tipo="marca", custo=24, recarga=25)
m(39, "Tempestade de Areia", [campo(raio=8, duracao=10, intervalo=1.0, dano=3, estado="lentidao", visual="natureza", cor="C9A46A", cupula=False), ambiente(tinta=0.3, escurecer=0.2, nuvens=0.5, duracao=10)],
  custo=24, recarga=18, sit="parcial", nota="desgaste e lentidão; visibilidade da IA ainda não muda")
m(40, "Ponte de Cristal", [P("chao", origem="mira", forma="ponte", alcance=24, largura=2.0, duracao=25, visual="cristal")], custo=22, recarga=20)
m(41, "Serpente de Água", [lancar(visual="agua", movimento="rasteiro", velocidade=22, dano=14, quantidade=1), lancar(quando="ao_acertar", origem="anterior", visual="agua", movimento="espiral", quantidade=2, dispersao=40, dano=8, velocidade=20, alcance=20)],
  custo=18, recarga=5)
m(42, "Maré Congelante", [onda(raio=14, velocidade=12, dano=8, empurrao=8, altura=0.8, estado="gelo", visual="gelo")], custo=26, recarga=12)
m(43, "Espadas de Gelo", [orbitais(quantidade=4, forma="espada", raio_orbita=1.4, duracao=12, alcance_busca=16, dano=12, velocidade=30, intervalo=0.9, visual="gelo")], custo=26, recarga=14)
m(44, "Coluna de Chamas", [esperar(origem="mira", segundos=0.8, runas=True, raio_runas=1.5), campo(origem="anterior", raio=1.8, duracao=3, intervalo=0.3, dano=8, estado="queimadura", visual="fogo", cupula=False),
  feixe(quando="junto", origem="chao", alcance=12, largura=1.4, duracao=3, dano=10, visual="fogo", seguir_mira=False)], custo=24, recarga=8)
m(46, "Caverna Instantânea", [explodir(origem="mira", raio=3.5, dano=0, empurrao=2, cratera=6, tremor=0.6, visual="metal", cor="8A7A66")], custo=30, recarga=30,
  sit="parcial", nota="cava o terreno; validar entrada e suporte ainda não acontece")
m(47, "Mãos de Argila", [campo(raio=2.2, duracao=3, intervalo=0.5, dano=2, puxar=4, estado="lentidao", visual="natureza", cor="8A6A4A", cupula=False)], custo=16, recarga=8)
m(48, "Arco de Metal", [lancar(visual="metal", quantidade=3, dispersao=8, velocidade=60, dano=12, tamanho=0.2, perfura=False)], custo=14, recarga=4,
  sit="parcial", nota="as flechas saem da mão; o arco visível ainda não é invocado")
m(49, "Prisão de Vidro", [barreira(origem="mira", forma="cupula", raio=3.5, duracao=8, vida=120, segue=False, visual="cristal")], custo=22, recarga=14)
m(50, "Avalanche", [lancar(origem="ceu", visual="gelo", movimento="arco", quantidade=6, dispersao=30, tamanho=0.8, velocidade=24, dano=18), explodir(raio=3, dano=18, empurrao=14, visual="gelo")],
  custo=34, recarga=16, sit="parcial", nota="cai na área mirada; seguir a encosta ainda não acontece")
m(51, "Lótus de Fogo", [condensar(origem="si", forma="anel", tamanho=1.8, duracao=0.6, circulo=True, visual="fogo"), onda(raio=7, velocidade=12, dano=12, empurrao=6, visual="fogo", estado="queimadura"),
  onda(raio=10, velocidade=12, dano=10, empurrao=6, visual="fogo"), onda(raio=13, velocidade=12, dano=8, empurrao=6, visual="fogo")], custo=30, recarga=12, rar="rara")
m(52, "Escada de Pedra", [P("chao", origem="mira", forma="escada", alcance=12, largura=1.6, duracao=30, visual="metal", cor="8A7A66")], custo=18, recarga=20)
m(53, "Névoa de Vapor", [ambiente(tinta=0.3, escurecer=0.05, nuvens=0.8, duracao=15), campo(raio=7, duracao=10, intervalo=1, dano=0, estado="confuso", visual="agua", cupula=False)],
  custo=18, recarga=16, sit="parcial", nota="esconde e confunde; converter água de verdade ainda não acontece")
m(54, "Martelo Vulcânico", [condensar(forma="cubo", tamanho=0.9, duracao=0.8, visual="lava"), avancar(modo="investida", distancia=5, dano=20, empurrao=6),
  explodir(origem="si", raio=5, dano=36, empurrao=14, cratera=1.5, tremor=1.2, visual="lava")], custo=30, recarga=9)
m(55, "Cúpula de Água", [campo(raio=3, duracao=6, intervalo=0.5, dano=1, puxar=3, estado="lentidao", visual="agua", cupula=True)], custo=22, recarga=14)
m(56, "Correntes de Ferro", [lancar(visual="metal", velocidade=40, dano=8, estado="lentidao"), campo(quando="ao_acertar", origem="anterior", raio=3, duracao=5, intervalo=0.4, dano=0, puxar=10, visual="metal", cupula=False)],
  custo=20, recarga=10)
m(57, "Fragmentação Mineral", [explodir(origem="mira", raio=2.5, dano=60, empurrao=4, cratera=0.5, visual="metal", cor="8A7A66")], custo=16, recarga=6,
  sit="parcial", nota="quebra o que é destrutível; loot da pedra vem das regras de quebrar pedra")
m(58, "Caminho de Geada", [campo(origem="si", raio=2.5, duracao=8, intervalo=0.4, dano=2, estado="lentidao", visual="gelo", cupula=False), efeito(alvo="si", estado="pressa", duracao=8)],
  custo=16, recarga=14, sit="parcial", nota="o campo fica onde foi lançado; a trilha que segue o corpo precisa de origem móvel")
m(59, "Jardim de Cristais", [orbitais(origem="mira", quantidade=6, forma="cristal", raio_orbita=3.0, duracao=20, alcance_busca=5, dano=6, velocidade=10, intervalo=1.5, visual="cristal"),
  barreira(quando="junto", origem="mira", forma="cupula", raio=3.2, duracao=20, vida=160, segue=False, visual="cristal")], custo=28, recarga=22, rar="rara")
m(60, "Fortaleza Emergente", [barreira(origem="mira", forma="parede", raio=8, duracao=60, vida=900, segue=False, visual="metal", cor="8A7A66"),
  barreira(quando="junto", origem="si", forma="cupula", raio=6, duracao=60, vida=600, segue=False, visual="metal", cor="8A7A66")], custo=70, recarga=120, rar="lendaria", escala="edificio",
  sit="bloqueado", nota="montar um prefab de verdade precisa de peça que construa (existe no editor e no gerador de vila, não numa magia)")

# ================================================================ Vida
m(63, "Drenagem Vital", [feixe(alcance=14, largura=0.25, duracao=2.5, dano=8, empurrao=0, visual="natureza", seguir_mira=True), efeito(quando="ao_acertar", alvo="si", cura=20, duracao=1)],
  custo=20, recarga=8)
m(66, "Mutação Predatória", [marcar(alvo="si", comportamento="transformadora", atributo1="forca", op1="multiplicar", valor1=1.6, atributo2="velocidade", op2="multiplicar", valor2=1.3,
  atributo3="defesa", op3="multiplicar", valor3=0.8, escala_corpo=1.25, duracao=25, dreno=5, simbolo="aura", visual="natureza")], tipo="marca", rar="rara", custo=30, recarga=40,
  sit="parcial", nota="o corpo cresce e muda os atributos; trocar o modelo por um bicho depende do corpo de bicho para pessoas")
m(67, "Pele de Espinhos", [marcar(alvo="si", comportamento="reativa", gatilho="ao_receber_dano", refletir=0.3, magia_gatilho="", chance=100, recarga_interna=0.2, duracao=30, dreno=2, simbolo="peito", visual="natureza")],
  tipo="marca", custo=20, recarga=25)
m(68, "Semente Curativa", [condensar(origem="si", forma="cristal", tamanho=0.3, duracao=0.5, visual="natureza"), campo(origem="anterior", raio=3, duracao=15, intervalo=1.0, dano=0, cura=6, alvos="aliados", visual="natureza", cupula=False)],
  custo=20, recarga=14)
m(69, "Asas Orgânicas", [marcar(alvo="si", comportamento="passiva", especial="voar", atributo1="velocidade", op1="multiplicar", valor1=1.2, atributo2="agilidade", op2="multiplicar", valor2=1.2, duracao=40, dreno=8, simbolo="aura", visual="natureza")],
  tipo="marca", custo=30, recarga=40, rar="rara")
m(70, "Regeneração de Membros", [efeito(alvo="si", cura=60, estado="regenerar", duracao=10)], custo=26, recarga=30,
  sit="bloqueado", nota="o corpo ainda não tem membros separados para restaurar; cura e regeneração no lugar")
m(71, "Aura de Fertilidade", [campo(origem="si", raio=10, duracao=30, intervalo=2, dano=0, cura=1, alvos="aliados", visual="natureza", cupula=False)], custo=16, recarga=30,
  sit="parcial", nota="acelerar plantas é operação do poder global (crescimento); aqui é a aura")
m(72, "Esporos Sonolentos", [lancar(visual="natureza", movimento="arco", velocidade=18, dano=0), campo(origem="anterior", raio=4, duracao=6, intervalo=1.0, dano=0, estado="sono", visual="natureza", cupula=False)],
  custo=22, recarga=12)
m(73, "Marca da Decadência", [lancar(visual="sombra", cor="5A6A3A", velocidade=34, dano=4, estado="veneno"), efeito(quando="ao_acertar", alvo="alvo_mira", atributo="regen_vida", op="multiplicar", valor=0.0, duracao=12, estado="fraqueza")],
  custo=20, recarga=8)
m(74, "Pacto de Sangue", [efeito(alvo="aliados_perto", raio=8, energia=40, duracao=1), efeito(alvo="si", atributo="vida_max", op="multiplicar", valor=0.85, duracao=20)], custo=0, recarga=20,
  sit="parcial", nota="o preço é vida máxima por um tempo (o custo em vida direto ainda não é parâmetro)")
m(75, "Vínculo Vital", [marcar(alvo="aliados_perto", raio_aliados=8, comportamento="passiva", atributo1="defesa", op1="multiplicar", valor1=1.3, atributo2="regen_vida", op2="multiplicar", valor2=1.5, duracao=20, dreno=4, simbolo="aura", visual="natureza")],
  tipo="marca", custo=26, recarga=30, sit="parcial", nota="dividir o dano entre os vinculados ainda não existe; dá defesa e regeneração ao grupo")
m(76, "Ressurreição", [efeito(alvo="aliados_perto", raio=4, cura=500, estado="regenerar", duracao=10, limpar=True)], rar="lendaria", custo=80, recarga=300,
  sit="parcial", nota="levanta quem está caído e cura; morto de verdade não volta (regra de morte do jogo)")
m(77, "Enxame Simbiótico", [invocar(quantidade=4, forma="espirito", forca_relativa=0.2, duracao=25, distancia=1.5, visual="natureza")], custo=26, recarga=25,
  sit="parcial", nota="os organismos lutam; interceptar o dano pede peça de guarda-costas")
m(79, "Forma Microscópica", [marcar(alvo="si", comportamento="transformadora", escala_corpo=0.45, atributo1="agilidade", op1="multiplicar", valor1=1.5, atributo2="forca", op2="multiplicar", valor2=0.5, duracao=20, dreno=3, simbolo="nenhum", visual="natureza")],
  tipo="marca", custo=22, recarga=30, rar="rara")
m(80, "Adaptação Elemental", [marcar(alvo="si", comportamento="acumulativa", gatilho="ao_receber_dano", tipo_dano="fogo", atributo1="defesa", op1="somar", valor1=2.0, cargas_max=8, perde_carga=6, duracao=60, dreno=1, simbolo="peito", visual="fogo"),
  marcar(quando="junto", alvo="si", comportamento="acumulativa", gatilho="ao_receber_dano", tipo_dano="gelo", atributo1="defesa", op1="somar", valor1=2.0, cargas_max=8, perde_carga=6, duracao=60, dreno=1, simbolo="nenhum", visual="gelo"),
  marcar(quando="junto", alvo="si", comportamento="acumulativa", gatilho="ao_receber_dano", tipo_dano="corte", atributo1="defesa", op1="somar", valor1=2.0, cargas_max=8, perde_carga=6, duracao=60, dreno=1, simbolo="nenhum", visual="metal"),
  marcar(quando="junto", alvo="si", comportamento="acumulativa", gatilho="ao_receber_dano", tipo_dano="impacto", atributo1="defesa", op1="somar", valor1=2.0, cargas_max=8, perde_carga=6, duracao=60, dreno=1, simbolo="nenhum", visual="natureza")],
  tipo="marca", custo=24, recarga=30)
m(81, "Pulso de Purificação", [onda(raio=10, velocidade=20, dano=0, empurrao=0, visual="natureza"), efeito(quando="junto", alvo="aliados_perto", raio=10, limpar=True, cura=10, duracao=1)], custo=18, recarga=12)
m(82, "Coração Reserva", [marcar(alvo="si", comportamento="reativa", especial="renascer", gatilho="ao_morrer", chance=100, cargas_max=1, duracao=0, dreno=4, simbolo="peito", visual="natureza")],
  tipo="marca", rar="rara", custo=40, recarga=120)
m(83, "Febre Mutagênica", [lancar(visual="natureza", cor="9AB04A", velocidade=30, dano=4, estado="fraqueza"), efeito(quando="ao_acertar", alvo="alvo_mira", atributo="agilidade", op="multiplicar", valor=0.7, duracao=8),
  efeito(quando="depois", alvo="alvo_mira", atributo="forca", op="multiplicar", valor=0.7, duracao=8)], custo=22, recarga=10)
m(84, "Sacrifício Verde", [campo(origem="si", raio=6, duracao=4, intervalo=0.5, dano=0, cura=10, alvos="aliados", visual="natureza", cupula=False)], custo=14, recarga=16,
  sit="parcial", nota="consumir uma planta marcada do mundo ainda não acontece; cura em volta")
m(85, "Parasita Arcano", [lancar(visual="sombra", cor="6A4A9A", velocidade=34, dano=2), efeito(quando="ao_acertar", alvo="alvo_mira", atributo="regen_energia", op="multiplicar", valor=0.3, duracao=15),
  efeito(quando="junto", alvo="si", atributo="regen_energia", op="multiplicar", valor=1.6, duracao=15)], custo=18, recarga=14)
m(86, "Morte Silenciosa", [lancar(visual="sombra", velocidade=50, dano=20, condicao="alvo_perto", condicao_valor=20), explodir(quando="ao_acertar", condicao="alvo_vida_baixa", condicao_valor=30, raio=1.2, dano=120, empurrao=0, levantar=False, visual="sombra")],
  rar="rara", custo=36, recarga=30)
m(87, "Renascimento Floral", [marcar(alvo="si", comportamento="reativa", especial="renascer", gatilho="ao_morrer", chance=100, cargas_max=1, duracao=0, dreno=3, simbolo="aura", visual="natureza")],
  tipo="marca", rar="lendaria", custo=50, recarga=300, sit="parcial", nota="renasce na hora; a flor com atraso ainda não aparece")
m(88, "Evolução Quimérica", [marcar(alvo="si", comportamento="transformadora", atributo1="forca", op1="multiplicar", valor1=1.4, atributo2="defesa", op2="multiplicar", valor2=1.5, atributo3="velocidade", op3="multiplicar", valor3=1.2,
  escala_corpo=1.15, duracao=30, dreno=6, simbolo="aura", visual="natureza")], tipo="marca", rar="lendaria", custo=45, recarga=60,
  sit="parcial", nota="garras, carapaça e asas entram como atributos; escolher as partes pede tela própria")

# ================================================================ Ancestralidade
m(89, "Erguer Esqueleto", [invocar(origem="mira", quantidade=1, forma="guerreiro", forca_relativa=0.5, duracao=40, visual="espiritual")], custo=24, recarga=20,
  sit="parcial", nota="levanta um guerreiro no ponto; usar o cadáver de verdade ainda não acontece")
m(91, "Exército dos Túmulos", [invocar(quantidade=3, forma="guerreiro", forca_relativa=0.35, duracao=30, distancia=3, visual="espiritual"), esperar(segundos=3, runas=False),
  invocar(quantidade=3, forma="guerreiro", forca_relativa=0.35, duracao=25, distancia=4, visual="espiritual")], rar="rara", custo=50, recarga=60)
m(92, "Visão Falsa", [invocar(origem="mira", quantidade=2, forma="ilusao", duracao=15, distancia=1, visual="espiritual", por_observador=True, raio=10)], custo=16, recarga=14,
  nota="cada inimigo perto vê alguém que não existe: só ele vê e luta com ela; quem está de fora quase não vê")
m(93, "Labirinto Mental", [lancar(visual="espiritual", velocidade=30, dano=0, estado="confuso"), campo(quando="ao_acertar", origem="anterior", raio=3, duracao=6, intervalo=1, dano=0, estado="confuso", visual="espiritual", cupula=False)],
  custo=20, recarga=12)
m(96, "Provocação Espectral", [invocar(origem="mira", quantidade=1, forma="espirito", forca_relativa=0.4, duracao=12, visual="espiritual"), campo(quando="junto", origem="mira", raio=6, duracao=4, intervalo=1, dano=0, estado="provocado", visual="espiritual", cupula=False)],
  custo=18, recarga=14)
m(98, "Possessão", [lancar(visual="espiritual", velocidade=40, dano=0, estado="controlado")], rar="lendaria", custo=60, recarga=90,
  sit="parcial", nota="o alvo luta do seu lado; passar o controle do jogador para outro corpo ainda não existe")
m(99, "Conselho dos Mortos", [invocar(quantidade=1, forma="espirito", forca_relativa=0.1, duracao=20, visual="espiritual")], custo=20, recarga=60, rar="rara",
  sit="bloqueado", nota="revelar um fato escrito pelo criador precisa dos fatos dele e de diálogo com o espírito")
m(100, "Correntes da Alma", [lancar(visual="espiritual", velocidade=36, dano=6), campo(quando="ao_acertar", origem="anterior", raio=4, duracao=8, intervalo=0.5, dano=2, puxar=6, estado="fraqueza", visual="espiritual", cupula=False)],
  custo=22, recarga=12)
m(101, "Manto do Esquecimento", [efeito(alvo="si", estado="pressa", duracao=10), campo(quando="junto", origem="si", raio=8, duracao=2, intervalo=1, dano=0, estado="confuso", visual="espiritual", cupula=False)],
  custo=18, recarga=30, sit="parcial", nota="confunde quem está perto; esquecer quem você é pede ligação com a memória dos NPCs")
m(102, "Grito dos Ancestrais", [onda(raio=10, velocidade=26, dano=6, empurrao=12, estado="medo", visual="espiritual"), anular(quando="junto", raio=10, potencia=0.6)], custo=22, recarga=12)
m(103, "Ritual de Familiar", [invocar(quantidade=1, forma="espirito", forca_relativa=0.5, duracao=300, distancia=1.5, visual="espiritual")], custo=26, recarga=60)
m(104, "Olhar Hipnótico", [feixe(origem="olhos", alcance=18, largura=0.15, duracao=2.0, dano=0, empurrao=0, estado="controlado", visual="espiritual")], rar="rara", custo=34, recarga=30)
m(105, "Troca de Lealdade", [lancar(visual="espiritual", velocidade=36, dano=0, estado="controlado"), efeito(quando="ao_acertar", alvo="alvo_mira", duracao=20, estado="controlado")],
  rar="rara", custo=40, recarga=45, sit="parcial", nota="o lado muda por um tempo e volta; a facção registrada não muda")
m(106, "Espelho de Pesadelos", [campo(origem="mira", raio=5, duracao=8, intervalo=1, dano=2, estado="medo", visual="sombra", cupula=False), efeito(quando="junto", alvo="alvo_mira", atributo="precisao", op="multiplicar", valor=0.6, duracao=8),
  invocar(quando="junto", origem="mira", forma="ilusao", duracao=8, visual="sombra", por_observador=True, raio=5)],
  custo=24, recarga=16, nota="medo e menos precisão, e cada um vê a sua ilusão (diferente para cada um)")
m(107, "Muralha de Espíritos", [invocar(origem="mira", quantidade=4, forma="espirito", forca_relativa=0.3, duracao=20, distancia=3, visual="espiritual"),
  barreira(quando="junto", origem="mira", forma="parede", raio=4, duracao=20, vida=200, segue=False, visual="espiritual")], custo=34, recarga=30, rar="rara")
m(108, "Caçador Espectral", [invocar(quantidade=1, forma="espirito", forca_relativa=0.6, duracao=30, visual="espiritual")], custo=24, recarga=20)
m(109, "Memória Emprestada", [lancar(visual="espiritual", velocidade=30, dano=0, estado="confuso")], custo=20, recarga=60,
  sit="bloqueado", nota="dar a um NPC um fato ou objetivo do criador precisa dos fatos dele e de uma peça de memória")
m(111, "Chamado da Linhagem", [invocar(quantidade=2, forma="copia", forca_relativa=0.4, duracao=30, distancia=2.5, visual="espiritual")], custo=30, recarga=40,
  sit="parcial", nota="traz cópias do próprio sangue; variar por espécie depende de outras espécies jogáveis")
m(112, "Marcha dos Insepultos", [invocar(origem="mira", quantidade=5, forma="guerreiro", forca_relativa=0.3, duracao=40, distancia=4, visual="espiritual")], rar="rara", custo=45, recarga=60,
  sit="parcial", nota="defendem o ponto; seguir uma rota pede peça de caminho")
m(113, "Vigília das Almas", [invocar(origem="mira", quantidade=3, forma="espirito", forca_relativa=0.3, duracao=120, distancia=6, visual="espiritual")], custo=30, recarga=120,
  sit="parcial", nota="os espíritos guardam e lutam; avisar os guardas por evento ainda não acontece")
m(114, "Sonho Compartilhado", [campo(origem="mira", raio=6, duracao=10, intervalo=1, dano=0, estado="sono", visual="espiritual", cupula=True), ambiente(tinta=0.5, escurecer=0.2, duracao=10)],
  rar="rara", custo=36, recarga=60, sit="parcial", nota="todos dormem juntos; a cena ilusória ainda não existe")
m(115, "Tribunal Espectral", [invocar(origem="mira", quantidade=3, forma="espirito", forca_relativa=0.2, duracao=20, distancia=2, visual="espiritual")], rar="rara", custo=30, recarga=120,
  sit="bloqueado", nota="interrogar por árvore de diálogo precisa de diálogo escrito pelo criador")
m(116, "Rei dos Espectros", [invocar(quantidade=1, forma="guerreiro", forca_relativa=1.5, nivel=0, duracao=45, distancia=2.5, visual="espiritual", brilho=2.0)], rar="lendaria", custo=80, recarga=180,
  sit="parcial", nota="aparece um espectro forte; consumir as invocações que já estão em campo ainda não acontece")

# ================================================================ Peculiaridade
m(119, "Punho do Eco", [marcar(alvo="si", comportamento="reativa", gatilho="ao_causar_dano", magia_gatilho="relampago_atrasado", chance=34, recarga_interna=0.5, duracao=30, dreno=2, simbolo="mao")],
  tipo="marca", custo=20, recarga=25, sit="parcial", nota="um em cada três golpes (na média) volta com atraso")
m(121, "Olho do Duelista", [lancar(origem="olhos", velocidade=60, dano=0, estado="fraqueza"), efeito(quando="junto", alvo="si", atributo="precisao", op="multiplicar", valor=1.5, duracao=20)], custo=16, recarga=20)
m(122, "Juramento do Colosso", [marcar(alvo="si", comportamento="condicional", quando_vale="parado", atributo1="defesa", op1="multiplicar", valor1=2.5, atributo2="resistencia", op2="multiplicar", valor2=1.5, duracao=0, dreno=2, simbolo="pes")],
  tipo="marca", custo=24, recarga=20)
m(123, "Marca da Lua Partida", [marcar(alvo="si", comportamento="condicional", quando_vale="noite", atributo1="forca", op1="multiplicar", valor1=1.5, atributo2="agilidade", op2="multiplicar", valor2=1.4, duracao=0, dreno=1, simbolo="aura"),
  marcar(quando="junto", alvo="si", comportamento="condicional", quando_vale="dia", atributo1="defesa", op1="multiplicar", valor1=1.4, atributo2="percepcao", op2="multiplicar", valor2=1.3, duracao=0, dreno=1, simbolo="nenhum")],
  tipo="marca", rar="rara", custo=26, recarga=30)
m(124, "Fome de Magia", [marcar(alvo="si", comportamento="reativa", especial="absorver_energia", gatilho="ao_receber_dano", atributo1="forca", op1="multiplicar", valor1=1.3, duracao=30, dreno=3, simbolo="peito")],
  tipo="marca", rar="rara", custo=28, recarga=30)
m(125, "Passo do Fantasma", [marcar(alvo="si", comportamento="reativa", gatilho="ao_esquivar", magia_gatilho="copia_ilusoria", chance=100, recarga_interna=3, duracao=40, dreno=2, simbolo="pes", visual="espiritual")],
  tipo="marca", custo=22, recarga=30)
m(126, "Coração de Relógio", [marcar(alvo="si", comportamento="acumulativa", gatilho="ao_receber_dano", magia_gatilho="campo_de_lentidao", cargas_max=6, perde_carga=10, duracao=60, dreno=3, simbolo="peito", visual="temporal")],
  tipo="marca", rar="rara", custo=30, recarga=40)
m(127, "Marca do Abismo", [marcar(alvo="si", comportamento="reativa", gatilho="ao_derrotar", magia_gatilho="pressao_gravitacional", chance=100, recarga_interna=2, duracao=60, dreno=2, simbolo="mao", visual="vazio")],
  tipo="marca", custo=24, recarga=30)
m(128, "Braço de Cristal Vivo", [marcar(alvo="si", comportamento="transformadora", atributo1="forca", op1="multiplicar", valor1=1.5, atributo2="defesa", op2="multiplicar", valor2=1.3, escala_corpo=1.05, duracao=40, dreno=4, simbolo="mao", visual="cristal"),
  marcar(quando="junto", alvo="si", comportamento="acumulativa", gatilho="ao_ser_curado", atributo1="forca", op1="multiplicar", valor1=1.08, cargas_max=5, perde_carga=0, recarga_interna=1.0, duracao=40, dreno=0, simbolo="nenhum", visual="cristal")],
  tipo="marca", rar="rara", custo=30, recarga=40)
m(129, "Rei das Correntes", [marcar(alvo="si", comportamento="reativa", gatilho="ao_causar_dano", magia_gatilho="correntes_de_ferro", chance=50, recarga_interna=2, duracao=30, dreno=3, simbolo="mao", visual="metal")],
  tipo="marca", custo=24, recarga=25)
m(130, "Sangue Solar", [efeito(alvo="si", atributo="vida_max", op="multiplicar", valor=0.8, duracao=15), feixe(alcance=40, largura=0.6, duracao=1.5, dano=55, visual="plasma", cor="FFB040")],
  rar="rara", custo=10, recarga=12, sit="parcial", nota="paga com vida máxima por um tempo; a cura interromper a carga ainda não acontece")
m(131, "Olho da Troca", [trocar(origem="olhos", alcance=40, visual="cosmica")], custo=22, recarga=12,
  sit="parcial", nota="troca você com o alvo; trocar dois alvos entre si pede marcar dois")
m(132, "Marca do Silêncio", [marcar(alvo="si", comportamento="condicional", quando_vale="em_combate", atributo1="forca", op1="multiplicar", valor1=1.4, duracao=0, dreno=1, simbolo="nenhum")],
  tipo="marca", custo=18, recarga=20, sit="parcial", nota="força em combate; crescer enquanto não usa magia pede condição própria")
m(133, "Pacto do Caçador", [marcar(alvo="si", comportamento="acumulativa", gatilho="ao_derrotar", atributo1="forca", op1="somar", valor1=1.5, cargas_max=10, perde_carga=120, duracao=0, dreno=1, simbolo="mao")],
  tipo="marca", custo=20, recarga=30, sit="parcial", nota="acumula a cada vitória; escolher a espécie ainda não filtra")
m(134, "Pele Camaleônica", [efeito(alvo="si", atributo="agilidade", op="multiplicar", valor=1.2, duracao=15), ambiente(tinta=0.15, escurecer=0.05, duracao=15)], custo=16, recarga=25,
  sit="parcial", nota="detecção da IA ainda não muda com a aparência")
m(135, "Espada de Juramento", [orbitais(quantidade=1, forma="espada", raio_orbita=1.0, duracao=30, alcance_busca=10, dano=18, velocidade=28, intervalo=0.8), efeito(quando="junto", alvo="aliados_perto", raio=8, atributo="defesa", op="multiplicar", valor=1.25, duracao=30)],
  custo=26, recarga=30)
m(136, "Marca do Gigante", [marcar(alvo="si", comportamento="acumulativa", gatilho="ao_receber_dano", atributo1="resistencia", op1="somar", valor1=2.0, escala_corpo=1.4, cargas_max=6, perde_carga=8, duracao=0, dreno=2, simbolo="peito")],
  tipo="marca", rar="rara", custo=28, recarga=30)
m(137, "Coroa dos Sete Selos", [marcar(alvo="si", comportamento="acumulativa", gatilho="ao_causar_dano", magia_gatilho="pulso_arcano", atributo1="todos", op1="multiplicar", valor1=1.05, cargas_max=7, perde_carga=20, duracao=0, dreno=4, simbolo="aura", visual="cosmica")],
  tipo="marca", rar="lendaria", custo=50, recarga=60, sit="parcial", nota="sete cargas que somam; efeitos diferentes por ordem de ativação pedem uma tabela de selos")
m(138, "Dívida de Dor", [marcar(alvo="si", comportamento="transformadora", atributo1="defesa", op1="multiplicar", valor1=3.0, duracao=12, dreno=4, simbolo="peito"), efeito(quando="depois", alvo="si", atributo="defesa", op="multiplicar", valor=0.6, duracao=8)],
  tipo="marca", rar="rara", custo=26, recarga=40, sit="parcial", nota="aguenta agora e fica fraco depois; o saldo exato do dano adiado ainda não é guardado")
m(139, "Voto do Guardião", [marcar(alvo="aliados_perto", raio_aliados=10, comportamento="passiva", atributo1="defesa", op1="multiplicar", valor1=1.3, duracao=60, dreno=2, simbolo="aura"),
  marcar(quando="junto", alvo="si", comportamento="reativa", gatilho="aliado_em_perigo", perigo_valor=30, aura_raio=25, ir_ate=True, recarga_interna=8, duracao=60, dreno=1, simbolo="nenhum")],
  tipo="marca", custo=28, recarga=40)
m(140, "Ladrão de Assinaturas", [lancar(visual="cosmica", velocidade=40, dano=0), anular(quando="ao_acertar", origem="anterior", raio=2, potencia=1.0, tira_marcas=True),
  P("copiar", quando="ao_acertar", duracao=40)], rar="rara", custo=34, recarga=45)
m(141, "Marca da Caçada Infinita", [marcar(alvo="si", comportamento="acumulativa", gatilho="ao_derrotar", atributo1="velocidade", op1="somar", valor1=1.0, atributo2="forca", op2="somar", valor2=1.0, cargas_max=5, perde_carga=30, duracao=0, dreno=2, simbolo="mao")],
  tipo="marca", custo=22, recarga=30)
m(142, "Armadura de Sombras Vivas", [barreira(forma="cupula", raio=1.4, duracao=20, vida=160, segue=True, absorve=40, visual="sombra"), efeito(quando="junto", alvo="si", atributo="defesa", op="multiplicar", valor=1.4, duracao=20)],
  rar="rara", custo=32, recarga=35)
m(143, "Dança das Armas", [orbitais(quantidade=3, forma="espada", raio_orbita=1.2, duracao=15, alcance_busca=8, dano=10, velocidade=30, intervalo=0.5), orbitais(quando="junto", quantidade=2, forma="lanca", raio_orbita=2.0, duracao=15, alcance_busca=14, dano=12, velocidade=34, intervalo=1.0)],
  custo=30, recarga=25)
m(144, "Nome Proibido", [marcar(alvo="si", comportamento="passiva", atributo1="todos", op1="multiplicar", valor1=1.3, duracao=20, dreno=8, simbolo="aura", visual="vazio")], tipo="marca", rar="lendaria", custo=60, recarga=300,
  sit="bloqueado", nota="ativar por uma palavra dita no diálogo precisa da palavra do criador e de gatilho de diálogo")

# ================================================================ Espaço
m(150, "Passo Dimensional", [portal(duracao=6, raio=1.3, distancia_frente=3), avancar(quando="junto", modo="teleporte", distancia=25)], rar="rara", custo=34, recarga=30,
  sit="parcial", nota="some e reaparece à frente; ir para a dimensão de verdade é ação de evento (portal) e do poder global")
m(152, "Prisão de Distância", [campo(raio=6, duracao=8, intervalo=0.5, dano=0, puxar=8, estado="lentidao", visual="vazio", cupula=True)], custo=24, recarga=16)
m(153, "Órbita Forçada", [campo(raio=7, duracao=5, intervalo=0.5, dano=3, puxar=10, visual="vazio", cupula=False), orbitais(quando="junto", origem="mira", quantidade=4, forma="esfera", raio_orbita=4, duracao=5, alcance_busca=7, dano=6, velocidade=20, intervalo=0.6, visual="cosmica")],
  custo=30, recarga=18, sit="parcial", nota="puxa para o centro com esferas girando; trajetória orbital exata ainda não acontece")
m(154, "Mão Distante", [lancar(visual="cosmica", velocidade=60, dano=0, empurrao=-10, alcance=30)], custo=12, recarga=4,
  sit="parcial", nota="puxa o que acerta; usar objetos (portas, alavancas) de longe pede ligação com interagir")
m(155, "Encurtar Caminho", [portal(duracao=20, raio=1.4, distancia_frente=4)], custo=24, recarga=30)
m(156, "Gravidade Lateral", [campo(raio=6, duracao=6, intervalo=0.2, dano=0, puxar=-14, visual="vazio", cupula=False)], custo=20, recarga=14,
  sit="parcial", nota="empurra para fora do centro; uma direção fixa pede vetor na peça")
m(157, "Bolsão Dimensional", [condensar(origem="mao", forma="anel", tamanho=0.6, duracao=1.0, visual="cosmica"), P("bolsao", espacos=12)], custo=10, recarga=10)
m(158, "Devolver ao Ponto", [esperar(segundos=8, runas=True, raio_runas=1.2, origem="si"), tempo(origem="si", quem="si", raio=1, fator=1.0, duracao=0.5, gravar=True)], custo=24, recarga=40,
  sit="parcial", nota="usa o retrato da peça Tempo (volta posição); a coordenada guardada para usar depois pede carga na marca")
m(159, "Ruptura do Horizonte", [portal(origem="mira", duracao=8, raio=1.5, distancia_frente=6, leva_projeteis=True), portal(quando="junto", origem="si", duracao=8, raio=1.5, distancia_frente=3, leva_projeteis=True)],
  rar="rara", custo=30, recarga=25)
m(162, "Sala Impossível", [campo(origem="mira", raio=4, duracao=10, intervalo=0.5, dano=0, puxar=12, visual="vazio", cupula=True), tempo(quando="junto", origem="mira", raio=4, fator=0.5, duracao=10, quem="inimigos")],
  rar="lendaria", custo=60, recarga=120, sit="parcial", nota="prende o alvo numa cúpula; a arena em outra dimensão é ação de evento")
m(163, "Prisma de Direções", [barreira(origem="mira", forma="parede", raio=3, duracao=10, vida=200, segue=False, reflete=True, angulo_reflexo=90, visual="cristal")], custo=24, recarga=16)
m(164, "Fenda de Extração", [lancar(visual="vazio", velocidade=70, dano=4, empurrao=-24, alcance=50)], custo=18, recarga=8)
m(165, "Âncora Espacial", [anular(origem="mira", raio=8, potencia=2.0), campo(quando="junto", origem="mira", raio=8, duracao=12, intervalo=1, dano=0, estado="lentidao", visual="vazio", cupula=False)],
  custo=26, recarga=25, sit="parcial", nota="anula e prende; bloquear teleporte dos outros pede uma regra de área")
m(166, "Chuva de Portais", [lancar(origem="ceu", visual="cosmica", quantidade=8, dispersao=40, movimento="arco", velocidade=30, dano=14, tamanho=0.35), explodir(raio=2, dano=10, visual="cosmica")],
  rar="rara", custo=36, recarga=18)
m(167, "Satélite Gravitacional", [lancar(visual="vazio", movimento="espiral", velocidade=8, dano=0, alcance=30, tamanho=0.8), gravidade(quando="junto", origem="anterior", raio=5, forca=9, duracao=4, dano=2, quem="inimigos")],
  custo=30, recarga=18)
m(168, "Dobra de Escala", [marcar(alvo="si", comportamento="transformadora", escala_corpo=1.8, atributo1="forca", op1="multiplicar", valor1=1.4, atributo2="agilidade", op2="multiplicar", valor2=0.8, duracao=20, dreno=4, simbolo="nenhum", visual="cosmica")],
  tipo="marca", rar="rara", custo=32, recarga=40)
m(169, "Corredor Espelhado", [portal(duracao=25, raio=1.6, distancia_frente=5)], rar="rara", custo=30, recarga=45,
  sit="parcial", nota="liga dois pontos perto; entre regiões e dimensões é o portal de evento")
m(170, "Salto Coletivo", [avancar(modo="teleporte", distancia=20), efeito(quando="junto", alvo="aliados_perto", raio=8, estado="pressa", duracao=4)], rar="rara", custo=34, recarga=40,
  sit="parcial", nota="você salta e os aliados ganham pressa; levar o grupo pede teleporte em área")
m(171, "Colapso de Dimensão", [gravidade(origem="mira", raio=10, forca=14, duracao=2.5, dano=8, quem="todos"), explodir(origem="mira", raio=12, dano=50, empurrao=24, tremor=2, visual="vazio")],
  rar="lendaria", custo=70, recarga=120, sit="parcial", nota="o colapso visual e o dano; encerrar uma dimensão de verdade é do poder global")
m(172, "Constelação de Singularidades", [campo(origem="mira", raio=7, duracao=6, intervalo=0.5, dano=4, puxar=12, visual="vazio", cupula=False),
  orbitais(quando="junto", origem="mira", quantidade=3, forma="esfera", raio_orbita=5, duracao=6, alcance_busca=8, dano=10, velocidade=14, intervalo=0.8, visual="vazio")],
  rar="lendaria", custo=70, recarga=90)

# ================================================================ Tempo
m(176, "Guerreiro do Futuro", [invocar(quantidade=1, forma="copia", forca_relativa=1.0, duracao=25, distancia=2, visual="temporal")], rar="rara", custo=40, recarga=60,
  sit="parcial", nota="aparece uma cópia sua; um guerreiro escrito pelo criador entra pelo modelo de pessoa")
m(177, "Ecos de Batalha", [tempo(origem="si", quem="si", raio=1, fator=1.0, duracao=6, gravar=True), invocar(quantidade=2, forma="copia", forca_relativa=0.4, duracao=10, visual="temporal")],
  rar="rara", custo=36, recarga=40, nota="grava 6 s do que você fez; dois ecos refazem o caminho e os golpes, em fila")
m(178, "Desfazer Ataque", [tempo(origem="si", quem="si", raio=1, fator=1.0, duracao=3, gravar=True), efeito(quando="junto", alvo="si", cura=25, duracao=1)], rar="rara", custo=30, recarga=30,
  sit="parcial", nota="volta o próprio corpo e cura; desfazer só um golpe registrado pede histórico de dano")
m(180, "Velhice Súbita", [lancar(visual="temporal", velocidade=34, dano=4), efeito(quando="ao_acertar", alvo="alvo_mira", atributo="velocidade", op="multiplicar", valor=0.6, duracao=15),
  efeito(quando="junto", alvo="alvo_mira", atributo="forca", op="multiplicar", valor=0.7, duracao=15)], custo=22, recarga=14)
m(182, "Projéteis Suspensos", [tempo(origem="si", raio=8, fator=0.0, duracao=4, quem="inimigos", projeteis=True)], custo=24, recarga=16)
m(183, "Golpe Repetido", [marcar(alvo="si", comportamento="reativa", gatilho="ao_causar_dano", magia_gatilho="ataque_do_amanha", chance=40, recarga_interna=3, duracao=20, dreno=2, simbolo="mao", visual="temporal")],
  tipo="marca", custo=22, recarga=25)
m(184, "Relógio Quebrado", [tempo(origem="mira", raio=6, fator=2.0, duracao=2, quem="todos"), tempo(origem="mira", raio=6, fator=0.0, duracao=1.5, quem="inimigos"), tempo(origem="mira", raio=6, fator=2.0, duracao=2, quem="todos")],
  rar="rara", custo=30, recarga=20)
m(185, "Atrasar Ferimento", [marcar(alvo="si", comportamento="transformadora", atributo1="defesa", op1="multiplicar", valor1=2.0, duracao=10, dreno=3, simbolo="peito", visual="temporal"),
  efeito(quando="depois", alvo="si", atributo="regen_vida", op="multiplicar", valor=0.0, duracao=6)], tipo="marca", custo=24, recarga=30,
  sit="parcial", nota="aguenta agora e não regenera depois; o saldo exato do dano adiado ainda não é guardado")
m(186, "Escudo de Instantes", [marcar(alvo="si", comportamento="reativa", gatilho="ao_receber_dano", magia_gatilho="retorno_de_dez_segundos", chance=100, recarga_interna=8, cargas_max=2, duracao=40, dreno=2, simbolo="peito", visual="temporal")],
  tipo="marca", rar="rara", custo=30, recarga=40)
m(187, "Futuro Condicional", [esperar(origem="mira", segundos=3, runas=True, raio_runas=1.4), explodir(origem="anterior", condicao="alvo_no_lugar", condicao_valor=3, raio=3, dano=45, empurrao=8, visual="temporal")],
  custo=24, recarga=10)
m(188, "Passado Fantasma", [invocar(quantidade=1, forma="ilusao", duracao=8, distancia=0.5, visual="temporal", passado=8)], custo=14, recarga=14,
  nota="uma ilusão refaz o caminho dos seus últimos 8 s")
m(189, "Rejuvenescimento", [efeito(alvo="si", limpar=True, cura=30, estado="regenerar", duracao=10)], custo=20, recarga=20)
m(190, "Adiantamento da Colheita", [campo(origem="si", raio=8, duracao=4, intervalo=1, dano=0, cura=0, alvos="aliados", visual="natureza", cupula=False)], custo=16, recarga=60,
  sit="bloqueado", nota="avançar plantas e produção pede peça ligada ao crescimento (existe no poder global)")
m(191, "Pausa da Maldição", [campo(origem="si", raio=4, duracao=8, intervalo=1, dano=0, cura=4, alvos="aliados", visual="temporal", cupula=True), efeito(quando="junto", alvo="aliados_perto", raio=4, limpar=True, duracao=1)],
  custo=22, recarga=20, sit="parcial", nota="limpa e protege; pausar o relógio de cada estado pede tempo por estado")
m(193, "Duelo Fora do Tempo", [tempo(origem="si", raio=30, fator=0.1, duracao=12, quem="todos", projeteis=True), tempo(quando="junto", origem="si", raio=1.5, fator=10.0, duracao=12, quem="si")],
  rar="lendaria", custo=60, recarga=120, sit="parcial", nota="o mundo quase para e você continua; manter o alvo também ativo pede escolher quem fica de fora")
m(194, "Ciclo de Cinco Instantes", [tempo(origem="si", quem="si", raio=1, fator=1.0, duracao=5, gravar=True), invocar(quantidade=5, forma="copia", forca_relativa=0.2, duracao=5, visual="temporal")],
  rar="lendaria", custo=60, recarga=90, nota="grava 5 s; cinco ecos repetem o trecho, um atrás do outro")
m(195, "Memória do Ferreiro", [invocar(quantidade=1, forma="espirito", forca_relativa=0.1, duracao=20, visual="temporal")], rar="rara", custo=20, recarga=120,
  sit="bloqueado", nota="a cena do artesão é conteúdo do criador")
m(196, "Transcendência Temporal", [tempo(origem="si", raio=20, fator=0.05, duracao=6, quem="inimigos", projeteis=True), efeito(quando="junto", alvo="si", atributo="forca", op="multiplicar", valor=2.0, duracao=6),
  explodir(quando="depois", origem="si", raio=10, dano=60, empurrao=20, tremor=1.5, visual="temporal")], rar="lendaria", custo=70, recarga=120,
  sit="parcial", nota="sem barra de fúria ainda: custa energia")
m(197, "Relógio da Ruína", [explodir(origem="mira", raio=4, dano=120, empurrao=0, levantar=False, visual="temporal")], custo=30, recarga=30,
  sit="parcial", nota="desgasta o que é destrutível na hora; as fases de ruína pedem relógio por construção")
m(198, "Intervalo Roubado", [efeito(alvo="si", atributo="regen_energia", op="multiplicar", valor=2.5, duracao=10)], custo=10, recarga=40,
  sit="parcial", nota="mais energia por um tempo; diminuir a recarga de uma magia escolhida pede peça de recarga")
m(199, "Exército de Ecos", [invocar(quantidade=4, forma="guerreiro", forca_relativa=0.4, duracao=30, distancia=3, visual="temporal"), esperar(segundos=4, runas=False),
  invocar(quantidade=4, forma="guerreiro", forca_relativa=0.4, duracao=25, distancia=4, visual="temporal")], rar="lendaria", custo=70, recarga=120,
  sit="parcial", nota="ecos em ondas; de batalhas passadas de verdade pede a crônica de lutas")
m(200, "Último Segundo", [marcar(alvo="si", comportamento="reativa", especial="renascer", gatilho="ao_morrer", chance=100, cargas_max=1, duracao=0, dreno=3, simbolo="peito", visual="temporal")],
  tipo="marca", rar="lendaria", custo=50, recarga=600)


# ---------------------------------------------------------------- juntar com o catálogo do texto
txt = open(os.path.join(raiz, "docs", "ESPECIFICACAO.md"), encoding="utf-8").read()
secs = re.split(r"\n# Catálogo \\\| ", txt)
ESF = {"Energia": "energia", "Matéria": "materia", "Vida": "vida", "Ancestralidade": "ancestralidade", "Peculiaridade": "peculiaridade", "Espaço": "espaco", "Tempo": "tempo"}
catalogo = []
for s in secs[1:]:
    esf = ESF[s.split()[0]]
    for n, nome, desc in re.findall(r"\*\*(\d{3}) ([^*]+)\*\*\s*(.+?)(?=\n\n\*\*\d{3}|\n\n#|\Z)", s, re.S):
        catalogo.append((int(n), nome.strip(), esf, " ".join(desc.split())))
assert len(catalogo) == 200

existentes = {}
for f in glob.glob(os.path.join(raiz, "dados", "magias", "*.json")):
    if f.endswith("catalogo.json"):
        continue
    for d in json.load(open(f, encoding="utf-8"))["lista"]:
        existentes[d["id"]] = d

novos = []
linhas = []
faltou = []
for n, nome, esf, desc in catalogo:
    sid = slug(nome)
    if sid in existentes:
        d = existentes[sid]
        linhas.append((n, sid, nome, esf, [p["tipo"] for p in d["pecas"]], "aprovado", "já existia (etapas 3 e 4)", d.get("tipo", "funcao")))
        continue
    if n not in M:
        faltou.append((n, nome))
        continue
    r = M[n]
    assert r["nome"] == nome, (n, r["nome"], nome)
    for pc in r["pecas"]:
        vis = pc.get("visual", "")
        if vis in CORES:
            pc.setdefault("cor", CORES[vis][0])
            pc.setdefault("cor2", CORES[vis][1])
    d = {"id": sid, "nome": nome, "esfera": esf, "tipo": r["tipo"], "descricao": desc, "raridade": r["raridade"], "escala": r["escala"],
         "aprender": r["aprender"], "inicial": False, "custo": r["custo"], "recarga": r["recarga"], "cargas": r["cargas"], "pecas": r["pecas"],
         "catalogo": {"numero": n, "situacao": r["situacao"], "nota": r["nota"]}, "fonte": "Catálogo %03d (peças do Claude, editáveis)" % n}
    novos.append(d)
    linhas.append((n, sid, nome, esf, [p["tipo"] for p in r["pecas"]], r["situacao"], r["nota"], r["tipo"]))
if faltou:
    print("faltou receita:", faltou)
    sys.exit(1)
with open(os.path.join(raiz, "dados", "magias", "catalogo.json"), "w", encoding="utf-8") as f:
    json.dump({"lista": novos}, f, ensure_ascii=False, indent="\t")

# matriz
from collections import Counter
c = Counter(l[5] for l in linhas)
md = ["# Catálogo dos 200 poderes — matriz de situação", "",
      "Gerado por `ferramentas/gerar/catalogo.py`. Nome e descrição são do catálogo da especificação; as peças e os números são",
      "propostas editáveis no editor de magias. Nenhum poder tem script próprio: todos usam as peças genéricas.", "",
      "Situação: **aprovado** = as peças fazem o que a descrição pede e o teste de arena (`testes/teste_catalogo.gd`) passou;",
      "**parcial** = funciona e foi testado, mas uma parte da descrição precisa de uma peça ou sistema que ainda não existe (está na nota);",
      "**bloqueado** = a parte principal depende de algo que não existe (ou de conteúdo do criador); existe um preset simples no lugar.", "",
      "Total: %d aprovados, %d parciais, %d bloqueados." % (c["aprovado"], c["parcial"], c["bloqueado"]), "",
      "Cena de teste: arena vazia, quem lança diante de dois bonecos a 8 m (um com o mesmo corpo de NPC). Resultado esperado: a magia",
      "termina sem erro e faz o efeito da peça principal (dano, cura, marca, barreira, invocação, tempo ou deslocamento). Medição: o teste",
      "registra dano total, cura total e duração.", "",
      "| Nº | ID | Nome | Esfera | Tipo | Peças | Situação | Nota |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
for n, sid, nome, esf, pecas, sit, nota, tipo in sorted(linhas):
    md.append("| %03d | %s | %s | %s | %s | %s | %s | %s |" % (n, sid, nome, esf, tipo, ", ".join(pecas), sit, nota))
with open(os.path.join(raiz, "docs", "CATALOGO.md"), "w", encoding="utf-8") as f:
    f.write("\n".join(md) + "\n")
print(len(novos), "novos;", dict(c))
