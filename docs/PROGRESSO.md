# Progresso

Atualize ao fim de cada bloco de trabalho: o que ficou pronto, o que falta, e
o próximo passo. O Claude lê isto primeiro depois de perder o contexto.

## Estado atual

**13/12/2026 — Versão 1.5** (pedidos dele de 13/12, docs/CHANGELOG.md):
barra única de armas e magias com a rodinha, magia na mão no botão direito,
mãos por magia, golpe de queda, inventário com desenhos e arrastar,
meditação como mesa de ligar peças com livros de peça e tomos (só da
esfera), mapa com as terras das esferas, derrotado fica 3 minutos no chão,
três temas de RPG (esperando ele escolher qual fica como padrão), corpo
suave e as travadas grandes tiradas (ferramentas/roteiros/desempenho15.gd).

**13/12/2026 — Plano 100 concluído** (docs/PLANO_100.md, com a revisão final
e as notas novas: média 96). Feito nesse dia, além das 18 partes: Q, E e R
viraram atalhos de arma (magias em 1 a 7), 29 músicas CC0 por momento
(docs/MUSICAS.md), revisão das armas (garras, arco e besta corrigidos),
construir jogando (tecla N), docs/BALANCO.md com a primeira hora simulada.

**Depois da revisão (13/12):** níveis dos bichos por região (+1 a cada 2
dias), menu inicial completo com Atualizar (git) e Créditos.

**Esperando decisão dele:** o perigo do começo (alcateia de 3 lobos no nível
1 derruba quem só bate; ver BALANCO.md), e
as parciais do catálogo de funções (docs/CATALOGO.md).

**Próxima versão (pedidos dele):** docs/PROXIMA_VERSAO.md — tipos de mundo,
mais armas, comestíveis, raças, dia e noite e iluminação, efeitos visuais,
legendários, falsos deuses, cadeias, máquinas de combate.

### Histórico das etapas

- Etapa 1 (fundação) — pronta e testada em 12/12/2026.
- Etapa 2 (luta, atributos, morte, fome e HUD novo) — pronta e testada em 12/12/2026.
- Etapa 3 (magia e editor de funções) — quase toda pronta (12/12/2026); falta a
  linha do tempo com scrub e o som escolhido por fase (ver PLANO).
- Etapa 4 (Marcas, meditação, efeitos avançados) — pronta no essencial (12/12/2026);
  o que falta está anotado no PLANO.
- Etapa 5 (editor de mundo) — pronta no essencial (12/12/2026); o que falta
  está no PLANO (carimbo/simetria, copiar área, pontes, mais materiais,
  criador de árvores, dimensões, relatório de orçamento).
- Etapa 6 (construções e destruição) — pronta no essencial (12/12/2026); falta
  construir jogando (com o craft, etapa 8), navegação (etapa 7) e oficina de módulo no editor.
- Etapa 7 (pessoas) — pronta no essencial (12/12/2026): vida dos NPCs, falas,
  conversa, companheiros, sincronia, renome e títulos, editor de pessoas,
  culturas, personalidade, falas, profissões e espécies. O que falta está no PLANO.
- Etapa 8 (sociedade e mundo vivo) — em andamento. Parte A pronta: itens
  (com os 20 exemplos dele), inventário, equipar, arma no golpe, Marca de
  armadura, usar, loot (baús, quem morre), pegar do chão, comércio com ouro
  de verdade, craft nas estações, cortar árvore e quebrar pedra, editor de
  itens. Parte B pronta: 7 reinos simulados (tesouro, comida, exército,
  população, ânimo, imposto), leis e crimes por reino, testemunhas,
  procurados com recompensa paga uma vez, multa, guardas, bandidos tirados da
  população e acampamentos, facções (fundar, recrutar, cargos, tesouro,
  salário, lealdade, deserção, ordens), tela de Organização e quadro de
  procurados. Parte C pronta: bichos — os 12 comuns do catálogo (corpo low
  poly por peças com animação feita por código), mente própria (pastar,
  bando, fuga, caça, território, sono, voo), fauna por bioma com filhotes,
  produção (ovo, leite, lã), domesticar dando comida, ordens, sela e montar,
  editor de bichos e "Pôr bichos" no editor de mundo. Parte D pronta:
  gerar vila por módulos e regras, simulação em três níveis (perto, região,
  longe) com ataques de bando resolvidos por cálculo longe do jogador,
  lojas por modelo (13), preço com fatores, horário, serviços (descansar,
  curar, treinar, ensinar função, escolta, viajar, treinar bicho, vender
  bicho), editores de lojas, serviços, reinos e leis. O que sobrou da etapa 8
  está no PLANO.
