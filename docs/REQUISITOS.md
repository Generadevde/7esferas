# Matriz de requisitos

Pedida na DIRETRIZ_MESTRA. Cada linha: o que foi pedido, de onde veio, onde
está no código, o estado e a prova. Estados: **feito** (testado rodando),
**parcial** (funciona, falta parte que depende de outra etapa), **falta**.
Provas: `teste:` = teste automático (testes/), `foto:` = roteiro de fotos
(ferramentas/roteiros/).

## Etapa 1 — Fundação

| ID | Fonte | Requisito | Código | Estado | Prova |
| -- | ----- | --------- | ------ | ------ | ----- |
| E1-01 | ESPEC 02 | Teclas remapeáveis, salvas | nucleo/config.gd | feito | teste: teste_nucleo; tela Configurações |
| E1-02 | ESPEC 02 | Registro por ID estável (base + projeto), quem usa, validar | nucleo/registro.gd | feito | teste: teste_nucleo |
| E1-03 | ESPEC 02 | Barramento de eventos com payload e correlação | nucleo/barramento.gd | feito | teste: teste_nucleo |
| E1-04 | ESPEC 02 | Desfazer/refazer e transações | nucleo/comandos.gd | feito | teste: teste_nucleo |
| E1-05 | ESPEC 03 | Mundos (principal + novos), save atômico, autosave, 3 backups | nucleo/projeto.gd | feito | teste: teste_json_estragado_usa_backup |
| E1-06 | ESPEC 03 | Terreno em pedaços, LOD, colisão perto, edições salvas | mundo/dados_terreno.gd, terreno.gd | feito | teste: teste_terreno; foto: etapa1 |
| E1-07 | REGRAS (estilo B) | Chão grama/terra/pedra/areia/neve | mundo/chao.gdshader | feito | foto: etapa1 |
| E1-08 | ESPEC 03 | Árvores, pedras, capim com vento | mundo/natureza.gd, capim.gd | feito | foto: etapa1 |
| E1-09 | ESPEC 03 | Mar nas bordas | mundo/agua.gd | feito | foto: mapa (borda azul); teste_imagem_do_mundo |
| E1-10 | ESPEC 04 | Pessoa montada por peças; andar, correr, pular, esquivar, nadar | pessoas/corpo.gd, pessoa.gd | feito | teste: teste_pessoa; foto: etapa1 |
| E1-11 | ESPEC 04 | Câmera de ombro, mira, 1ª pessoa (V) | pessoas/camera_ombro.gd | feito | foto: etapa1 (05_primeira_pessoa) |
| E1-12 | ESPEC 05 | Dia e noite, calendário, estações, céu, névoa | nucleo/relogio.gd, mundo/ceu.gd | feito | foto: etapa1 (manhã, pôr do sol, noite) |
| E1-13 | REGRAS (HUD) | HUD com retrato, barras, minimapa, magias, poções | interface/hud.gd | feito (refeito na etapa 2) | foto: hud |
| E1-14 | ESPEC 02 | Menu principal | interface/menu_principal.gd | feito | foto: etapa1 (01_menu) |

## Etapa 2 — Luta, atributos e HUD

