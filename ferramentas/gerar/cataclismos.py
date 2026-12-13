"""Gera dados/magias/cataclismos.json: as 14 receitas C01–C14 da seção 25 da
especificação (nomes e ideias do criador). Cada uma é uma magia comum (peças
para o espetáculo perto de quem lança) com "cataclismo": operações genéricas
em lote do PoderGlobal. Valores são propostas editáveis.
"""
import json, os, sys
raiz = sys.argv[1]
C = []
def cat(id, nome, esfera, escala, desc, pecas, ops, duracao_h=0.0, reversivel=False, velocidade=220.0, dur_seg=0.0, custo=180, recarga=900):
    C.append({"id": id, "nome": nome, "esfera": esfera, "tipo": "funcao", "descricao": desc, "raridade": "lendaria", "escala": escala,
              "aprender": "evento", "inicial": False, "global": True, "custo": custo, "recarga": recarga, "cargas": 1, "pecas": pecas,
              "cataclismo": {"operacoes": ops, "duracao_h": duracao_h, "reversivel": reversivel, "velocidade": velocidade, "dur_seg": dur_seg},
              "fonte": "Cataclismo da seção 25 (receita com módulos genéricos; valores do Claude, editáveis)"})
onda = lambda cor, cor2, raio=18: {"tipo": "onda", "origem": "chao", "visual": "energia", "cor": cor, "cor2": cor2, "raio": raio, "velocidade": 16, "dano": 0, "empurrao": 2, "altura": 1.2}
amb = lambda cor, tinta, escurecer, dur: {"tipo": "ambiente", "visual": "sombra", "cor": cor, "tinta": tinta, "escurecer": escurecer, "nuvens": 0.6, "duracao": dur}

cat("c01_aurora_do_fim", "Aurora do Fim", "energia", "continente", "Apaga a luz natural de um continente; auroras e tempestades energéticas atravessam regiões.",
    [amb("1A1030", 0.85, 0.85, 20), onda("8A6CFF", "E0D0FF", 24)],
    [{"tipo": "luz", "cor": "1A1030", "forca": 0.85}, {"tipo": "clima", "clima": "tempestade"}, {"tipo": "populacao", "dano": 6, "alvos": "inimigos", "dano_tipo": "energia"}],
    duracao_h=6, reversivel=True)
cat("c02_sol_de_mil_laminas", "Sol de Mil Lâminas", "energia", "regiao", "Materializa enxames de espadas luminosas em regiões marcadas, atacando alvos elegíveis por ondas.",
    [onda("FFD36A", "FFF6D0", 20)], [{"tipo": "luz", "cor": "FFE9A0", "forca": 0.35}, {"tipo": "magia_alvos", "magia": "espadas_do_sentinela", "por_pedaco": 2}],
    duracao_h=0.5, reversivel=True, velocidade=60)
cat("c03_ruptura_continental", "Ruptura Continental", "materia", "continente", "Uma frente de deformação abre fissuras, derruba módulos frágeis e altera rotas e rios compatíveis.",
    [{"tipo": "onda", "origem": "chao", "visual": "metal", "cor": "B08A5A", "cor2": "E8D2A8", "raio": 22, "velocidade": 12, "dano": 12, "empurrao": 10, "altura": 1.0}],
    [{"tipo": "fissuras", "chance": 0.55, "largura": 2.5, "fundo": 2.2}, {"tipo": "estruturas", "dano": 90, "dano_tipo": "impacto"}], velocidade=120)
cat("c04_oceano_de_cinzas", "Oceano de Cinzas", "materia", "regiao", "Converte biomas selecionados em paisagem vulcânica por propagação regional e modifica recursos.",
    [onda("5A4A42", "E07A3A", 18)], [{"tipo": "bioma", "bioma": "vulcao", "chao": "grama"}, {"tipo": "clima", "clima": "neblina"}, {"tipo": "luz", "cor": "4A4440", "forca": 0.55}, {"tipo": "estruturas", "dano": 25, "dano_tipo": "fogo"}],
    velocidade=80)
cat("c05_primavera_absoluta", "Primavera Absoluta", "vida", "planeta", "Regenera biomas, cura populações elegíveis e acelera crescimento em todo o mundo.",
    [onda("6AE08A", "E0FFE8", 24)], [{"tipo": "populacao", "cura": 1.0, "alvos": "todos"}, {"tipo": "crescimento"}, {"tipo": "clima", "clima": "limpo"}],
    velocidade=400)
