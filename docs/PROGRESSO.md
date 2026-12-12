# Progresso

Atualize ao fim de cada bloco de trabalho: o que ficou pronto, o que falta, e
o próximo passo. O Claude lê isto primeiro depois de perder o contexto.

## Estado atual

- Etapa 1 (fundação) — pronta e testada em 12/12/2026.
- Etapa 2 (luta, atributos, morte, fome e HUD novo) — pronta e testada em 12/12/2026.
- Próximo: etapa 3 (magia: executor, peças, efeitos visuais, editor de magias).
- Matriz de requisitos: docs/REQUISITOS.md.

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
- O minimapa é uma câmera de cima com ambiente próprio (sem névoa; luz que
  sobe à noite). O mapa do mundo é uma imagem pintada, não uma câmera.
