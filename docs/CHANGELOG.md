# Mudanças

As 10 etapas do plano (docs/PLANO.md), na ordem em que foram feitas. Cada
uma está nos commits do GitHub com a mesma descrição.

## Etapa 1 — fundação
Núcleo (registro de definições, eventos, desfazer, mundos e saves, relógio,
configurações), terreno por pedaços com LOD, natureza, capim, água, céu com
dia e noite, pessoa jogável com o corpo Quaternius, câmera de ombro e 1ª
pessoa, menu, HUD, pausa e configurações.

## Etapa 2 — luta, atributos, morte e HUD
Golpes encadeados, defesa e aparar, esquiva, atributos com modificadores,
fome, morte com nova vida (criar ou escolher entre cinco do mesmo nível),
HUD novo pedido em 12/12 (barras, coxinhas, bússola, minimapa, sol, objetivos).

## Etapa 3 — magia e editor de funções
Magia por peças (a ordem é a senha da meditação), executor único para
jogador e NPC, choque de projéteis e feixes, barreiras, estados, crateras,
VFX e sons; editor de magias com arena, teste e balanço.

## Etapa 4 — Marcas, meditação e efeitos avançados
Marcas (passiva, condicional, reativa, acumulativa, aura, transformadora),
meditação, tempo local, portais, troca de lugar, gravidade, invocação,
anulação, ambiente.

## Etapa 5 — editor de mundo
Pincéis, materiais e biomas, estradas, rios, lagos, regiões com nome,
gerador por semente, céu e calendário, mapa do mundo.

## Etapa 6 — construções e destruição
50 módulos, prefabs, muros e cercas, mecanismos, destruição por peça com
apoio e desabamento, fogo, saves do estado de cada construção.

## Etapa 7 — pessoas
Rotina e necessidades, falas pelo banco do criador, conversa com quatro
opções, companheiros, sincronia, renome e títulos, culturas, personalidade,
profissões, espécies, editor de pessoas.

## Etapa 8 — sociedade e mundo vivo
Itens, inventário, loot, comércio com ouro, craft; 7 reinos simulados,
leis, crimes, procurados, guardas, bandidos e facções; os 12 bichos comuns
com corpo por peças, domesticação e montaria; vila gerada, simulação em três
níveis, economia com serviços.

## Etapa 9 — eventos, missões e poderes globais
Editor de eventos (seis perguntas), missões, encontros, invasões, cenas;
caminhos de vida, descobertas, mestres, guerra e conquista; os 14
cataclismos, dimensões e portais; os 15 testes da IA; objetivos do jogo
(ambição, campeões, trono, unir ou dominar, missões dos reinos, ameaça em
capítulos, legado).

## Etapa 10 — catálogo, revisão e acabamento
Os 200 poderes do catálogo com matriz de situação, receitas de referência,
conserto de construções, fauna fantástica e chefes, tutorial na hora certa,
editor Sistema, qualidade baixa/média/alta, desempenho medido, duas
revisões, manual e relatório final.

## Versão 1.5 (13/12/2026)
- Barra única de armas e magias (1 a 0, rodinha do mouse), magia na mão
  lançada no botão direito, mãos por magia (nenhuma, uma, duas) com a mesma
  regra para o NPC; chute no Q e golpe de queda (pular + chute).
- Inventário com o desenho de cada item (o próprio modelo), arrastar para o
  corpo, para a barra e para Z/X; clique duplo equipa ou usa.
- Meditação como mesa de ligar peças; peças conhecidas por pessoa; livros de
  peça e tomos de magia (só da própria esfera), à venda e no loot; o NPC lê e
  estuda.
- Mapa com as terras de cada reino na cor da esfera e legenda.
- Derrotado fica 3 minutos no chão (antes 25 s; parecia que morria e voltava).
- Três temas de RPG (pergaminho e couro, pedra e ferro, madeira e bronze),
  nas Opções.
- Corpo suave entre os passos da física (sem trancos); travadas de 100–290 ms
  tiradas (varredura da população em pedaços, grade das construções, A* com
  fila de prioridade, sons preparados ao carregar).