cat("c06_evolucao_planetaria", "Evolução Planetária", "vida", "planeta", "Aplica mutações definidas a espécies elegíveis por região e geração, preservando histórico.",
    [onda("4AB06A", "C8F0A8", 20)], [{"tipo": "mutacao", "alvos": "bichos", "atributos": {"vida_max": 1.25, "forca": 1.15}, "cor": "6AB06A"}], velocidade=400)
cat("c07_chamado_das_eras", "Chamado das Eras", "ancestralidade", "reino", "Invoca espíritos de registros ancestrais em vários territórios, com orçamento e objetivos.",
    [onda("A0C8FF", "F0F8FF", 18)], [{"tipo": "invocar", "ancestrais": True, "orcamento": 8, "horas": 2}], duracao_h=2, reversivel=True, velocidade=150)
cat("c08_sonho_do_mundo", "Sonho do Mundo", "ancestralidade", "continente", "Aplica uma ilusão coletiva a observadores elegíveis, com estados mentais e aparência por observador.",
    [amb("6A4A9A", 0.5, 0.2, 20)], [{"tipo": "populacao", "estado": "confuso", "segundos": 60, "alvos": "menos_dono"}, {"tipo": "luz", "cor": "8A6ACA", "forca": 0.45}],
    duracao_h=1, reversivel=True)
cat("c09_marca_do_tita_primordial", "Marca do Titã Primordial", "peculiaridade", "pessoal", "Uma marca passiva autoriza força estrutural colossal e ondas de choque proporcionais ao impacto.",
    [onda("D9A441", "FFE8B0", 6)], [{"tipo": "tita", "horas": 6}], duracao_h=6, reversivel=True, velocidade=999)
cat("c10_lei_do_inquebravel", "Lei do Inquebrável", "peculiaridade", "planeta", "Marca que protege construções vinculadas de categorias de destruição em todos os territórios registrados.",
    [onda("C8C8D8", "FFFFFF", 16)], [{"tipo": "protecao", "contra": ["impacto", "fogo", "corte"]}], duracao_h=24, reversivel=True, velocidade=999)
cat("c11_singularidade_soberana", "Singularidade Soberana", "espaco", "regiao", "Cria um buraco negro de alcance regional a planetário, com atração local e efeitos agregados distantes.",
    [amb("0A0A14", 0.8, 0.6, 15), {"tipo": "gravidade", "visual": "vazio", "cor": "2A1A4A", "raio": 14, "forca": 18, "duracao": 8, "dano": 6}],
    [{"tipo": "luz", "cor": "0A0A14", "forca": 0.6}, {"tipo": "atracao", "forca": 7.0, "alvos": "menos_dono"}, {"tipo": "estruturas", "dano": 70, "dano_tipo": "impacto"},
     {"tipo": "populacao", "dano": 25, "alvos": "inimigos", "dano_tipo": "impacto"}], duracao_h=1, reversivel=True, velocidade=90)
cat("c12_arquipelago_do_vazio", "Arquipélago do Vazio", "espaco", "regiao", "Transfere regiões elegíveis para dimensão própria, preservando vínculos e regras de entrada.",
    [onda("3A2A5A", "B0A0FF", 20)], [{"tipo": "dimensao", "dimensao": "arquipelago_do_vazio", "nome_dimensao": "Arquipélago do Vazio", "cor_ceu": "3A2A5A"}],
    velocidade=999)
cat("c13_silencio_do_relogio", "Silêncio do Relógio", "tempo", "planeta", "Suspende os relógios de simulação selecionados globalmente, exceto entidades autorizadas.",
    [amb("C8B88A", 0.35, 0.1, 20)], [{"tipo": "relogio", "fator": 0.0, "excluir_dono": True}], reversivel=True, velocidade=999, dur_seg=20)
cat("c14_retorno_da_era_perdida", "Retorno da Era Perdida", "tempo", "regiao", "Restaura estados registrados de regiões inteiras a um checkpoint, com regras para loot, mortes e conflitos.",
    [onda("E8D07A", "FFF4C8", 20)], [{"tipo": "retorno", "reviver": True}], velocidade=999)

with open(os.path.join(raiz, "dados", "magias", "cataclismos.json"), "w", encoding="utf-8") as f:
    json.dump({"lista": C}, f, ensure_ascii=False, indent="\t")
print(len(C), "cataclismos")