| ID | Fonte | Requisito | Código | Estado | Prova |
| -- | ----- | --------- | ------ | ------ | ----- |
| E2-01 | ESPEC 18 | Atributos: base + modificadores por fonte + atual | pessoas/atributos.gd | feito | teste: teste_modificadores_idempotentes, teste_estado_ida_e_volta |
| E2-02 | REGRAS (Luta) | Soco em combo, chute com risco e empurrão, empurrão, defender, aparar | pessoas/luta.gd, dados/golpes/maos_livres.json | feito | teste: teste_luta; foto: arena_luta |
| E2-03 | REGRAS (Luta) | Esquiva com invencibilidade | pessoas/pessoa.gd | feito | teste: teste_luta |
| E2-04 | REGRAS (esferas) | Estamina; energia acabou gasta vida; regeneração | pessoas/pessoa.gd | feito | teste: teste_pessoa |
| E2-05 | ESPEC 20 | Reação ao golpe, empurrão, hitstop, sons, faíscas | pessoas/luta.gd, magia/vfx.gd, nucleo/sons.gd | feito | foto: arena_luta |
| E2-06 | REGRAS (sincronia) | Pontos de combate; nível, XP e treino por uso | pessoas/atributos.gd, evolucao.gd | feito | teste: teste_luta |
| E2-07 | REGRAS (morte) | Derrota → caído 25 s; bater em caído mata; NPC cruel ou piedoso | pessoas/pessoa.gd, controle_ia.gd | feito | teste: teste_luta; foto: morte |
| E2-08 | REGRAS (morte) | Jogador morto: criar outra pessoa ou escolher entre 5 do mesmo nível | interface/tela_morte.gd, jogo.gd | feito | foto: morte (04, 05) |
| E2-09 | REGRAS (morte) | Vida anterior vai para a crônica | nucleo/cronica.gd | feito | teste: teste_cronica_registra_morte; Diário → Vidas passadas |
| E2-10 | REGRAS (morte) | Itens ficam no lugar da morte | pessoas/loot.gd | feito | teste_quem_morre_deixa_tudo_uma_vez |
| E2-11 | REGRAS (pessoa) | Criar pessoa: nome, sexo, idade, esfera/reino, aparência, ambição | interface/criar_pessoa.gd | feito | foto: morte (01, 02) |
| E2-12 | REGRAS (ciclo de vida) | Crianças lutam, mais fracas e menores; crescem com o tempo | pessoas/idade.gd | feito | teste: teste_pessoa; foto: morte (02) |
| E2-13 | ESPEC 20 | IA de luta com o mesmo corpo (distância, esquiva, aparar, fuga) | pessoas/controle_ia.gd | feito | foto: arena_luta |
| E2-14 | ESPEC 26 | Arena de testes | interface/painel_arena.gd | feito | foto: arena_luta |
| E2-15 | REGRAS (fome) | Fome básica: 5 dias, faminto não regenera, não mata sozinha | pessoas/pessoa.gd (_fome, comer) | feito | teste: teste_fome_desce_e_trava_vida |
| E2-16 | Pedido 12/12 (HUD) | Barras refinadas com ícones, estamina menor, coxinhas | interface/hud.gd | feito | foto: hud (02) |
| E2-17 | Pedido 12/12 (HUD) | Bússola no alto | interface/hud.gd (_desenhar_bussola) | feito | foto: hud (02) |
| E2-18 | Pedido 12/12 (HUD) | Dia, estação e hora com sol/lua | interface/hud.gd (_desenhar_dia) | feito | foto: hud (02, 06) |
| E2-19 | Pedido 12/12 (HUD) | Minimapa redondo com +/−, M, pessoas e missões | interface/hud.gd (_desenhar_minimapa) | feito | foto: hud (02, 06) |
| E2-20 | Pedido 12/12 (HUD) | Objetivos e missão no canto; diário de missões | interface/hud.gd, tela_diario.gd, nucleo/missoes.gd | feito | teste: teste_missoes_rastreio_e_conclusao; foto: hud (04) |
| E2-21 | Pedido 12/12 (HUD) | Mapa do mundo só com o explorado | interface/tela_mapa.gd, mundo/exploracao.gd, imagem_mundo.gd | feito | teste: teste_exploracao_revela_e_salva, teste_imagem_do_mundo; foto: mapa |
| E2-22 | Pedido 12/12 (HUD) | Tirar a tela de carregar da Godot; telas do próprio jogo | assets/splash.png, interface/tela_carregando.gd | feito | foto: hud (01) |
| E2-23 | Pedido 12/12 (HUD) | Missões do mundo (que aparecem no rastreador) | nucleo/missoes.gd, nucleo/objetivos.gd | feito | teste_missao_duas_saidas_recompensa_unica_e_falha, teste_missoes_do_reino, foto 54 |

## Etapa 3 — Magia

