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

## Gente perto do jogador: por peso, sem teto (13/12/2026)

Não existe mais o limite fixo de 64 pessoas e 40 bichos. O jogo vai pondo
corpos enquanto mantém os quadros por segundo desejados (60 por padrão;
Configurações → Gráficos) e tira os mais longe quando cai. F3 mostra os
números ao vivo: quantos corpos, o peso usado e a capacidade, os quadros por
segundo e quantos estão esperando corpo.

Medido aqui (2 núcleos, sem placa de vídeo), o quanto 120 NPCs somam a cada
quadro (o mundo vazio já gasta uns 7 ms):

| Cenário | Antes | Agora |
| --- | --- | --- |
| 120 juntos a menos de uns 35 m (praça cheia) | 15,8 ms | 10,7 ms |
| 120 espalhados por uns 150 m (vila grande) | não medido no código antigo; só com a grade nova: 5,3 ms | 0,4 ms (com os níveis de detalhe) |

O que fez a diferença: a vizinhança por grade (cada NPC olha só quem está
perto, não o mundo inteiro), quem está longe pensar e animar espaçado e andar
sem física, e quem está parado não chamar o motor de física.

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

## Travadas andando até um povoado (1.5, 13/12/2026)

Medido com `FOTO_ROTEIRO=desempenho15 godot --headless --path .` (mundo de
teste com os sete reinos; o jogador corre 900 quadros até um povoado; o
`Perfil` soma quanto cada parte gastou em cada quadro).

| | Antes | Depois |
| --- | --- | --- |
| Quadro médio | 23,7 ms | 17,7 ms |
| Pior quadro | 291 ms | 97 ms |
| Quadros acima de 180 ms | 15 de 15 piores | nenhum |

As causas e o conserto:
- **População** (100–125 ms a cada meio segundo): olhava todos os registros
  de uma vez (onde cada um deve estar, quem chegou perto, a simulação de
  quem está longe). Agora anda um pedaço por quadro, com 1,5 ms contados.
- **Construções** (17–22 ms a cada meio segundo): olhava todas as
  construções do mundo. Agora uma grade de 128 m: só as casas em volta.
- **Caminhos dos NPCs** (até 180 ms): o A* procurava o melhor numa lista
  inteira e testava todas as construções do mundo em cada célula. Agora fila
  de prioridade e só as construções perto da busca.
- **Sons feitos por código** (até 52 ms na primeira vez): ficam prontos na
  tela de carregar.
- O que sobrou: criar o corpo de uma pessoa (uns 50 ms aqui, um por quadro;
  no notebook deve ser bem menos) e quadros de 50–70 ms da física das pessoas
  nesta máquina de 2 núcleos sem placa de vídeo.

