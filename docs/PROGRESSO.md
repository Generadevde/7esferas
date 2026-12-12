# Progresso

Atualize ao fim de cada bloco de trabalho: o que ficou pronto, o que falta, e
o próximo passo. O Claude lê isto primeiro depois de perder o contexto.

## Estado atual

- Etapa 1 (fundação) — pronta e testada em 12/12/2026.
- Próximo: etapa 2 (luta e atributos).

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