| ID | Fonte | Requisito | Código | Estado | Prova |
| -- | ----- | --------- | ------ | ------ | ----- |
| E3-01 | ESPEC 09 | Esferas como dados | dados/esferas | feito | editor (filtro por esfera) |
| E3-02 | REGRAS (magia) | Magia por peças; a ordem é a combinação | magia/magias.gd (senha) | feito | teste: teste_normalizar_e_senha |
| E3-03 | ESPEC 10 | Fases depois/junto/condicional, ramos por projétil | magia/instancia_magia.gd | feito | foto: magia (estrela cadente, meteoros) |
| E3-04 | REGRAS | Mesmo executor para jogador e NPC | instancia_magia.gd, conjurador.gd, controle_ia.gd | feito | teste: teste_npc_usa_o_mesmo_executor |
| E3-05 | REGRAS (energia) | Custo de energia; sem energia gasta vida; recarga | pessoas/conjurador.gd | feito | teste: teste_custo_recarga_e_vida |
| E3-06 | ESPEC 11 | Vital (dano, cura), físico (empurrar, puxar, levantar), estados | pecas/*.gd, magia/estados.gd | feito | testes: teste_explosao_cai_com_a_distancia, teste_estados |
| E3-07 | REGRAS (atributos mágicos) | Domínio, fluxo, força funcional (choque com a diferença) | instancia_magia.gd, peca_lancar.gd, peca_feixe.gd | feito | teste: teste_choque_de_projeteis_sobra_a_diferenca; foto: magia (choque) |
| E3-08 | ESPEC 24 | Escala de poder no executor; efeito global | instancia_magia.gd, mundo/poder_global.gd | feito | teste_poder_global |
| E3-09 | ESPEC 23 / REGRAS | Crateras na superfície | instancia_magia.gd (cratera) | feito | teste: teste_cratera_muda_o_chao |
| E3-10 | ESPEC 13 | Estúdio de efeitos: camadas, materiais, rastros, feixes, impacto, círculos | magia/visual_magia.gd, shaders | feito | foto: magia |
| E3-11 | ESPEC 14 | Linha do tempo com scrub, som escolhido por fase | — | falta | — |
| E3-12 | ESPEC 14 | Editor: esferas, biblioteca, prévia 3D, ficha, peças, testar, balanceamento | editores/editor_magias.gd, previa_magia.gd | feito | foto: editor |
| E3-13 | REGRAS (HUD) | Barra 1 2 3 4 Q E R com recarga | interface/hud.gd, slot_hud.gd | feito | foto: magia |
| E3-14 | REGRAS (técnicas) | Esfera Cinérgica e Olho da Marquesa | dados/magias/energia.json | feito | foto: magia |
| E3-15 | Catálogo | Poderes que os módulos permitem: 001, 002, 003, 004, 005 (parcial), 008, 009, 013, 015, 024 (parcial), 028, 031, 032, 045 (parcial), 061, 062, 064, 145, 146, 151, 161, 192 | dados/magias | feito | teste: todas válidas |
| E3-16 | ESPEC 12 | Barreira segura projéteis e feixes | magia/pecas/peca_barreira.gd | feito | teste: teste_barreira_segura_projetil |

## Etapa 4 — Marcas, meditação e efeitos avançados

| ID | Fonte | Requisito | Código | Estado | Prova |
| -- | ----- | --------- | ------ | ------ | ----- |
| E4-01 | REGRAS (marca) | Marca em si, em outros, em lugares; gasta energia do criador; some quando ele morre | magia/marcas.gd, marca_lugar.gd, pecas/peca_marcar.gd | feito | teste: teste_marca_de_elite_dobra_e_some_quando_o_criador_morre |
| E4-02 | ESPEC 26 | Tipos: passiva, condicional, reativa, acumulativa, aura, transformadora | magia/marcas.gd | feito | teste: teste_marca_condicional_e_fenix; foto: etapa4 |
| E4-03 | ESPEC 26 | Vinculada, híbrida, slot, transferência, evolução, herança | — | falta | — |
| E4-04 | ESPEC 26 | Salvar e carregar sem duplicar bônus | marcas.gd (mods por fonte) | feito | teste: teste_marca_salva_sem_duplicar |
| E4-05 | REGRAS (decisões) | Cancelar marca de qualquer distância | interface/tela_grimorio.gd | feito | tela K |
| E4-06 | REGRAS (meditação) | Tentar ordens; vibra com 2 certas; percepção mostra quantas; descobre | magia/meditacao.gd, tela_meditacao.gd | feito | teste: teste_meditacao_descobre_e_da_pista; foto: etapa4 (09) |
| E4-07 | ESPEC 11/12 | Tempo local: congelar/desacelerar pessoas e projéteis, acelerar, gravar/restaurar, ataque futuro | pecas/peca_tempo.gd, peca_esperar.gd | feito | teste: teste_tempo_congela_projeteis_e_pessoas; foto: etapa4 (02) |
| E4-08 | ESPEC 11/12 | Ecos de batalha, desfazer ataque | catálogo 177, 178 (peças tempo + invocar) | parcial (sem replay de ações gravadas nem histórico de dano por golpe) | teste_ecos_de_batalha, teste_arena_dos_200 |
| E4-09 | ESPEC 11 | Espacial: portal, troca, gravidade | pecas/peca_portal.gd, peca_trocar.gd, peca_gravidade.gd | feito | foto: etapa4 (06, 07) |
| E4-10 | ESPEC 11 / REGRAS | Mente (medo, confusão, controle, provocação, sono, silêncio) contra a vontade | magia/estados.gd, controle_ia.gd, relacoes.gd | feito | teste: teste_mente_vontade_resiste |
| E4-11 | ESPEC 11 | Invocação (espírito, cópia, guerreiro, ilusão) do lado de quem chamou | pecas/peca_invocar.gd | feito | teste: teste_invocacao_luta_do_lado_de_quem_chamou; foto: etapa4 (03) |
| E4-12 | ESPEC 11/12 | Sobre poderes: anular, refletir, absorver | peca_anular.gd, peca_lancar.gd, peca_barreira.gd, marcas.gd | feito | testes: teste_anular_desfaz_o_mais_fraco, teste_espelho_devolve_o_projetil |
| E4-13 | ESPEC 11 | Copiar, roubar, fusão, conversão | catálogo 027 (Fusão de Núcleos), 124 (Fome de Magia), 140 (Ladrão de Assinaturas) | parcial (copiar o poder do outro ainda não existe) | teste_arena_dos_200 |
| E4-14 | ESPEC 11 | Ambiente: céu, luz, nuvens | pecas/peca_ambiente.gd, mundo/ceu.gd | feito | foto: etapa4 (08) |
| E4-15 | ESPEC 12 | Condições E/OU/NÃO; limite de execuções | instancia_magia.gd (condicao_ok, LIMITE_PECAS) | feito | teste: teste_condicao_e_nao |

## Etapa 5 — Editor de mundo

| ID | Fonte | Requisito | Código | Estado | Prova |
| -- | ----- | --------- | ------ | ------ | ----- |
| E5-01 | ESPEC 03 / REGRAS | Editor de mundo, um modo, câmera livre e vista de cima | editores/editor_mundo.gd | feito | foto: editor_mundo (01, 03) |
| E5-02 | ESPEC 03 | Pincéis com raio, força e queda; desfazer | mundo/pincel_terreno.gd | feito | teste: teste_elevar_e_desfazer, teste_suavizar_e_terracear |
| E5-03 | ESPEC 03 | Carimbo, máscara, simetria, seleção, copiar/colar | — | falta | — |
| E5-04 | ESPEC 03 | Zonas intocáveis | editor_mundo.gd (_protegido) | feito | teste: teste_protegido |
| E5-05 | ESPEC 03 | Gerador por semente que preserva o manual | dados_terreno.gd | feito | teste: teste_gerador_mantem_o_manual |
| E5-06 | ESPEC 04 | Biomas como recursos, escolhidos pelo clima e altitude, com bordas misturadas | dados/biomas, dados_terreno.gd | feito | teste: teste_biomas_pelo_clima; foto: editor_mundo2 (04) |
| E5-07 | ESPEC 04 | Pintar bioma por pincel sem mudar a semente; salvar | pincel_terreno.gd (pintar_bioma) | feito | teste: teste_pincel_de_bioma_e_desfazer |
| E5-08 | ESPEC 04 | Ver fronteiras, temperatura, umidade | chao.gdshader (ver), imagem_mundo.gd (mapa_clima) | feito | foto: editor_mundo2 (04, 05) |
| E5-09 | ESPEC 04 | Bioma muda plantas e capim | natureza.gd, capim.gd | feito | teste: teste_bioma_muda_as_plantas |
| E5-10 | ESPEC 04 | Materiais do chão com propriedades físicas (velocidade, som) | dados/materiais_chao, mundo.gd (chao_em) | parcial (5 materiais; sem pegadas) | teste: teste_material_do_chao |
| E5-11 | ESPEC 04 | Estradas e rios por curva; pontes | editor_mundo.gd, rio.gd | parcial (sem ponte) | teste: teste_pintar_e_estrada, teste_rio_curva_leito_e_corrente |
| E5-12 | ESPEC 05 | Mar, lagos, rios com corrente, cachoeira; nadar | rio.gd, lago.gd, mundo.gd (agua_em), pessoa.gd | feito | foto: editor_mundo2 (06) |
| E5-13 | ESPEC 05 | Lava, ácido, fluidos mágicos | dados/fluidos, agua.gdshader, pessoa.gd (_checar_fluido) | feito | teste: teste_lava_queima; foto: editor_mundo2 (06b) |
| E5-14 | ESPEC 05 | Calendário, estações, hora | editor_mundo.gd (céu), clima.gd | feito | painel Céu |
| E5-15 | ESPEC 05 | Clima por bioma, região e mundo; chuva, neve, tempestade, neblina, vento; chão molhado e neve | mundo/clima.gd | feito | teste: teste_clima_molha_e_neva, teste_regiao_fixa_o_tempo_e_perigos; foto: editor_mundo2 (07, 08) |
| E5-16 | ESPEC 05 | Som ambiente por zona; música por lugar | mundo/som_ambiente.gd, nucleo/sons.gd | parcial (sem música por situação) | código |
| E5-17 | ESPEC 03 | Regiões com nome, mapa topográfico | mundo.gd (regiao_em), imagem_mundo.gd | feito | teste: teste_regiao_e_lago, teste_mapa_topografico; foto: editor_mundo2 (09) |
| E5-18 | ESPEC 04 | Biblioteca natural (criador de árvores…) | — | falta (com a etapa 6) | — |
| E5-19 | ESPEC 03 | Dimensões, relatório de orçamento, vazios e rotas | — | falta | — |

## Etapa 6 — Construções e destruição

| ID | Fonte | Requisito | Código | Estado | Prova |
| -- | ----- | --------- | ------ | ------ | ----- |
| E6-01 | ESPEC 06 | Peças modulares com encaixe, colisão e prévia | construcoes/forma_peca.gd, editores/ferramentas_construcao.gd | feito (sem oficina de módulo no editor) | teste: teste_malha_e_colisao; foto: construcoes (10) |
| E6-02 | ESPEC 06 | Prefabs com paletas; construção vira prefab | dados/prefabs, construcao.gd (de_prefab) | feito | teste: teste_casa_fica_de_pe |
| E6-03 | ESPEC 06 | Muros, cercas e torres por linha, adaptados ao relevo, portão | ferramentas_construcao.gd (criar_linha) | feito | foto: construcoes (10) |
| E6-04 | ESPEC 06 / I-07 | Móveis com funções, interiores, reservas | peca_construcao.gd, construcao.gd (pontos, reservar) | feito | teste: teste_reservas; foto: construcoes (11) |
| E6-05 | ESPEC 06 | Construir jogando (receitas, custos, fases, reparo) | construcao.gd (reparar_por) | parcial (reparo com material feito; construir jogando ainda não) | teste_vila_viva_de_ponta_a_ponta |
| E6-06 | ESPEC 23 | Vida estrutural, resistência por tipo de dano, fogo | peca_construcao.gd | feito | teste: teste_dano_por_material_e_explosao; foto: construcoes (15) |
| E6-07 | ESPEC 23 | Suporte: torre perde apoio e cai; destroços | construcao.gd (apoiadas), destroco.gd | feito | teste: teste_torre_desaba_sem_os_pilares; foto: construcoes (13, 14) |
| E6-08 | ESPEC 23 / I-07 | Loot uma vez só, salvar e carregar | construcao.gd, mundo.gd (estado_construcoes) | feito | teste: teste_loot_uma_vez_e_salvar |
| E6-09 | ESPEC 23 | Árvores tombam e queimam | destruicao.gd, destroco.gd | feito | teste: teste_arvores_tombam |
| E6-10 | I-07 | Mecanismos por conexão; portas com estado | construcao.gd (acionar) | feito | teste: teste_porta_e_alavanca |
| E6-11 | ESPEC 23 | Pincel de destruição, restaurar, simular sem gravar | ferramentas_construcao.gd (destruir) | feito | roteiro: construcoes |
| E6-12 | ESPEC 07 | Navegação que se atualiza | pessoas/mente.gd (rota pelas portas, refeita na hora) | parcial (sem malha de navegação; rotas pelas portas das construções) | teste_vai_para_a_cama_pela_porta |
| E6-13 | ESPEC 07 | Cavernas por peças | dados/modulos (caverna_*) | feito | prefab caverna |

## Etapa 7 — Pessoas

| ID | Fonte | Requisito | Código | Estado | Prova |
| -- | ----- | --------- | ------ | ------ | ----- |
| E7-01 | ESPEC 18 | Criador de pessoas com abas e prévia frente/lado/costas | editores/editor_pessoas.gd | feito | foto: editor_pessoas (22, 23) |
| E7-02 | ESPEC 18 | Roupas e armaduras por slots | pessoas/visual_equipamento.gd, pessoas/equipamento.gd | feito (Plano 100) | teste_armaduras; foto: armaduras |
| E7-03 | REGRAS / ESPEC 18 | Espécies como recurso | dados/especies | feito | editor (Espécies) |
| E7-04 | ESPEC 19 / IA-04 | Decisão por pontuação a intervalos, ações com duração e falha | pessoas/mente.gd | feito | teste: teste_decisoes_por_necessidade_e_hora |
| E7-05 | ESPEC 19 | Necessidades e memória | mente.gd, memoria.gd | feito | teste: teste_memoria_testemunha_e_boato |
| E7-06 | ESPEC 19 | Rotinas, emergência e retomar | mente.gd (_pontuar, rotina) | feito | teste: teste_vai_para_a_cama_pela_porta |
| E7-07 | IA-03 | 12 traços editáveis que mudam na vida | dados/personalidade, gerador_pessoas.gd | feito | teste: teste_personalidade_12_tracos |
| E7-08 | REGRAS (sincronia) | Sincronia pelo diálogo e entre NPCs, fim e abalo | pessoas/sincronia.gd | feito | teste: teste_sincronia |
| E7-09 | REGRAS | Até 3 companheiros | pessoas/companheiros.gd | feito | teste: teste_companheiros |
| E7-10 | REGRAS (diálogos) | Árvore de 4 opções com frases prontas e coisas do mundo | interface/tela_conversa.gd | feito | foto: conversa (20, 21) |
| E7-11 | Banco de falas | 2.100 falas, IDs, voz, contexto, requisitos, peso, sem repetir | dados/falas, pessoas/falas.gd | feito | teste: teste_banco_importado, teste_sem_repetir_e_requisitos |
| E7-12 | IA-15 | Comentar só o que sabe; boato marcado | falas.gd (noticia), memoria.gd | feito | teste: teste_noticia_so_do_que_sabe |
| E7-13 | CULTURAS | Editor simples de culturas com prévia de 5 perfis | editor_pessoas.gd (culturas) | feito | foto: editor_pessoas (24) |
| E7-14 | R-02 | Renome, reputação, poder; faixas; títulos | pessoas/renome.gd, dados/titulos | parcial (sem notícia por região) | teste: teste_renome_e_titulos |
| E7-15 | ESPEC 20 | Diagnóstico: objetivo, motivo, pontuações | mente.gd (diagnostico), interacao.gd (F3) | feito | foto: vila_viva (17) |
| E7-16 | ESPEC 19 | População perto/longe, salvar só o que muda | mundo/populacao.gd | feito | teste: teste_populacao_perto_e_longe |
| E7-17 | ESPEC 06/19 | Portas e degraus no caminho | mente.gd (_planejar), pessoa.gd (_subir_degrau) | feito | teste: teste_vai_para_a_cama_pela_porta |

## Etapa 8 — Sociedade e mundo vivo

| ID | Fonte | Requisito | Código | Estado | Prova |
| -- | ----- | --------- | ------ | ------ | ----- |
| E8-01 | I-01..05 | Editor de itens com componentes, armas, armaduras, poderes | editores/editor_itens.gd | feito | foto: itens (29) |
| E8-02 | I-06 | Inventário, equipar, loot, baús, chão | pessoas/inventario.gd, loot.gd, item_no_chao.gd | feito | teste_itens |
| E8-03 | I-06 | Craft por estação e receitas | pessoas/craft.gd, tela_craft.gd | parcial (conserto de construções e de equipamento feitos; desmontagem só da espada) | teste_itens, teste_armaduras, teste_vila_viva_de_ponta_a_ponta |
| P100-01 | I-04 | Armaduras e acessórios: aparência no corpo, slots, defesa por tipo, absorção, peso, barulho, clima, durabilidade, conjuntos, encaixes, comparação, cosmético, exemplos (Manto do Vazio, Botas de Cronávia, Armadura do Dragão) | pessoas/equipamento.gd, visual_equipamento.gd, malha_equip.gd, capa_pendurada.gd, inventario.gd, editores/editor_itens.gd, interface/tela_inventario.gd | feito | teste_armaduras (12); foto: armaduras |
| E8-04 | I-14 | Os 20 itens de exemplo | ferramentas/gerar/itens.py | feito | teste_itens |
| E8-05 | I-16, I-17 | Ouro e lojas com afinidade | pessoas/loja.gd, tela_comercio.gd | parcial (uma moeda) | foto: itens (28) |
| E8-06 | Sociedade | 7 reinos simulados, editáveis | dados/reinos, mundo/sociedade.gd | feito | teste_reino_simula_um_dia |
| E8-07 | IA-06 | Crimes, leis, testemunhas | sociedade.gd (crime) | parcial | teste_crime_com_e_sem_testemunha |
| E8-08 | IA-07 | Procurados, recompensa uma vez, multa | sociedade.gd | parcial (sem retrato) | teste_recompensa_uma_vez_e_multa |
| E8-09 | IA-08 | Bandidos da população, acampamento, bando vira facção | sociedade.gd | parcial (sem caravanas) | teste_bandido_sai_da_populacao |
| E8-10 | R-03..06 | Facções: fundar, recrutar, cargos, tesouro, salário, deserção, ordens | pessoas/faccoes.gd, tela_faccao.gd | parcial (sem diplomacia) | teste_faccao_salario_e_desercao, foto 30 |
| E8-11 | I-15 | Os 12 bichos comuns | dados/especies/bichos.json | feito | teste_doze_especies_montam, foto bichos_poses |
| E8-12 | I-09 | Corpo componível, atributos, locomoção, ações | bichos/corpo_bicho.gd, bicho.gd | parcial (sem escalar e cavar) | teste_tamanho_e_golpe_da_especie |
| E8-13 | I-10 | Comportamento, bando, fuga, caça, território, sono, população e filhotes, produção | bichos/mente_bicho.gd, mundo/fauna.gd | feito | teste_lobo_caca_ovelha_e_come, teste_fauna_por_bioma_e_salva, teste_producao_leite_la_e_ovo |
| E8-14 | I-11 | Domesticação, ordens, sela, montar | bicho.gd, tela_bicho.gd, pessoa.gd (montar) | parcial (sem treino do bicho) | teste_domesticar_dando_comida, teste_montar_com_sela, foto 32 e 33 |
| E8-15 | I-09..12 | Editor de bichos com prévia e "Pôr bichos" | editores/editor_bichos.gd, ferramentas_pessoas.gd | feito | foto: editor_bichos (34–36) |
| E8-16 | I-12, I-15 | Criaturas fantásticas e chefes | dados/especies/bichos.json (12 fantásticos), bicho.gd (fases de chefe), editor_bichos.gd (Poderes e chefe) | feito (corpos simples, feitos pelo mesmo gerador) | teste_fauna_fantastica_e_chefe |
| E8-17 | ESPEC 07 | Gerar vilas por módulos e regras, lotes e caminhos, ajustar cada prédio | editores/gerador_vila.gd | feito | teste_gerar_vila, foto vila_gerada (37, 38) |
| E8-18 | IA-16 / ESPEC 19 | Três níveis de simulação; sair e voltar sem duplicar nem perder | mundo/populacao.gd | feito | teste_tres_niveis, teste_sair_e_voltar_sem_duplicar_nem_perder |
| E8-19 | IA-16 | Conflito longe resolvido por cálculo | sociedade.gd (conflitos_distantes) | feito | teste_ataque_longe_por_calculo |
| E8-20 | I-17, I-18 | Lojas por modelo, horário, compra por categoria, preço com fatores | pessoas/loja.gd, economia.gd | feito | teste_preco_com_fatores, teste_loja_pelo_modelo_horario_e_compra, foto 39 |
| E8-21 | I-19 | Serviços na mesma tela, cobrar só quando dá | economia.gd, tela_comercio.gd | parcial (sem reparar, encantar, identificar, Marca, construir) | teste_servicos_cobram_so_quando_da, teste_escolta_e_bicho_comprado |
| E8-22 | I-16 | Moeda | Inventario (ouro) | parcial (modo simples, uma moeda) | teste_itens |
| E8-23 | IA-17 | Reinos e leis no editor | editor_pessoas.gd (reinos, leis), editor_lojas.gd | parcial | foto 40, 41 |

## Etapa 9 — Eventos, missões e poderes globais

| ID | Fonte | Requisito | Código | Estado | Prova |
| -- | ----- | --------- | ------ | ------ | ----- |
| E9-01 | ESPEC 15 | Assistente com seis perguntas, resumo em português, testar | editores/editor_eventos.gd, nucleo/eventos.gd | feito | foto editor_eventos (42, 43); teste_modo_teste_e_validacao |
| E9-02 | ESPEC 15 | Gatilhos, escopo, duração, prioridade, cooldown, chance, exclusão | eventos.gd | feito | teste_entrar_na_regiao_uma_vez_e_por_visita, teste_hora_muda_o_tempo_e_volta |
| E9-03 | ESPEC 15 | Condições E/OU/NÃO e ações | eventos.gd | feito | teste_pegar_item_da_ouro_com_condicao, teste_variavel_dispara_quando_vira_verdade |
| E9-04 | ESPEC 15 | Sequência, escolha, espera persistida | eventos.gd (rodar_acoes, agendados) | feito | teste_esperar_salvar_no_meio_e_continuar |
| E9-05 | ESPEC 17 | Fila estável, idempotência, reservas, log, validação | eventos.gd | feito | teste_morte_faz_aparecer_sem_duplicar, teste_duas_regras_na_mesma_porta |
| E9-06 | ESPEC 16 | Missões: objetivos, saídas, falha, prazo, recompensa única, consequência | nucleo/missoes.gd | feito | teste_missao_duas_saidas_recompensa_unica_e_falha, foto 44 |
| E9-07 | ESPEC 17 | Exportar relatório de testes | editor_eventos.gd (_exportar) | feito | — |
| E9-08 | IA-05, IA-11 | Caminhos de vida e evolução pelas mesmas regras | mundo/vida_mundo.gd | feito | teste_procura_trabalho_e_vira_soldado, teste_meditando_descobre_da_propria_esfera_e_vira_mestre |
| E9-09 | IA-10 | Rivalidade e vingança | vida_mundo.gd | feito | teste_vinganca_de_quem_era_querido |
| E9-10 | IA-14, IA-15 | Acontecimentos emergentes, boatos marcados | vida_mundo.gd, eventos.gd (gatilhos) | feito | teste_boato_chega_e_vira_conversa |
| E9-11 | IA-16 / R | Guerra, conquista, paz, região destruída, migração | sociedade.gd | feito | teste_guerra_conquista_e_paz, teste_lugar_destruido_faz_gente_mudar |
| E9-12 | ESPEC 16 | Invasão em ondas salva no meio | eventos.gd (ondas) | feito | teste_invasao_em_ondas_sem_duplicar, foto 46 |
| E9-13 | ESPEC 16 | Cenas com retorno garantido | interface/cena_evento.gd | feito | foto 45 |
| E9-14 | ESPEC 16 | Diretor de acontecimentos (tabelas de encontros) | eventos.gd (diretor), editor_eventos.gd | feito | teste_diretor_escolhe_encontro_com_intervalo |
| E9-15 | ESPEC 24 | Escala de poder com alcance por regiões, zonas intocáveis e prévia | mundo/poder_global.gd (alcance, prever), editor_magias.gd | feito | teste_alcance_por_escala_e_zona_intocavel, foto 51 |
| E9-16 | ESPEC 24 | Operações em lote por frente, idempotentes, salvas no meio; perto e longe | poder_global.gd (_frente, _pedaco, _longe) | feito | teste_primavera_cura_perto_e_longe_e_continua_depois_de_salvar |
| E9-17 | ESPEC 25 | Cataclismos C01–C14 como receitas | dados/magias/cataclismos.json | feito | teste_os_14_cataclismos_existem, fotos 47 e 48 |
| E9-18 | ESPEC 25 (C03, C10, C13, C14) | Ruptura, Inquebrável, relógio parado, retorno | poder_global.gd | feito | teste_ruptura_abre_fissuras_e_derruba_sem_repetir, teste_lei_do_inquebravel_protege_e_acaba, teste_silencio_do_relogio_para_o_mundo_e_volta, teste_retorno_da_era_perdida |
| E9-19 | ESPEC 24, 25 (C12) | Dimensões e portais | poder_global.gd (mover_para_dimensao), mundo.gd, jogo.gd (viajar_dimensao) | feito | teste_arquipelago_leva_para_outra_dimensao, fotos 49 e 50 |
| E9-21 | R Objetivos | Ambição pessoal com passos (as 5 dele) | nucleo/objetivos.gd, hud.gd, tela_diario.gd | feito | teste_ambicao_trono_coroa_e_guardas_obedecem, teste_ambicao_ordem_lendarias_e_mais_forte, teste_vinganca_tem_alvo_no_mundo, fotos 52 e 54 |
| E9-22 | R Objetivos | Os mestres das esferas (campeão por reino) e duelo | objetivos.gd, tela_conversa.gd, controle_ia.gd | feito | teste_campeao_por_reino_e_duelo |
| E9-23 | R Objetivos | Unir ou dominar os reinos | objetivos.gd (reinos) | feito | teste_unir_ou_dominar |
| E9-24 | R Objetivos | Missões dos reinos | objetivos.gd (missoes_do_reino), missoes.gd (_def) | feito | teste_missoes_do_reino, foto 53 |
| E9-25 | R Objetivos | Ameaça grande em capítulos (história do criador) | objetivos.gd, editor_eventos.gd (Ameaça grande) | feito (sem conteúdo) | teste_ameaca_em_capitulos |
| E9-26 | R Objetivos | Legado depois da morte | objetivos.gd (legado), jogo.gd, tela_morte.gd | feito | teste_legado_depois_da_morte |
| E10-01 | ESPEC catálogo, 22 | Os 200 poderes como presets e matriz de situação | dados/magias/catalogo.json, docs/CATALOGO.md | feito (112 aprovados, 77 parciais, 11 bloqueados) | teste_200_no_catalogo, teste_arena_dos_200 |
| E10-02 | ESPEC 22 | Receitas de referência (Espadas, Teleporte, Buraco Negro, Ecos, vila viva) | testes/teste_receitas.gd | feito (Ecos parcial) | teste_receitas (5) |
| E10-03 | ESPEC 06, I-06 | Conserto de construções (jogador, moradores, missão) | construcao.gd, interacao.gd, sociedade.gd, missoes.gd, objetivos.gd | feito | teste_vila_viva_de_ponta_a_ponta |
| E10-04 | ESPEC 21 (pronto), DIRETRIZ 18 | Tutorial contextual | interface/dicas.gd | feito | teste_dicas_do_tutorial |
| E10-05 | DIRETRIZ 16 | Conferir o projeto (referências quebradas) e editor Sistema | nucleo/conferencia.gd, editores/editor_sistema.gd | feito | teste_conferencia_do_projeto, foto r2_05 |
| E10-06 | ESPEC 21, IA-18 | Desempenho medido | testes/teste_zdesempenho.gd, docs/DESEMPENHO.md | feito (processador; a placa de vídeo só no notebook) | teste_custos_da_simulacao, teste_custo_por_npc_com_corpo |
| E10-07 | PLANO 10 | Qualidade baixa/média/alta | nucleo/config.gd (aplicar_qualidade), tela_config.gd | feito | foto r2_02 |
| E10-08 | ESPEC 27, PLANO 10 | Acessibilidade (tremor, clarões, tamanho da interface desde a abertura, dicas) | config.gd, tela_config.gd | feito | foto r2_03 |
| E10-09 | DIRETRIZ 18 | Manual em português, controles e tutorial | docs/MANUAL.md | feito | — |
| E10-10 | ESPEC 18 | Equipamento no editor de pessoas | editores/editor_pessoas.gd | feito | código |
| E10-11 | DIRETRIZ (editores) | Desfazer e refazer em todos os editores | editores/editor.gd | feito | código |
| E9-20 | ESPEC 25 (C07, C09) | Espíritos ancestrais e Marca do Titã | poder_global.gd (_ancestrais, tita), luta.gd | parcial | teste_chamado_das_eras_e_marca_do_tita; a onda de choque do golpe com a marca ainda sem teste rodando |

## IA do mundo vivo (docs/IA_MUNDO_VIVO.md, recebido em 12/12)

Já existe e foi preservado: personalidade com coragem, crueldade e
agressividade (pessoas/gerador_pessoas.gd), IA de luta que poupa ou acaba
com o derrotado e foge (pessoas/controle_ia.gd), relações hostis
(pessoas/relacoes.gd), crônica (nucleo/cronica.gd). O resto entra nas etapas
do plano:

| ID | Seção | Requisito | Etapa | Estado |
| -- | ----- | --------- | ----- | ------ |
| IA-03 | 3 | 12 traços de personalidade, editáveis, mudam na vida | 7 | feito (E7-07) |
| IA-04 | 4 | Decisão por pontuação a intervalos, ações com duração e interrupção | 7 | feito (E7-04) |
| IA-05 | 5 | Caminhos de vida sem classe fixa | 7 | feito (E9-08) |
| IA-06 | 6 | Crimes por decisão, leis por reino, testemunhas; jogador igual | 8 | parcial (6 de 11 crimes surgem sozinhos; teste_sociedade) |
| IA-07 | 7 | Procurados e recompensas | 8 | parcial (sem retrato e missões; teste_sociedade) |
| IA-08 | 8 | Bandidos da população, grupos, organizações | 8 | parcial (sem caravanas; teste_sociedade) |
| IA-09 | 9 | Guardas e caçadores de recompensa | 8 | feito (guarda persegue; caçador perto e longe — teste_ia_mundo 03) |
| IA-10 | 10 | Relações com consequência | 7 | parcial (afinidade, amizade longe, família, amigo/inimigo, sincronia, vingança, sucessão; falta traição) |
| IA-11 | 11 | NPC evolui pelas mesmas regras | 7 | parcial (XP e treino por uso já valem para NPC) |
| IA-12 | 12 | Luta da IA completa (funções, Marcas, render-se, pedir ajuda) | 3, 4, 7 | parcial (atacar, defender, aparar, esquivar, fugir, poupar) |
| IA-13 | 13 | Atividades do dia a dia | 7, 8 | parcial (trabalho, conversa, treino, brincar, descansar, taverna, patrulha) |
| IA-14 | 14, 15 | Acontecimentos emergentes nos eventos e nas falas | 9 | feito (E9-10) |
| IA-16 | 16 | Simulação em três níveis sem duplicar nem perder | 8 | feito (E8-18, E8-19) |
| IA-17 | 17 | Tudo editável nos editores existentes | 7, 8, 9 | feito (eventos, missões, encontros, ameaça, bichos e chefes, reinos e leis) |
| IA-18 | 18 | Desempenho e inspeção de decisões | 7, 10 | feito (inspeção F3 com o orçamento; gente por peso sem teto, mundo/orcamento.gd; vizinhança por grade; docs/DESEMPENHO.md; teste_zdesempenho, teste_orcamento) |
| IA-19 | 19 | Os 15 testes | 9, 10 | feito (testes/teste_ia_mundo.gd, 15 de 15) |
