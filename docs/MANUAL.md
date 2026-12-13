# 7 Esferas — manual

RPG 3D low poly de magia e luta, feito em Godot 4.7. Este manual é para quem
joga e para quem cria (você). Tudo que aparece no jogo pode ser mudado nos
editores, sem programar.

## Como abrir

1. Instale o Godot 4.7 (o mesmo que fez o projeto: 4.7.2).
2. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot`
   da pasta `7esferas`.
3. Aperte **F5** (ou o botão de jogar). Na primeira vez o Godot importa os
   modelos e sons; demora um pouco.

O jogo usa o renderizador Compatibility (o mais leve), que roda bem na
Radeon 680M.

## O menu

- **Continuar** volta ao último mundo jogado.
- **Novo mundo** cria um mundo novo (tamanho e semente) e abre a criação da pessoa.
- **Abrir mundo** escolhe entre os mundos salvos.
- **Arena de testes** é um lugar vazio com todas as magias, para testar.
- **Editores** abre os seis editores.
- **Configurações**: teclas, gráficos (com o atalho de qualidade), som e acessibilidade.

## Controles (padrão; todos mudam em Configurações → Teclas)

| Ação | Tecla |
| --- | --- |
| Andar | W A S D |
| Correr / pular / esquivar | Shift / Espaço / Ctrl |
| Ataque (arma ou soco; segurar = forte) | botão esquerdo |
| Lançar a magia que está na mão (segurar carrega) | botão direito |
| Chute / empurrão | Q / G (pular e chutar: golpe de queda) |
| Defender e aparar | C |
| Mira de precisão | botão do meio ou Alt |
| Barra de armas e magias | 1 a 0, ou a rodinha do mouse |
| Construir (depois trabalhe na obra com F) | N |
| Poções | Z X |
| Interagir, conversar, pegar, consertar, atravessar portal | F |
| 1ª ou 3ª pessoa | V |
| Mapa / personagem / inventário / diário / magias | M / I / B / J / K |
| Meditar | T |
| Companheiros | H |
| Salvar / carregar rápido | F5 / F9 |
| Abrir os editores | F2 |
| Pausa | Esc |
| Ver o que cada NPC está pensando | F3 |

## O começo (o tutorial)

As dicas aparecem sozinhas, uma vez cada, na hora em que fazem sentido: ao
começar, na primeira luta, no primeiro item, perto da primeira pessoa, ao
virar procurado, num chefe, numa dimensão… Dá para desligar ou mostrar de
novo em Configurações → Acessibilidade.

1. Crie a pessoa: nome, esfera de nascença (ela decide o reino), sexo,
   idade, roupa, cabelo e **ambição**.
2. A ambição aparece no canto da tela com os passos para cumprir enquanto
   nenhuma missão está sendo seguida.
3. Converse (F) com quem estiver perto: as quatro opções são conversar,
   negócios, juntos e despedir-se.
4. Medite (T) para descobrir funções da sua esfera: ligue, em ordem, as
   peças que você conhece; a ordem certa é a senha da magia. Peças novas
   se aprendem em livros (livreiro, mercador arcano, baús).

## O jogo, em poucas linhas

- **Vida, fome e morte**: a vida volta com o tempo; a fome (as coxinhas
  embaixo das barras) cai e é preciso comer. Ao morrer, os itens ficam no
  lugar e você cria outra pessoa ou escolhe uma entre cinco do mesmo nível.
  O que você construiu, fundou ou conquistou fica (o legado).
- **Magia**: cada magia é uma sequência de peças (condensar, lançar,
  explodir, feixe, onda, campo, barreira, marcar, tempo, portal…). Jogador
  e NPC usam o mesmo executor. Marcas são efeitos que ficam na pessoa.
- **Barra (1.5)**: armas e magias juntas, de 1 a 0; a rodinha passa por
  todas. Escolher uma arma põe na mão; escolher uma magia põe a magia na
  mão (o botão direito lança). Arma de uma mão e magia de uma mão vão
  juntas; magia de duas mãos guarda a arma; magia de nenhuma mão vai com
  qualquer arma. Cada magia diz quantas mãos pede (no editor de magias).
- **Livros (1.5)**: livro de peça ensina uma peça; tomo ensina a magia
  inteira. Só quem é da esfera do livro consegue ler.
- **Sincronia**: duas pessoas da mesma esfera, com afinidade, lutam juntas e
  ficam muito mais fortes.
- **Mundo vivo**: as pessoas trabalham, treinam, meditam, migram, viram
  fora da lei, formam bandos, viram mestres; reinos guerreiam e conquistam;
  caçadores vão atrás de procurados. Tudo isso continua longe de você e fica
  na crônica (diário → Crônica).
- **Objetivos**: a ambição, os campeões de cada reino (dá para desafiar para
  um duelo na conversa), unir ou dominar os sete reinos, as missões de cada
  reino (com guardas e soldados: Negócios → Trabalho para o reino) e a
  ameaça grande que você escrever.
- **Construções**: tudo é feito de peças que quebram. F perto de uma casa
  quebrada conserta, gastando o material (tora, pedra, palha…).
- **Bichos**: os 12 comuns nascem pelo mundo; dá para domesticar dando
  comida, selar e montar. Os 12 fantásticos só aparecem quando você põe.
- **Cataclismos e dimensões**: os 14 poderes globais mudam regiões inteiras;
  o Arquipélago do Vazio leva uma vila para outra dimensão com portal.

## Os editores (F2 ou menu → Editores)

Todos têm um modo só, desfazer e refazer (Ctrl+Z / Ctrl+Y) e salvam no
mundo aberto.

### Mundo
Esculpir o chão, pintar materiais e biomas, tirar e devolver plantas,
estradas, rios, lagos, regiões com nome (com reino), construir peça por
peça, prefabs (casa, torre…), muros e cercas em linha, ligar mecanismos,
testar destruição, **gerar vila**, pôr moradores e bichos, editar biomas e
materiais, gerador por semente, nível do mar e céu, clima e calendário.

### Magias
A lista à esquerda, a arena no meio e a ficha à direita. Monte a magia com
"+ Peça"; cada peça tem seus valores (com dica em cada um). **Testar** lança
na arena e mostra dano, DPS e consumo. A ficha tem a seção **Poder global**
para os cataclismos: operações em lote, duração, se volta ao normal, e uma
prévia do alcance. Os 200 poderes do catálogo estão todos lá (a situação de
cada um está em `docs/CATALOGO.md`).

### Eventos
Cinco partes:
- **Eventos**: seis perguntas (quando, onde, com quem, condições, o que
  acontece, o que muda depois), com se/senão, chance, repetir, escolha e
  esperar. Validar e Testar mostram o que aconteceria.
- **Missões**: objetivos (chegar, juntar, entregar, derrotar, conversar,
  usar magia, fabricar, proteger, sobreviver, investigar, consertar,
  condições), saídas diferentes, prazo, recompensa e o que acontece depois.
- **Encontros**: o diretor sorteia um por hora, pelo lugar, hora e peso.
- **Ameaça grande**: capítulos com título, texto, missão e evento. Ligue a
  ameaça para ela começar no jogo; cada capítulo começa quando a missão do
  anterior termina.
- **Log e variáveis**: o que aconteceu e por quê.

### Pessoas
Pessoas (aparência, identidade, comportamento, magias, equipamento, marcas,
rotina, renome), culturas, personalidade, falas, profissões, espécies,
**bichos** (corpo por peças, cores, atributos, comportamento, ataques,
**poderes e chefe**, produção e loot, domesticação e montaria, vida), reinos
e leis e crimes.

### Itens
Itens, tabelas de loot, receitas, lojas e serviços.

### Sistema
**Conferir tudo** diz o que aponta para algo que não existe (uma magia num
bicho que foi apagada, um item numa receita…). Também mostra quanto há de
cada coisa e a situação do catálogo dos 200 poderes.

## Salvar

O jogo salva sozinho de tempos em tempos e ao sair. F5 salva na hora, F9
carrega. Cada mundo fica numa pasta própria (Sistema → Abrir a pasta deste
mundo).

## Para quem mexe no projeto

- `docs/PROGRESSO.md` diz onde o trabalho parou; `docs/REGRAS.md` guarda
  cada decisão; `docs/REQUISITOS.md` é a matriz de requisitos.
- Testes: `godot --headless --path . -s testes/rodar.gd` (tem de terminar
  com `0 falhas`).
- Fotos: `ferramentas/foto.sh <roteiro> <pasta>` (roteiros em
  `ferramentas/roteiros/`).
- Dados gerados por script: `ferramentas/gerar/*.py` (itens, bichos, lojas,
  módulos, cataclismos, catálogo).
