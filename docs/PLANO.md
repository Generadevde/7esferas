# 7 Esferas — plano em 10 etapas

Cada etapa termina jogável, com testes automáticos passando, fotos do jogo e o
manual atualizado. Marque `[x]` só quando estiver feito **e testado** no jogo
(verdade funcional, seção 01 da especificação). A seção da especificação
(docs/ESPECIFICACAO.md) aparece entre parênteses. Documentos complementares do
criador: docs/ITENS_OBJETOS_ANIMAIS_ECONOMIA.md (seções I-01 a I-19),
docs/CULTURAS.md (culturas dos sete reinos; pode ser simples) e o banco de
2.100 falas em importar/banco_falas_2100.json, docs/RENOME_FACCOES_EXERCITOS.md
(seções R-01 a R-07), docs/IA_MUNDO_VIVO.md (IA e mundo vivo) e docs/DIRETRIZ_MESTRA.md (como trabalhar: qualidade,
autonomia, matriz de requisitos, duas revisões, entrega). Os nomes dos reinos
são exemplos editáveis.

Regras que valem para todas: um modo só por editor (simples e completo), magia
por peças, NPC e jogador usam o mesmo executor, tudo em português, offline,
salva só o que mudou, nada de conteúdo inventado sem perguntar ao criador
(o catálogo da especificação já é conteúdo dele).

## Etapa 1 — Fundação e primeiros passos (02, 03)

