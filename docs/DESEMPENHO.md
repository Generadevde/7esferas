# Desempenho — medições

Medido por `testes/teste_zdesempenho.gd`, que grava os números em
`user://desempenho.json`. Ele roda junto com todos os testes:

```
godot --headless --path . -s testes/rodar.gd -- zdesempenho
```

A máquina é a da nuvem onde o Claude trabalha: 2 núcleos e nenhuma placa de
vídeo, sem tela. Por isso os números abaixo são de **processador** (simulação,
IA, magia). O tempo de desenho (GPU) só dá para medir no seu notebook
(Ryzen 7 7735HS, Radeon 680M).

## Números (13/12/2026)

| O que | Tempo |
| --- | --- |
| Um dia de vida de 1000 pessoas longe (ofício, treino, meditação, mestre, migração, rivalidade, amizade, boatos) | 26 ms |
| Um dia da sociedade com 1000 pessoas (reinos, bandidos, consertos, ataques longe, caçadas, guerra, vida, facções) | 33 ms |
| Simulação regional de 1000 registros (fome, sono, hora) | 5 ms |
| Retrato do mundo para o Retorno da Era Perdida | 1 ms |
| Cataclismo de escala planeta (Primavera Absoluta, mapa de 512 m) | 254 ms espalhados em 116 quadros; pior quadro 24 ms |
| 40 NPCs com corpo, mente e IA perto do jogador (sem desenhar) | 7,7 ms por quadro |

## O que isso quer dizer

- A simulação longe do jogador é barata: o dia de 1000 pessoas cabe num
  quadro e acontece uma vez por dia do jogo.
- O cataclismo é espalhado por uma frente (6 pedaços de 64 m por quadro),
  então nunca trava o jogo; o pior quadro (24 ms) acontece quando a frente
  passa por muitos registros de uma vez.
- 40 NPCs com corpo custam cerca de 8 ms de processador por quadro. No
  notebook isso deixa folga para 60 quadros por segundo se a placa de vídeo
  acompanhar.

## Qualidade baixa / média / alta

Configurações → Gráficos → Qualidade muda de uma vez:

| | Baixa | Média | Alta |
| --- | --- | --- | --- |
| Distância de visão | 4 pedaços (256 m) | 6 (384 m) | 9 (576 m) |
| Capim | 0,4 | 1,0 | 1,5 |
| Sombras | não | sim | sim |
| Partículas das magias | menos | normal | mais |

Cada valor também pode ser mudado sozinho logo abaixo.

## Para medir no notebook

1. Abra o jogo com o monitor do Godot (`godot --path . --print-fps`), ou
   ligue o contador de quadros do sistema.
2. Entre numa vila gerada e espere os moradores aparecerem.
3. Lance a Esfera Cinérgica e um cataclismo (na arena ou com um evento).
4. Anote os quadros por segundo em Baixa, Média e Alta.