- Etapa 9 (eventos, missões e poderes globais) — em andamento. Parte A
  pronta: núcleo de eventos (autoload Eventos), missões por modelo com
  objetivos seguidos sozinhos, editor de eventos (seis perguntas, resumo,
  validar, testar), editor de missões e log. Parte B pronta: mundo vivo
  (caminhos de vida, descobertas, mestres, migração, rivalidade, vingança,
  boatos, guerra e conquista entre reinos, região destruída), invasões em
  ondas, cenas de câmera e diretor de encontros. Parte C pronta: escala de
  poder global (PoderGlobal), os 14 cataclismos como receitas editáveis,
  dimensões e portais. Parte D pronta: os 15 testes da IA (teste_ia_mundo),
  com o que faltava para eles valerem de verdade (caçador de recompensa,
  bandidos soltos que se juntam, largar o ofício, amizade longe, facção que
  recruta todo dia, morte de figura importante, vitórias longe dando título,
  save de quem nasceu de evento). Parte E pronta: objetivos do jogo
  (nucleo/objetivos.gd). A etapa 9 está completa.
- Etapa 10 (catálogo, revisão e acabamento) — em andamento. Parte A pronta:
  os 200 poderes do catálogo como presets (156 novos em
  dados/magias/catalogo.json, gerados por ferramentas/gerar/catalogo.py),
  matriz em docs/CATALOGO.md, todos testados na arena; as receitas de
  referência da seção 22 (teste_receitas, com a vila viva); conserto de
  construções (jogador com material, moradores longe, missão do reino).
  Parte B pronta: fauna fantástica (12) e chefes, revisão 1 (matriz e plano
  conferidos e atualizados), tutorial na hora certa, editor Sistema
  (conferir o projeto), qualidade baixa/média/alta, desempenho medido,
  revisão 2 com fotos (menu, configurações, criar pessoa, editores), manual
  e relatório final. As 10 etapas estão feitas; o que ficou parcial está em
  docs/RELATORIO_FINAL.md com o caminho para continuar.
- Matriz de requisitos: docs/REQUISITOS.md.

## Etapa 10 — o que existe (parte B: fantásticos, revisões, acabamento)

- 12 fantásticos (grifo, dracono, serpente das brumas, golem de minério,
  cervo luminoso, corvo ancestral, lobo temporal, peixe dimensional,
  tartaruga colossal, dragão de tempestade, Colosso do Vazio, Devorador de
  Eras): não nascem sozinhos; usam magias do catálogo; três são chefes com
  fases por vida (magia, evento e aviso); imunidades. Editor de bichos →
  Poderes e chefe.
- interface/dicas.gd: 15 dicas, uma vez cada, na hora certa; Configurações
  → Acessibilidade liga, desliga e mostra de novo.
- nucleo/conferencia.gd + editor Sistema (estava vazio): conferir o projeto
  inteiro, resumo e catálogo.
- Qualidade baixa/média/alta; tamanho da interface vale ao abrir o jogo.
- Desfazer e refazer (Ctrl+Z / Ctrl+Y) em todos os editores; aba
  Equipamentos do editor de pessoas (estava vazia) com os encaixes.
- Revisão 2 com fotos: rótulo "Etapa 3" do menu trocado; mensagens de
  validação em português; câmera da prévia de bichos pelo tamanho real.
- Bugs consertados nas revisões: magia continuava rodando depois que quem
  lançou saiu do mundo; invocação tirada do mundo quebrava a peça.
- docs/DESEMPENHO.md, docs/MANUAL.md, docs/CHANGELOG.md e
  docs/RELATORIO_FINAL.md.

## Etapa 10 — o que existe (parte A: catálogo, receitas, conserto)

- 200 poderes: 44 já existiam, 156 novos só com peças genéricas. Cada novo
  tem "catalogo": número, situação e nota. docs/CATALOGO.md é a matriz (ID,
  esfera, tipo, peças, situação, nota) com a cena de teste e a medição.