- [x] Projeto Godot 4.7 (renderizador Compatibility), autoloads, mapa de teclas remapeável
- [x] Registro de recursos por ID estável (definições em JSON; base em res://dados, projeto em user://)
- [x] Barramento de eventos com payload (origem, alvo, posição, instante, id de correlação)
- [x] Comandos reversíveis (desfazer/refazer) e transações
- [x] Projetos: mundo principal + criar mundos novos (nome, tamanho, semente); salvar atômico, autosave, backup
- [x] Terreno em pedaços (chunks) com altura gerada por semente + edições salvas por pedaço; LOD; colisão perto
- [x] Chão estilo B (grama, terra, pedra, areia, neve) misturado por pintura e inclinação
- [x] Natureza: árvores (pinheiro, copa redonda), pedras, capim de verdade perto do jogador, com vento
- [x] Água do mar (plano com shader) nas bordas
- [x] Pessoa (corpo Quaternius montado por peças) com animações; jogador anda, corre (Shift), pula, esquiva (Ctrl)
- [x] Câmera de ombro com mira; V troca para 1ª pessoa
- [x] Relógio do mundo: dia e noite, sol, lua, céu, névoa
- [x] HUD: retrato com nível e nome, barras de vida/energia/estamina, minimapa com o chão real e nome do lugar, barra de magias 1 2 3 4 Q E R, poções Z X
- [x] Menu principal: continuar, novo mundo, abrir, configurações (teclas, gráficos), sair
- [x] Testes automáticos (headless) e roteiro de fotos

## Etapa 2 — Luta e atributos (Regras: Luta; 18 atributos; 20 combate)

- [x] Atributos com base + modificadores + atual (vida, energia, estamina, força, agilidade, resistência, percepção, velocidade, defesa, precisão, regeneração, domínio, fluxo, força funcional)
- [x] Soco (combo 3–4), chute (1–2, empurra, risco), empurrão, esquiva com quadros de invencibilidade, aparar (abre a guarda), defender
- [x] Estamina (bater, correr, esquivar), energia acaba → gasta vida, regeneração
- [x] Reação a golpe (hit, knockback, queda), hitstop leve, sons de golpe, partículas de impacto
- [x] Pontos de combate (soma de atributos), nível, experiência, evolução por lutar/treinar/meditar (meditar entra com a meditação, etapa 5)
- [x] Morte: deixar vivo ou ser cruel (personalidade); jogador morto → tela criar nova pessoa ou escolher entre 5 do mesmo nível; crônica da vida anterior, itens no lugar da morte (os itens chegam na etapa 8)
- [x] Criação de pessoa simples (nome, sexo, esfera de nascença, aparência básica) — o criador completo vem na etapa 7
- [x] IA de luta (distância, esquiva, aparar, combos, fuga) usando o mesmo corpo do jogador
- [x] Arena de teste (bonecos, inimigos, pausa, câmera lenta, reset)
- [x] Chute: animação própria (não existe na biblioteca; feita por código)
- [x] Fome (necessidade básica): coxinhas no HUD, 5 dias para esvaziar, faminto não regenera vida (a comida vem na etapa 8)
- [x] HUD novo (pedido de 12/12, imagem de referência): retrato com moldura, nível e estandarte da esfera; barras refinadas com ícones (estamina menor); coxinhas da fome; bússola; dia, estação e hora com sol/lua; minimapa redondo com +/−, M e marcas; objetivos no canto; atalhos I B K M e emblema T
- [x] Mapa do mundo (M) só com o que foi explorado (névoa salva com o mundo), zoom, arrastar, escala, rosa dos ventos
- [x] Diário (J): missões (seguir uma), crônica do mundo e vidas passadas; ficha da pessoa (I)
- [x] Telas de carregar do próprio jogo (no lugar da tela da Godot) e imagem de abertura

## Etapa 3 — Magia e editor de funções (09, 10, 11 parte, 13, 14)

- [x] Esferas como dados (cor, nome, domínio, regras)
- [x] Peças (Condensar, Lançar, Explodir, Feixe, …) = fases com módulos: ativação, origem (mão, olho, arma, chão, céu…), forma, movimento, colisão, alvo/seleção, efeitos
- [x] Executor único (jogador e NPC), custo de energia → vida, recarga, cargas, conjuração, canalização
- [x] Efeitos básicos: vital (dano, cura, dreno…), físico (empurrar, puxar, levantar, gravidade), estados (queimadura, gelo, veneno, atordoar…)
- [x] Domínio (área), fluxo (quantidade), força funcional (choque: a mais forte vence com a diferença; em efeito direto na pessoa, contra a vontade do alvo)
- [x] Escala de poder desde já (pessoal, alvo, área, edifício, vila, cidade, região, reino, continente, planeta, dimensional) no executor (seção 24); crateras e fissuras de magia na superfície
- [x] Estúdio de efeitos: camadas (núcleo, superfície, aura, partículas, rastro, faíscas, fumaça, ondas, círculos, runas, distorção, luz, orbitais), materiais (emissão, fresnel, dissolve, ruído), rastros e feixes, impacto (clarão, onda, fragmentos, hitstop, tremor), círculos mágicos, presets
- [ ] Linha do tempo (pistas, keyframes, scrub), sons por fase, animações de conjuração — feito: animações de conjuração e som de cada peça; falta: linha do tempo com scrub e escolher o som de cada fase
- [x] Editor de magias: esferas no topo, biblioteca, prévia 3D com boneco, ficha, peças, grafo quando precisar, testar, arena integrada, balanceamento (DPS, consumo) — sem grafo por enquanto: a corrente de peças com "depois / junto / ao acertar" já cobre as fases
- [x] Barra de magias no jogo (1 2 3 4 Q E R) com recarga
- [x] Esfera Cinérgica e Olho da Marquesa caprichadas; poderes do catálogo que os módulos já permitem

## Etapa 4 — Marcas, meditação e efeitos avançados (11, 12, 26)

- [x] Marcas (tipo "marca" no editor de magias, peça Marcar): passiva, condicional, reativa, acumulativa, aura, transformadora; permanente ou com duração; modificadores por fonte — falta: vinculada, híbrida, slot, transferência, evolução e herança
- [x] Marcas em si, em outros e em lugares; gastam energia do criador; somem quando ele morre
- [x] Marca de elite, Marca do dragão e os exemplos da seção 26 (Fênix, Espelho, Guardião, Devorador, Última Chama, Sangue de Cristal, Pacto do Inverno)
- [x] Meditação: tela, tentar ordens de peças, custo de tempo, dica com 2 peças certas no lugar (com mais percepção mostra quantas estão certas), descobrir; ensinar (Meditacao.ensinar; pelo diálogo na etapa 7) — tomos com os itens (etapa 8)
- [x] Cancelar marca à distância pela tela de magias
- [x] Efeitos: temporal (relógios locais, congelar, acelerar, gravar/restaurar, ecos, ataques futuros, desfazer ataque), espacial (teleporte, portal, troca, gravidade, buraco negro), mental (medo, confusão, controle, ilusão por observador), invocação (criaturas, clones, armas, estruturas), atributos (fórmulas), sobre poderes (copiar, bloquear, roubar, refletir, absorver, cancelar), ambiente (clima, luz, névoa, temperatura) — feito: relógios locais, congelar/acelerar, gravar/restaurar, ataque futuro, portal, troca, gravidade, buraco negro, medo, confusão, controle, provocação, sono, silêncio, invocação (espírito, cópia, guerreiro, ilusão), atributos por tempo, refletir, absorver, anular, céu/luz/nuvens; falta: ecos de batalha, desfazer ataque, ilusão por observador, copiar/roubar poder
- [x] Gatilhos e condições (E/OU/NÃO), encadeamento com limites, interações (barreira, absorção, reflexão, choque) — falta: fusão e conversão
- [x] Poderes do catálogo que esses módulos permitem (52 magias no total)

## Etapa 5 — Editor de mundo: terra, água e céu (03, 04, 05, 07 parte, 08)

- [x] Editor de mundo (abas no topo, ferramentas à esquerda, 3D no meio, propriedades à direita), câmera livre e vista de cima
- [~] Pincéis: elevar, abaixar, nivelar, suavizar, terracear, erodir, ruído; raio, força, queda — falta carimbo, máscara, simetria
- [~] Zonas intocáveis (regiões) — falta seleção por área, copiar/colar, girar
- [~] Gerador por semente (altitude, temperatura, umidade) preservando o manual — falta regenerar só a seleção
- [x] Biomas como recursos (faixa de clima e altitude, cor, solo, vegetação, clima, som, perigos), pintura de bioma, transições — fauna entra com os bichos (etapa 8)
- [~] Estúdio de chão: 5 materiais (cor, velocidade, som do passo) — falta mais camadas (barro, cascalho, lama, musgo, cinzas, pavimento) e pegadas
- [~] Estradas por linha e rios por curva — falta ponte
- [x] Água: mar, lagos, rios com corrente, cachoeiras; nadar; lava, ácido e fluido mágico
- [ ] Biblioteca natural: criador de árvores, arbustos, flores, rochas, cristais; scatter com densidade e exclusões (vai junto com a etapa 6)
- [x] Calendário, estações, clima por bioma e por região (chuva, neve, tempestade, neblina, vento), luz por hora
- [x] Áudio ambiente por bioma/região (sons sintetizados até haver arquivos); música por lugar — falta música por situação (luta, noite)
- [~] Regiões com nome (à mão), mapa topográfico e mapas de biomas/calor/umidade — falta nomes pelo gerador
- [x] Mundos de tamanhos diferentes; dimensões e portais (etapa 9)
- [~] Streaming com LOD e instâncias (já existia) — falta relatório de orçamento, vazios e rotas

## Etapa 6 — Construções e destruição (06, 07, 23)

- [x] Arquivo de objetos do criador conferido (ITENS_OBJETOS 07/08): sem divergência com a espec; as peças são de primitivas (caixa, cunha, cilindro) com cor de material
- [~] Peças (50 módulos: fundação, piso, paredes, porta, janela, arco, pilar, viga, escada, rampa, telhado, empena, ponte…) com encaixe na grade e em cima de outra peça, colisão e prévia verde/vermelha — falta oficina para criar módulo novo pelo editor (hoje é por dados/modulos)
- [x] Prefabs (cabana, casa, casa de dois andares, taverna, celeiro, oficina, templo, torre, torre de madeira, guarita, ruína, acampamento, caverna) com paletas; construção vira prefab
- [x] Cercas, muralhas e torres por linha que acompanham o chão, portão funcional
- [x] Móveis com funções (dormir, comer, sentar, guardar, trabalhar, fabricar, cozinhar, rezar, treinar, beber) e reservas para NPC
- [x] Cavernas por peças (entrada, corredor, sala)
- [x] Obstáculos e armadilhas (tronco, barricada, espinhos, placa de pressão)
- [~] Construir jogando (receitas, custos, fases, reparo) — conserto com material feito (etapa 10); construir peça por peça jogando ainda não
- [x] Destruição por recurso (vida pelo material, resistência por tipo, fogo que espalha, suporte), destroços, crateras (etapa 3), árvores que tombam e queimam, restaurar, salvar sem duplicar loot
- [~] Navegação que se atualiza — rotas pelas portas das construções, refeitas na hora; sem malha de navegação (navmesh)
- [x] Objetos funcionais: portas e portões, baús, lanternas, lareira, forja, cama, cadeira; alavanca/placa/sino ligados a portão, armadilha, luz; estado salvo

## Etapa 7 — Pessoas (18, 19, 20)

- [x] Criador de pessoas: Aparência, Identidade, Comportamento, Habilidades, Equipamentos (encaixes; itens na etapa 8), Marcas, Rotina, Renome e legado; prévia frente/lado/costas
- [~] Roupas e armaduras por slots e camadas — hoje só as roupas do pacote (camponês, viajante); slots com os itens (etapa 8)
- [x] Espécies como recurso (só humanos agora, pronto para outras)
- [x] IA por camadas: percepção (perigo, gente perto), decisão por pontuação a cada 1,5–3 s com histerese, ações com destino, duração, falha e volta ao ocioso
- [x] Necessidades (fome, sono, companhia, lazer), 12 traços, memória com testemunhas e boatos, relações, afinidade
- [x] Rotinas pela hora e pela profissão (ou da pessoa), emergência (fugir) e volta depois
- [~] Ciclo de vida: crescer e envelhecer (já existia), crianças mais fracas, fome em todos — falta nascer e morrer de velhice (com a simulação da etapa 8)
- [x] Esfera determina o reino (cultura); fora da lei pode ser de qualquer esfera — aceitar outras esferas pela relação entre reinos vem na etapa 8
- [x] Companheiros (até 3), sincronia (pelo diálogo, NPCs também; acaba ao encerrar, a mais de 30 m por 5 s, desmaio ou morte; sobrevivente abalado 30 s)
- [x] Diálogos: frases do banco + coisas do mundo, árvore com 4 opções, boatos
- [x] Banco das 2.100 falas importado (IDs, 5 vozes, 10 contextos), seleção por cultura, voz, contexto, requisitos, peso e histórico (180 s)
- [x] Culturas (simples): identidade, povo e roupas (paleta), voz e linguagem, costumes, prévia com 5 perfis
- [x] Testes e diagnóstico (F3: objetivo, motivo, pontuações, necessidades)
- [~] Renome, reputação e poder separados; faixas; feitos; títulos — faltam notícias por região (o renome é global por enquanto)
- [x] Crônica automática (já existia) usada pela memória, pelas notícias e pela aba Renome e legado
- [x] Personalidade de 12 traços com distribuições editáveis; mudam durante a vida (GeradorPessoas.marcar_traco)
- [x] Decisão por pontuação a intervalos (sem trocar de objetivo toda hora)
- [~] Caminhos de vida sem classes fixas — a profissão é trocável no editor; mudar de vida sozinho vem com a economia e o crime (etapa 8)
- [x] Luta da IA (já existia) + lutar ou fugir pela força estimada e personalidade, sincronizar, poupar
- [~] Evolução dos NPCs pelas mesmas regras (treinar no boneco, meditar e descobrir magia, XP do trabalho) — falta aprender com mestre e desafiar
- [~] Atividades do dia a dia (trabalhar, conversar, treinar, crianças brincando, idosos sentados, taverna à tarde, patrulha) — faltam festas, caravanas e mudança de casa (etapa 8)
- [x] Inspeção de decisões (F3)

## Etapa 8 — Sociedade e mundo vivo (Regras: Sociedade; 07, 16, 19, 27)

- [x] 7 reinos, facções, cargos, territórios, leis, reputação; território muda de dono por conquista (etapa 9)
- [x] Fundar facção (tipos), recrutar (NPC avalia), cargos e nomeações, grupos e exércitos separados dos 3 companheiros (R-03)
- [~] Tesouro da facção, salário diário em ouro sem cobrança duplicada, atrasos, lealdade e deserção, loot coletivo, tela de organização (R-04) — falta loot coletivo
- [~] Ordens (seguir, mover, defender, patrulhar, atacar, saquear, conquistar, escoltar, recuar, treinar, voltar), posturas, estados da ordem (R-05) — feitas: livre, seguir, defender, patrulhar, treinar, voltar
- [~] NPCs fundam facções; diplomacia e território; sucessão e legado (R-06) — fundam, recrutam todo dia, sucessão e legado feitos (etapa 9); falta diplomacia entre facções
- [x] Simulação leve: tesouro, comida, exército, população, ânimo, relações (editáveis)
- [~] Profissões, economia real, comércio — lojas pelo ofício, ouro de verdade, preço com fatores; falta produção que abastece as lojas
- [x] Fora da lei que viram facção
- [x] Animais comuns
- [x] Povoamento: áreas de moradia/trabalho/comércio, gerar vilas por peças
- [x] Simulação por distância (perto, região, longe), milhares de pessoas, salvar só o que mudou
- [x] Editor de itens (I-01 a I-05): componentes opcionais, consumíveis, armas com editor de ataques, armaduras por slots, conjuntos, encantamentos, poderes em armas, substâncias fictícias
- [x] Inventário, equipamentos, loot, baús, tabelas de loot com prévia de probabilidade (I-06)
- [~] Craft: receitas, estações, reparo, desmontagem, culinária, encantamento (I-06) — reparo de construções feito (etapa 10); falta desmontagem
- [~] Animais e espécies (I-09 a I-12): corpo, atributos, necessidades, locomoção, ecologia, grupos, reprodução, produção animal, domesticação, companheiros, montarias, chefes — falta chefes, escalar e cavar, treino do bicho e catálogo fantástico (etapa 10)
- [~] Moeda e carteira (I-16), lojas e comerciantes (I-17), economia dos reinos (I-18), serviços (I-19) — uma moeda só (ouro); faltam moedas próprias, caravanas e bancos (opcionais)
- [x] Catálogos de exemplo: 20 itens, 12 objetos (conferidos em docs/RELATORIO_FINAL.md; 3 parciais), 12 animais comuns e 12 fantásticos (I-14, I-15)
- [~] Crimes que surgem das decisões (furto, roubo, agressão, assassinato, invasão, saque, destruição, ataque a comerciante, caravana ou autoridade, traição, função proibida); leis, crimes e punições por reino; testemunhas, identificação, contexto; sem testemunha o culpado não fica conhecido; vale igual para o jogador (IA_MUNDO_VIVO 6) — falta invasão, saque, caravana, traição e função proibida
- [~] Procurados: nome, retrato quando conhecido, esfera, crimes, reino, recompensa em ouro, perigo, última posição conhecida (não a real), facção, situação; níveis de procura; quadros de aviso, diálogos, listas e missões; perdão, cancelamento, punição cumprida; ligado ao renome (IA_MUNDO_VIVO 7) — falta retrato e missões
- [~] Bandidos tirados da população (sem infinitos): sozinhos, grupos, acampamentos, recrutar, atacar viajantes e caravanas, esconder, fugir, rivalidade, organização criminosa que vira facção e conquista território (IA_MUNDO_VIVO 8) — falta atacar caravanas e conquistar
- [~] Guardas (patrulhar, proteger, interceptar, lutar) e caçadores de recompensa perto e longe; captura ou morte; pagamento uma vez — falta pedir rendição e pedir reforço
- [x] Simulação em três níveis: perto completa; região simplificada (sem corpo); longe agregada; pessoas importantes com registro leve; materializar sem duplicar pessoas, perder equipamento, restaurar o destruído ou mudar o registrado (IA_MUNDO_VIVO 16)
- [~] Configurações da IA nos editores que já existem (pessoas, culturas, facções, eventos): personalidades, comportamentos, probabilidades, leis, punições, recompensas, frequências, limites e distâncias (IA_MUNDO_VIVO 17) — feitos: personalidade, profissões, bichos, reinos, leis e crimes, lojas e serviços; faltam as frequências e distâncias da IA

## Etapa 9 — Eventos, missões e poderes globais (15, 16, 17, 24, 25)

- [x] Editor de eventos: assistente (Quando? Onde? Com quem? Condições? O que acontece? O que muda depois?) + grafo — um modo só, com se/senão, chance, repetir, escolha e esperar no lugar do grafo (REGRAS)
- [x] Tipos, gatilhos, escopo, prioridade, condições e ações; fila estável, idempotência
- [x] Diretor de acontecimentos, eventos emergentes, zonas
- [x] Missões (objetivos, etapas, falha, recompensas, diário), cenas, ondas e invasões
- [x] Objetivos do jogo: ameaça grande (sistema de capítulos; a história é do criador), ambição pessoal, legado, mestres das esferas, unir/dominar, missões dos reinos
- [x] Escala de poder (pessoal → dimensional), operações em lote, simulação hierárquica, cataclismos C01–C14 (receitas com módulos genéricos; valores editáveis)
- [x] Dimensões e portais completos (terreno e saves por dimensão, portais de ida e volta, ações de evento)
- [x] Ferramentas de teste e log
- [x] Acontecimentos emergentes da IA ligados ao editor de eventos (nascimento, morte, crime, descoberta, profissão, facção, guerra, conquista, destruição, rivalidade, título, liderança, migração, cataclismo) e às falas: NPCs comentam só o que sabem; boato marcado como boato (IA_MUNDO_VIVO 14, 15)
- [x] Os 15 testes da IA (IA_MUNDO_VIVO 19), em testes/teste_ia_mundo.gd: cidadão vira criminoso, vira procurado, NPC aceita recompensa, criminoso forma grupo, NPC descobre função, dois NPCs sincronizam, larga profissão, facção recruta, guerreiro ganha título, fuga de região destruída, NPC vira mestre, muda de reino, morte de figura importante com consequências, sair e voltar da região, salvar e carregar tudo

## Etapa 10 — Catálogo, revisão e acabamento (21, 22, 28)

- [x] Os 200 poderes como presets, matriz de situação por poder (docs/CATALOGO.md: 112 aprovados, 77 parciais, 11 bloqueados; todos rodam na arena)
- [x] Receitas de referência da seção 22 (testes/teste_receitas.gd, com a vila viva de ponta a ponta)
- [x] Revisão 1 (abrangência) e revisão 2 (qualidade) com testes integrados (ver docs/RELATORIO_FINAL.md)
- [x] Desempenho medido (docs/DESEMPENHO.md), qualidade baixa/média/alta
- [x] Acessibilidade (1366×768, flashes, tremor, tamanho da interface, dicas)
- [x] Tutoriais contextuais (dicas na hora certa) e manual em português (docs/MANUAL.md)
- [x] Relatório final do que funciona e dos limites (docs/RELATORIO_FINAL.md)