- testes/teste_catalogo.gd: valida os 200 e lança cada um na arena (6× mais
  rápido, para pegar quadros longos); mede dano, cura e tempo
  (user://medicao_catalogo.json).
- Bugs achados pelo catálogo e consertados: o projétil batia no chão antes de
  conferir quem estava no caminho do quadro (com o jogo lento, errava o
  alvo); peça sem dano agora põe o estado (sono, controle, confusão) e só
  conta como agressão se o estado é ruim; o Campo põe estado mesmo sem dano.
- Conserto: Construcao.danificadas, material_de, reparar_por (custo por
  material: tora, palha, pedra, lingote, tecido); F — Consertar; os
  moradores consertam até 3 peças por dia longe do jogador; objetivo de
  missão "reparar"; missão do reino "Reconstruir"; evento "reparou".
- testes/teste_receitas.gd: Espadas do Sentinela, Teleporte Ocular, Buraco
  Negro, Ecos de Batalha e a vila viva (vila, moradores, facção, invasão,
  magia na casa, peças caídas, missão de reparo com material, moradores
  consertando, salvar e carregar).

## Etapa 9 — o que existe (parte E: objetivos do jogo)

- nucleo/objetivos.gd (o jogo cria um nó Objetivos): as cinco ambições com
  passos e andamento (mais forte, lendárias, ordem, trono, vingança),
  coroação, algoz da vingança no mundo, campeão de cada reino (mestre da
  esfera, nível 18, mora na capital, outro aparece quando morre), duelo pela
  conversa (ninguém mata no duelo), unir ou dominar (aliado ou governado),
  missões dos reinos geradas pelo estado do reino (comida, bando, procurado,
  guerra, terra sem dono) com a recompensa junto, ameaça grande em capítulos
  (editor de eventos → Ameaça grande; começa quando ligada), legado na morte.
- Diário: aba Objetivos. HUD: sem missão seguida, mostra os passos da
  ambição. Conversa: "Trabalho para o reino…" (guarda e soldado) e
  "Desafiar para um duelo" (campeão), dentro dos menus que já existiam.
- Quem governa um reino está acima das leis dele; guarda e soldado do reino
  não atacam o governante. Facção guarda quem fundou.
- Testes: teste_objetivos (8). Fotos 52 diário, 53 trabalho do reino, 54 HUD.

## Etapa 9 — o que existe (parte D: os 15 testes da IA)

- testes/teste_ia_mundo.gd: 01 cidadão vira criminoso (dia da sociedade),
  02 bando ataca longe e vira procurado, 03 caçador aceita recompensa (longe
  por cálculo, perto vai atrás), 04 soltos formam bando e facção, 05 descobre
  função meditando, 06 vizinhos viram amigos e sincronizam ao ganhar corpo,
  07 larga o ofício e arruma outro, 08 facção recruta em dias diferentes,
  09 guerreiro vira Inviolável (perto e longe), 10 fuga de região destruída,
  11 vira mestre, 12 muda de reino, 13 morte do líder (sucessão, ânimo,
  tensão, vingança, evento), 14 sair e voltar (corpo, registro, vida longe,
  corpo de novo), 15 salvar e carregar tudo (JSON como o jogo).
- Novo no jogo: Sociedade.crime_registro, cacadas_distantes, vale_cacar,
  juntar_soltos, recrutamento, figura_morreu, _vitoria_longe, procurado_id;
  VidaMundo._amizades e largar ofício; Relacoes: caçador hostil a procurado;
  Populacao salva inteiro quem não veio do editor; gatilhos de evento
  amizade, morte_importante e recompensa.

## Etapa 9 — o que existe (parte C: poderes globais, cataclismos, dimensões)

- mundo/poder_global.gd (Mundo.poder_global): alcance por escala (vila 60 m,
  cidade 120, região 300, reino = as regiões do reino, continente 2 km,
  planeta), zonas "intocavel" ficam de fora, prévia (regiões, pedaços,
  pessoas, construções, tempo, aviso de permanente). Executa por uma frente
  que anda do centro (pedaços de 64 m, 6 por quadro, idempotente e salva no
  meio). Perto: detalhe nos corpos; longe: conta nos registros.
- 16 operações genéricas: luz (tinge céu, sol e névoa), clima, bioma (com o
  material do chão), fissuras, estruturas, crescimento, população (dano,
  cura, estado), atração, mutação, invocar (bichos ou espíritos de quem
  morreu), magia nos alvos, relógio (fator por pessoa, pausa), proteção de
  construções, retorno a retrato diário (3 guardados), dimensão, titã.
- dados/magias/cataclismos.json (ferramentas/gerar/cataclismos.py): C01–C14
  com os nomes e as descrições da seção 25. Lançados pelo mesmo Conjurador.
- Dimensões: Mundo.dimensao, terreno e saves por dimensão (chave "@dim"),
  portais de ida e volta (F para atravessar), construções que chegam assentam
  no chão de lá. Eventos têm as ações "dimensão" e "portal".
- Editor de magias: seção "Poder global" (operações com valores, ordem,
  durações, reversível) e prévia do alcance.
- Peça de magia sem dano não conta mais como agressão (só empurra).
- Testes: teste_poder_global (9). Fotos: 47 Oceano de Cinzas, 47 Aurora do
  Fim, 49 portal no lugar da vila, 50 dentro do Arquipélago, 51 editor.

## Etapa 9 — o que existe (parte B: mundo vivo, invasões, cenas, diretor)

- mundo/vida_mundo.gd (VidaMundo): passo diário para quem não está perto —
  procurar trabalho, mudar de ofício, aposentar, caçador de recompensas,
  treinar devagar, meditar e descobrir função da própria esfera, virar mestre
  (5 funções da esfera e renome 300), largar o crime, migrar (reino infeliz
  ou região destruída), rivalidade, vingança (família e amigos do morto),
  boatos (o que aconteceu perto chega como boato).
- mundo/sociedade.gd: incidentes entre reinos (crimes de gente de fora, fome
  cobiçando o mais rico), guerra com relação ≤ -60, exércitos se gastando,
  conquista de região (reino_em muda), paz; região destruída (3 desabamentos
  no dia); tudo salvo.
- Eventos: 13 gatilhos novos (descobrir, ofício, mestre, título, migrar,
  rivalidade, vingança, guerra, conquista, paz, região destruída, ataque de
  bando, fim de invasão); ação "ondas" (invasão salva no meio, sem duplicar,
  retirada, vitória e derrota com eventos); ação "cena" (interface/
  cena_evento.gd: câmera, faixas, texto, Esc pula, controle volta);
  diretor() de encontros (Registro "encontros": lugar, bioma, hora, estação,
  tempo, peso, chance, intervalo, limite por dia).
- Editor de eventos: seção Encontros. Guardas enfrentam invasores.
- Testes: testes/teste_mundo_vivo.gd (8). Roteiro: invasao.

## Etapa 9 — o que existe (parte A: eventos e missões)

- nucleo/eventos.gd (autoload Eventos): 27 gatilhos (barramento ou
  verificação: área, hora, dia, recorrente, estação, clima, sorte, variável),
  15 condições com E/OU/NÃO e grupos, 29 ações (mensagem, crônica, variável,
  itens, ouro, magia, reputação, clima por horas, hora, aparecer pessoas e
  bichos sem duplicar, missões, porta, pré-fabricado, destruir, chão, som,
  efeito, levar o jogador, mandar em NPC, disparar, agendar, esperar, se,
  chance, repetir, escolha). Fila estável com prioridade, orçamento por
  quadro, profundidade máxima, ids processados, reserva de recurso por quadro
  (a prioridade maior ganha; a outra fica no log como bloqueada), escopos
  (uma vez, por vida, por região, por visita, sempre), intervalo, limite,
  chance, grupo de exclusão, agenda salva, log, modo de teste, validação e
  resumo em português.
- nucleo/missoes.gd: modelos (Registro "missoes") com objetivos ou várias
  saídas, prazo, recompensa única, consequência e falha; 11 tipos de
  objetivo seguidos pelo que acontece no jogo; não duplica.
- interface/tela_escolha.gd (pergunta de evento); TelaConversa avisa
  "conversa"; Inventario avisa "item_ganho" do jogador; Construcao avisa
  "interagiu" e tem definir_porta.
- editores/editor_eventos.gd (aba Eventos): Eventos, Missões, Log e
  variáveis (exportar relatório).
- Testes: testes/teste_eventos.gd (9). Roteiro: editor_eventos.

## Etapa 8 — o que existe (parte D: povoamento, distância e economia)

- editores/gerador_vila.gd (GeradorVila): praça, ruas que viram estradas,
  lotes dos dois lados com a porta para a rua, zonas (centro: taverna,
  oficina, templo; meio: casas; borda: celeiros; entradas: torre e guarita),
  chão nivelado, plantas tiradas, moradores por cama da cultura, região com
  o reino ("<Tamanho> sem nome" se ele não der nome), bichos de fazenda
  mansos. Mesma semente = mesma vila. Ferramenta "Gerar vila" no editor de
  mundo → Pessoas (desfaz tudo de uma vez).
- mundo/populacao.gd: três níveis (perto 110 m com corpo; região até 600 m
  a cada meio segundo; longe de hora em hora), contagem por nível, save com
  equipamento, inventário, ouro, grupo, hostis, facção, reputação etc.
- mundo/sociedade.gd: conflitos_distantes (bando ataca quem mora até 260 m
  do acampamento, só longe do jogador; força pela mesma conta de pontos de
  luta; mortes, ouro levado, crônica, moradores lembram, ânimo do reino).
- dados/lojas (13 modelos do I-17) e dados/servicos (11), gerados por
  ferramentas/gerar/lojas.py. pessoas/loja.gd (modelo pela ficha ou
  profissão, horário, o que compra, reposição sem trazer item raro de
  volta), pessoas/economia.gd (preço com fatores, serviços que só cobram
  quando dá, escolta que acaba no outro dia, destinos de viagem).
- interface/tela_comercio.gd: comprar, vender (só o que a loja aceita) e
  serviços na mesma tela; fechado fora do horário; pilhas juntas.
- Editores: Itens → Lojas e Serviços (editor_lojas.gd); Pessoas → Reinos e
  Leis e crimes (o que é crime em cada reino); a ficha da pessoa escolhe a loja.
- Testes: teste_povoamento (2), teste_simulacao (3), teste_economia (4).
  Roteiros: vila_gerada, economia.

## Etapa 8 — o que existe (parte C: bichos)

- dados/especies/bichos.json e dados/golpes/bichos.json (gerados por
  ferramentas/gerar/bichos.py): as 12 espécies comuns do I-15 e 6 ataques.
- bichos/corpo_bicho.gd (CorpoBicho extends Corpo): monta tronco, pernas com
  joelho, pescoço, cabeça, boca, focinho, bico, orelhas, chifres, crina,
  crista, barba, lã, manchas, cauda, asas e sela; uma malha por articulação
  com cor por vértice. Animações por código para qualquer forma: parado,
  andar (sequência lateral), trotar (diagonais), correr (galope), comer,
  deitado, morrer (tomba de lado), golpes, morder, investir, patada, rugir,
  pulos, nadar, voar, planar. Aliases para as animações das pessoas.
- bichos/bicho.gd (Bicho extends Pessoa): mesma luta, estados, marcas,
  morte; cápsula do tamanho do bicho; voo; montaria (o bicho segue as
  intenções de quem monta); domesticar (alimentar), colher, botar, sela.
- bichos/mente_bicho.gd: fugir, dono e ordens, território, caçar (o bando
  junto), comer a caça, dormir de noite (noturnos ao contrário), bando,
  pastar, vagar, voar; não entra em água funda.
- mundo/fauna.gd: células de 128 m geradas uma vez pelo bioma (densidade da
  espécie), materializa perto (100 m, até 40), salva, filhote a cada 6 dias
  no bando que perdeu bicho, bandos postos pelo criador (bichos_postos).
- Pessoa: _criar_corpo, eh_bicho, fundo_nado, distancia_luta, montar,
  desmontar, estado "montado" (com pose própria em AnimacoesExtras).
- Caçar não é crime; bicho não é testemunha nem lembra; guarda defende gente
  de bicho; bicho do dono que segue fica do lado do dono.
- interface/tela_bicho.gd (F perto do bicho): dar comida, tirar leite,
  tosquiar, ordens, sela, montar. F montado = desmontar.
- editores/editor_bichos.gd (aba Bichos do editor de pessoas) e "Pôr bichos"
  em editor de mundo → Pessoas.
- Itens novos: ovo, leite, lã, pena, sela; receitas: fiar lã, fazer sela.
- Testes: testes/teste_bichos.gd (9). Roteiros de foto: bichos_poses,
  bichos_mundo, editor_bichos.

## Etapa 8 — o que existe (parte B: sociedade)

- dados/reinos (os 7, das culturas; números editáveis), dados/crimes (11).
- mundo/sociedade.gd (Sociedade.atual): simular_dia dos reinos, reino_em pela
  região (campo "reino", escolhido no editor de mundo), crime(autor, tipo,
  onde, vítima) com testemunhas a 25 m (cúmplices não contam), crônica,
  reputação, renome, procurados (crimes, recompensa, multa, última posição
  vista, nível, situação), guardas que viram hostis, recompensa paga uma vez
  na morte ou derrota, pagar_multa, golpe → agressão/ataque a comerciante/
  autoridade, morte → assassinato, bandidos (vira_bandido por necessidade e
  personalidade; grupo "viajantes"; acampamento por prefab), facções salvas.
- pessoas/faccoes.gd: fundar, vontade de entrar, recrutar, sair (desertar),
  dia (salário uma vez por dia; atraso tira lealdade; abaixo de 0.2 deserta),
  tipos, cargos, ordens (livre, seguir, defender, patrulhar, treinar, voltar).
- Mente: ordens da facção entram nas notas; "defender" vai para ordem_pos;
  NPC ambicioso funda facção; bando de 3+ vira facção.
- Construção: abrir baú na casa de outro é furto; danificar é destruição.
- Conversa reorganizada em 4 opções: Conversar…, Negócios… (comerciar, pagar
  a multa ao guarda), Juntos… (companheiro, sincronia, entrar na sua facção),
  Despedir-se.
- interface/tela_faccao.gd (Organização + Procurados), aberta da tela do
  personagem. Roteiro de foto `sociedade`.
- Testes: testes/teste_sociedade.gd (6).

## Etapa 8 — o que existe (parte A: itens)

- dados/itens, loot, receitas: gerados por ferramentas/gerar/itens.py.
- pessoas/inventario.gd (dar, tirar, pilhas, capacidade, equipar com mods
  "equip:<slot>", Marca de item sem dreno, arma na mão, usar, poder de item,
  preço com afinidade), loot.gd, craft.gd, loja.gd.
- construcoes/forma_item.gd (malha por forma), item_no_chao.gd (saco no chão,
  salvo no coletor "itens_no_chao").
- Luta: com arma, o soco vira golpe da arma (dano e alcance do item).
- Conjurador: anel com recarga_mult; Pessoa: botas com queda_leve.
- Mundo: quem morre deixa tudo no chão; baú quebrado espalha o loot.
- Interacao: pegar do chão, cortar árvore (machado) e quebrar pedra (picareta),
  usar estação (forja, bancada, cozinha) abre o craft.
- Telas: inventário (B), comércio (pela conversa), craft. Editor de itens (aba Itens).
- Testes: teste_itens.gd (8). Roteiro: itens.

## Etapa 7 — o que existe (parte 2)

- dados/falas/banco_2100.json (importado do banco dele, IDs iguais) e
  dados/falas_meta; pessoas/falas.gd (voz, cultura de origem, contexto,
  requisitos viram verificações, sem repetir, notícia só do que sabe).
- interface/tela_conversa.gd (4 opções em árvore: conversar sobre o lugar →
  notícia, vida, magia, voltar; comerciar ou sincronizar; venha comigo ou
  pode ir; despedir-se). Interacao: F perto de NPC abre a conversa.
- pessoas/companheiros.gd (até 3, a pessoa decide), pessoas/sincronia.gd
  (mesma esfera, afinidade 60, +35% nos atributos de luta, ataque junto,
  acaba por distância, desmaio ou morte, quem sobra fica abalado 30 s; NPCs
  sincronizam sozinhos na luta), afinidade de quem luta junto.
- pessoas/renome.gd (faixas, feito repetido rende menos, reputação por reino,
  títulos de dados/titulos), ligado a morte e descoberta pela Crônica.
- Balões de fala nas conversas entre NPCs (Mente._falar_alto).
- editores/editor_pessoas.gd (aba Pessoas do F2): Pessoas (Aparência,
  Identidade, Comportamento, Habilidades, Equipamentos, Marcas, Rotina, Renome
  e legado), Culturas (com prévia de 5 perfis), Personalidade (distribuições
  com histograma), Falas (busca e edição), Profissões, Espécies.
- Testes: teste_conversas.gd (7). Roteiros: conversa, editor_pessoas.

## Etapa 7 — o que existe (parte 1)

- dados/personalidade (12 traços com média/desvio), necessidades, profissoes, especies.
- pessoas/mente.gd (Mente: _pontuar, _decidir com histerese, destinos com
  reserva, rota com portas, desvio quando preso, dormir deitado na cama,
  conversar a dois, meditar de verdade, treinar no boneco, diagnostico()).
- pessoas/memoria.gd (lembrar, testemunhas, contar como boato), Relacoes
  (afinidade, ligar, esquecer_um_dia), Cronica cria memórias de quem viu.
- mundo/populacao.gd (perto com corpo, longe como registro, salva o que muda),
  mundo/moradores.gd (uma pessoa por cama, família, ofício pelo lugar de trabalho).
- Pessoa sobe degraus de até 0,7 m (_subir_degrau). Terreno cria colisão das
  âncoras mesmo sem câmera.
- Editor: grupo "Pessoas" (editores/ferramentas_pessoas.gd). Jogo: F3 mostra
  o que cada um faz e por quê (interface/interacao.gd).
- Testes: teste_pessoas_vida.gd (8). Roteiro: vila_viva (projeto "fotos_vila").

## Etapa 6 — o que existe

- dados/modulos, materiais_construcao, prefabs: gerados por
  ferramentas/gerar/modulos.py (rodar: python3 ferramentas/gerar/modulos.py .).
- construcoes/forma_peca.gd (malha e colisão das partes, cache), peca_construcao.gd
  (vida, dano por tipo, fogo, porta, luz, placa, armadilha), construcao.gd
  (suporte por vizinhança, desabamento, loot uma vez, conexões, estado salvo,
  reservas, de_prefab), destroco.gd (queda barata sem corpo rígido),
  destruicao.gd (dano em área, árvores, peça no caminho de projétil).
- Magia: explosão e projétil acertam construções (peca_explodir, peca_lancar).
- Mundo: nó Construcoes, Registro "construcoes", coletor "construcoes".
- Editor: grupo "Construir" (editores/ferramentas_construcao.gd).
- Jogo: interface/interacao.gd (tecla F: abrir, dormir, sentar, acender, alavanca).
- Testes: teste_construcoes.gd (8). Roteiro: construcoes (PARTE=a|b), projeto "fotos_construcao".

## Etapa 5 — o que existe (parte 2)

- Biomas: dados/biomas/base.json (16 da lista dele); DadosTerreno.clima_em,
  pesos_naturais, pesos_bioma (pintado em células de 4 m, mapa_bioma,
  biomas.bin), mistura_bioma, bioma_em, sortear_bioma; a malha leva a cor da
  grama em UV/UV2 e o chao.gdshader tem modos de ver (temperatura, umidade,
  biomas, curvas). Natureza e capim usam o bioma.
- Rios: mundo/rio.gd (curva Catmull-Rom, nível que só desce, faixa com
  cachoeira), PincelTerreno.leito, Mundo.agua_em (nível, corrente, fluido),
  nado com corrente. Fluidos: dados/fluidos (água, lava, ácido, mágico).
- Clima: mundo/clima.gd (sorteio por bioma, região fixa, mundo fixo, prévia
  no editor, molhado, neve que acumula, vento, chuva/flocos, relâmpago,
  estações). Som: mundo/som_ambiente.gd + sons em laço sintetizados em Sons.
- Materiais do chão: dados/materiais_chao; Mundo.chao_em (velocidade, som do passo).
- Mapas: ImagemMundo.topografico e mapa_clima (biomas, calor, umidade) na
  janela "Mapa" do editor; salva PNG no projeto.
- Perigos: Mundo.perigos_em (frio, calor) na fome e na estamina.
- Fotos do editor usam o projeto "fotos_editor" (o principal não muda).
- Testes: teste_editor_mundo.gd (15). Roteiro: editor_mundo2 (PARTE=a|b|c).

## Etapa 5 — o que existe (parte 1)

- editores/editor_mundo.gd (EditorMundo, aba Mundo do F2): SubViewport com o
  próprio Mundo, câmera livre (botão direito gira, WASD/Q/E, Shift, roda),
  "Vista de cima" (tira a névoa: Ceu.fator_nevoa), cursor em anel, barra de
  estado (posição, altura, inclinação, pedaço, lugar).
- mundo/pincel_terreno.gd: elevar, abaixar, suavizar, nivelar, terracear,
  ruído, erodir; pintar grama/terra/pedra/areia/neve; estrada; registro de
  desfazer (Comandos.registrar). Zonas intocáveis = regiões com "intocavel".
- mundo/natureza.gd: pincel(tirar/devolver) e reverter_pincel.
- mundo/lago.gd + Mundo.nivel_agua (nadar em lago); Registro "lagos",
  "regioes", "estradas".
- Projeto.info: hora_inicial, calendario, clima (nublado, nevoa), nivel_mar.
- Testes: teste_editor_mundo.gd (6). Roteiro: editor_mundo (PARTE=3 só a vista de cima).

## Etapa 4 — o que existe

- Peças novas: Marcar, Esperar, Tempo, Portal, Trocar lugar, Gravidade,
  Invocar, Anular, Ambiente; condições em todas as peças (E/OU/NÃO) e limite
  de 300 peças por magia.
- magia/marcas.gd (MarcasPessoa: na ficha "marcas", mods por fonte
  "marca_<uid>", dreno do criador, gatilhos, aura, Fênix, espelho, absorver),
  magia/marca_lugar.gd (salva no coletor "marcas_lugar").
- magia/meditacao.gd + interface/tela_meditacao.gd (tecla T).
- Estados de mente com vontade; Relacoes.lider (invocados e controlados).
- Tempo: PecaTempo.zonas (projéteis consultam), Relogio.locais.
- Testes: teste_marcas.gd (10). Roteiro de fotos: etapa4 (PARTE=…).

## Etapa 3 — o que existe

- Dados: dados/pecas/pecas.json (11 peças com os parâmetros que o editor
  mostra), dados/estados/base.json, dados/magias/*.json (24 magias).
- magia/magias.gd (normalizar, senha = tipos das peças em ordem, validar,
  alcance, dano estimado, ícone), magia/instancia_magia.gd (o executor: grupos
  "depois/junto/ao_acertar", ramos por projétil, acertar, curar, cratera,
  efeito global, tremor; listas estáticas de projéteis, feixes e barreiras para
  choques), magia/peca_magia.gd + magia/pecas/*.gd.
- Visual: magia/visual_magia.gd (presets, explosão em camadas, anel no chão,
  círculo mágico, raio elétrico, coluna), nucleo_magia.gd, rastro_magia.gd e
  os shaders em magia/shaders (todos os aditivos sem névoa).
- pessoas/conjurador.gd (magias conhecidas, barra, recarga, custo que gasta
  vida, carregar segurando, interromper), magia/estados.gd.
- Jogador: teclas 1 2 3 4 Q E R; K abre TelaGrimorio. NPC: ControleIA._usar_magia.
- Editor: editores/editor.tscn (abas; Magias pronto), editor_magias.gd,
  previa_magia.gd (arena da prévia com o mesmo executor). Menu "Editores" e F2.
- Arena: aprende todas as magias, "Inimigo que usa magia", "Magia sem custo".
- Roteiros de foto: magia (MAGIA_SO=parte), explosao, editor.

## Etapa 2 — o que existe

- Luta (pessoas/luta.gd + dados/golpes): soco em combo de 4, chute 1–2 que
  empurra e pode desequilibrar, empurrão, defender (C) e aparar na hora certa,
  esquiva com invencibilidade, hitstop, faíscas e sons. Animações de chute,
  guarda e meditar feitas por código (animacoes_extras.gd).
- Evolução: XP e nível (xp_para = 100·nível^1,5) e treino por uso. Idade em
  faixas (crianças lutam, mais fracas e menores, e crescem).
- Derrota: caído 25 s; bater em quem está caído mata. A IA (controle_ia.gd)
  decide pela personalidade (coragem, crueldade, agressividade). Jogador
  morto → crônica guarda a vida → tela para criar outra pessoa ou escolher
  entre 5 do mesmo nível.
- Fome: ficha["fome"] 0..100, Pessoa._fome / comer (jogador e NPC iguais).
- HUD novo (interface/hud.gd): retrato 3D com moldura, nível, estandarte da
  esfera, barras inclinadas com ícones, coxinhas, bússola, dia/estação/hora,
  minimapa redondo (+/−, M, pessoas, missões), objetivos, atalhos I B K M
  (BotaoLosango) e emblema T. Ícones gerados por ferramentas/gerar_icones.py.
- Telas por cima do jogo (TelaJogo pausa o mundo): TelaMapa (névoa do que foi
  explorado: mundo/exploracao.gd + shader; imagem do mundo pintada numa
  thread: mundo/imagem_mundo.gd), TelaDiario, TelaPersonagem.
- Missoes (autoload): lista, seguir, avançar objetivos, marcas na bússola.
  As missões do mundo chegam na etapa 9.
- Carregar: TelaCarregando (esferas girando, barra, dica) e
  assets/splash.png no lugar da tela da Godot (ferramentas/gerar_splash.py).
- Testes: 32. Roteiros de fotos: arena_luta, morte, hud, mapa.
- ferramentas/checar_scripts.gd compila todos os scripts (rodar depois de mexer).

## Etapa 1 — o que existe

- Autoloads: Config (teclas remapeáveis, gráficos, tema escuro com dourado,
  fontes Cinzel e Inter), Registro (definições por ID, base + projeto, quem
  usa, validar), Barramento, Comandos (desfazer/refazer/transação), Relogio
  (dia, calendário, estações, claridade, escalas locais), Projeto (mundos,
  save atômico, backups, coletores), Sons (sons sintetizados + músicas),
  Fotografo (roteiros de fotos).
- Mundo: DadosTerreno (altura por semente + deltas por pedaço, pintura com
  sinal, salvar/carregar em gzip), Terreno (LOD 1/2/4/8 m em threads, saias,
  colisão perto das âncoras), Natureza (plantas do Registro por pedaço,
  removidas salvas), Capim (MultiMesh em volta da câmera), Agua, Ceu (céu por
  shader, sol, lua, estrelas, nuvens, névoa).
- Pessoas: Corpo (Quaternius montado por peças, cabelo tingido, cabeça na
  camada 20), Atributos (base, modificadores por fonte, recursos), Pessoa
  (andar, trotar, correr com estamina, pulo, esquiva com invencibilidade,
  nadar, energia que gasta vida), CameraOmbro (ombro, mira, 1ª pessoa,
  tremor), ControleJogador.
- Interface: menu principal (continuar, novo mundo, abrir, configurações),
  jogo, HUD (retrato, barras, minimapa com chão real, barra 1 2 3 4 Q E R,
  poções Z X, mira), pausa, configurações (teclas, gráficos, som,
  acessibilidade).
- Testes: 18 (núcleo, terreno, pessoa). Roteiro de fotos `etapa1`.

## Notas técnicas

- MultiMesh com custom data não funciona no Compatibility: a variação de cor
  por instância é calculada no shader pela posição.
- Cor de vértice nos shaders próprios vem em sRGB: converter com pow 2.2.
- SpringArm3D posiciona a câmera; não mexer em camera.position na 3ª pessoa.
- decompress_dynamic só aceita gzip/deflate.
- O misturador de animação reseta para a pose de descanso os ossos sem trilha:
  animação feita por código precisa de trilha para todos os ossos.
- Com o jogo a ~1 fps (xvfb), o tempo do jogo anda mais devagar que o real:
  roteiros de foto esperam com Fotografo.esperar_seg (tempo de jogo).
- Projéteis andam muito por quadro quando o jogo fica lento: colisão sempre
  pelo segmento do quadro (alvos_no_segmento), nunca só pelo ponto.
- Materiais aditivos precisam de fog_disabled, senão a névoa clareia tudo.
- O minimapa é uma câmera de cima com ambiente próprio (sem névoa; luz que
  sobe à noite). O mapa do mundo é uma imagem pintada, não uma câmera.
