# 7 Esferas — regras do jogo

Cópia do documento de regras combinado com o criador (João) em 12/12/2026.
O documento vivo fica em https://claude.ai/artifact/UoG1NHcKyQMd9JXkCdaSNh.
Quando os dois divergirem, vale o documento vivo; atualize esta cópia.

## O que já está decidido

O jogo é feito em Godot, em 3D low poly com textura (o estilo B das provas: chão com grama, terra e pedra texturizados, capim de verdade, luz quente e um pouco de névoa), e o capricho vai para a magia e a luta.

- **Nome**: 7 Esferas.
- **Câmera**: terceira pessoa de ombro, com mira; uma tecla troca para primeira pessoa.
- **Foco**: a magia e a luta são as partes mais importantes; o resto pode ser simples.
- **Divisão do trabalho**: as regras, as técnicas e o conteúdo vêm do criador; o código vem do Claude.
- **Ritmo**: devagar, uma parte por vez, cada parte terminando em algo que dá para testar.
- **Efeitos**: são o charme do jogo; cada magia tem que impressionar.
- **Mapa do editor**: mostra o chão de verdade visto de cima, com a textura do terreno.
- **Terreno**: o chão só é moldado no editor; durante o jogo não dá para cavar.
- **Poderes globais**: entram desde o começo; uma magia pode afetar um reino ou o planeta inteiro.
- **Documento de referência**: o "New Begins — Quatro editores" (docs/ESPECIFICACAO.md) é a especificação completa e é seguido inteiro, com estas exceções: um modo só em cada editor (simples de entender e completo, com grafo no editor de magia quando precisar), a magia montada por peças, cavar só no editor e o nome 7 Esferas. As imagens dele são arte conceitual, só para pegar o estilo; o visual do jogo é o estilo B.
- **Editores**: funções, marcas, mundo, pessoas e eventos do mundo. Um evento é um "e se" liberado para acontecer sozinho: um reino atacar outro, alguém criar uma superfunção, uma festa. Cada editor tem um modo só: simples de mexer e completo (simplicidade com abrangência).
- **Projetos**: um mundo principal, com a capacidade de criar mundos novos, de tamanhos diferentes e personalizáveis. Os nomes dos lugares podem ser dados à mão ou sugeridos por um gerador, e o criador troca.
- **Regra de trabalho**: o Claude não cria nada do jogo sozinho sem perguntar antes.
- **Código**: fica no repositório Generadevde/7esferas.
- **Construir jogando**: o jogador e os NPCs constroem durante o jogo, separado do que o criador constrói no editor.
- **Cavernas**: feitas no editor com peças encaixadas (corredores e salas), porque o chão do jogo não é cavado.

## Pessoas

O player e os NPCs seguem as mesmas regras.

- Cada pessoa nasce numa esfera só e fica nela a vida toda.
- Cada NPC tem necessidades, objetivos, personalidade e evolução.
- Todos podem equipar armas, armaduras, roupas e afins.
- Os NPCs conseguem usar todas as funções e marcas que o criador fizer.
- **Afinidade**: as pessoas têm relações entre si. A afinidade é o que permite a sincronia. Ela sobe quando as pessoas lutam juntas, conversam e se ajudam; cai com o tempo ou quando uma ataca a outra.
- **Começo e morte**: o jogador cria a sua pessoa. Quando ela morre, aparece uma tela para criar outra ou escolher entre 5 pessoas do mesmo nível.
- **Evolução**: lutar, treinar e meditar fazem os atributos subirem. A pessoa também tem nível, e subir de nível aumenta os atributos.
- **Companheiros**: o jogador pode chamar até 3 companheiros para seguir ele.
- **Espécies**: por enquanto só humanos. O jogo já fica pronto para receber outras espécies no futuro.
- **Ciclo de vida**: as pessoas nascem, crescem e envelhecem com o tempo, inclusive o jogador, que pode começar criança. Crianças lutam e podem ser feridas; só são um pouco mais fracas.
- **Fome**: toda pessoa tem pelo menos a necessidade de fome.
- **Esfera e reino**: a esfera da pessoa determina o reino dela. A exceção são os fora da lei, que podem ser de qualquer esfera em qualquer lugar. Alguns reinos aceitam gente de outras esferas, dependendo da relação entre os dois reinos.

## Diálogos

As conversas usam frases prontas, que se juntam com coisas do mundo: pessoas, lugares e o que aconteceu. O jogador conversa por uma árvore de escolhas, com 4 opções de resposta por vez.

## Luta

A luta simula socos, chutes, empurrões e esquivas, junto com a magia. O ritmo fica no meio: corpo a corpo e magia misturados, rápido mas com peso. Shift corre e Ctrl esquiva. Tem aparar (bloquear na hora certa abre a guarda do outro) e estamina (cansa ao bater, correr e esquivar).

- Cada batalha é pela vida.
- A luta faz parte da evolução de quem luta.
- Depois de vencer, alguns deixam o outro vivo e outros são cruéis. Se o player morre, ele continua o jogo com outro NPC.

**Soco e chute**

|            | Soco            | Chute                            |
| ---------- | --------------- | -------------------------------- |
| Velocidade | rápido          | mais lento                       |
| Alcance    | curto           | mais longo                       |
| Dano       | menor           | maior                            |
| Empurrão   | quase nenhum    | joga o outro para trás           |
| Combo      | 3 ou 4 seguidos | 1 ou 2, mais fortes              |
| Risco      | pouco           | se errar, fica aberto um instante |

## Sincronia

Duas pessoas controlam a frequência das suas energias e lutam juntas.

- Só sincronizam duas pessoas da mesma esfera que tenham uma relação entre elas (afinidade).
- Os pontos de combate dos dois aumentam bastante. Pontos de combate são a soma de vários atributos.
- Os ataques dos dois ficam sincronizados.
- A sincronia começa pelo diálogo. Os NPCs também sincronizam sozinhos, entre eles.
- Sincronizar não tem custo extra: cada um gasta a energia normal das magias que usa.

## Animação, som e música

Tudo tem animação e som: golpes, esquivas, magias, passos, o mundo.

- **Música**: o jogo tem espaços onde o criador coloca músicas livres de direitos que ele mesmo baixa. Há espaços por lugar e por situação.

## Magia

A magia se divide em funções e marcas, e se cria ou se estuda meditando.

- **Função**: uso direto. Exemplos: a Esfera Cinérgica e o Olho da Marquesa.
- **Marca**: uso indireto. Pode ser posta na própria pessoa, em outras pessoas ou em lugares. Enquanto existe, vai gastando a energia de quem a criou.
- Uma marca se desfaz quando quem a criou morre.

**Como se aprende**

- Cada magia é criada no editor juntando peças (como Condensar, Lançar, Explodir, Feixe), e a ordem das peças é a sua combinação secreta. Meditando, o player ou o NPC tenta combinações; quem acerta uma descobre aquela magia.
- Algumas magias podem ser aprendidas e passadas para outras pessoas.
- Outras só se desbloqueiam meditando.

## Atributos mágicos

Cada pessoa tem quatro números que dizem quanta magia ela aguenta e o quanto ela é forte.

| Atributo        | O que é |
| --------------- | ------- |
| Energia         | Quanto de magia a pessoa tem para gastar. Quando acaba, ela começa a usar a própria vida. Volta com o tempo. |
| Domínio         | A área em que a pessoa consegue usar uma magia. |
| Fluxo           | A quantidade de magia que a pessoa solta. |
| Força funcional | A força de uma função. Quando duas funções se chocam, a mais forte vence e sobra só a diferença. |

## As 7 esferas

São sete reinos, e cada um domina uma esfera só.

| Esfera         | O que controla |
| -------------- | -------------- |
| Energia        | Energias, luz, escuridão e afins |
| Matéria        | Água, terra, pedra, fogo, gelo e afins |
| Vida           | Mutação, venenos, cura, morte e afins |
| Ancestralidade | Controle mental, alucinação, invocação de mortos-vivos e de seres |
| Peculiaridade  | Funções e marcas específicas, como a marca do dragão, ou funções de outra esfera com uma mudança híbrida e diferenciada |
| Espaço         | Teleporte, buracos negros, gravidade, dimensões |
| Tempo          | Paralisar o tempo, criar cópias antigas de batalhas, avançar, invocar guerreiros do futuro, desfazer ataques, criar ataques futuros |

## Sociedade

A sociedade é simulada de forma leve, só o bastante para as coisas acontecerem, como a economia de um reino. Sem aprofundar. Cada reino simula tesouro, comida, exército, população, ânimo e relações, e esses números são editáveis.

**Gente e desempenho**

O jogo roda no notebook do criador: Ryzen 7, 24 GB de RAM, placa de vídeo Radeon 680M.

- Mais ou menos 50 pessoas por vila, 500 por capital e alguns milhares no mundo, talvez um pouco mais.
- Sem limite fixo de gente: o limite é o que o PC aguenta, como no New Begins.
- Perto do jogador (uns 100 m): simulação completa, com corpo, animação, física, luta e magia.
- Na mesma região: as pessoas seguem vivas (necessidades, objetivos, trabalho), sem corpo; brigas se resolvem por conta.
- Longe: só os números do reino, e eventos por sorteio; as pessoas importantes continuam acompanhadas uma por uma.
- Salva só o que mudou.

## Objetivos

O jogo tem objetivos para não ser só uma caixa de areia. Entram todos estes:

- **Ameaça grande**, com história em capítulos.
- **Ambição pessoal** escolhida ao nascer: ser o mais forte, descobrir as funções lendárias, fundar uma ordem, chegar ao trono, vingança.
- **Legado**: o que o personagem construiu continua depois que ele morre.
- **Os mestres das esferas**: um campeão por reino, inimigo com peso e história.
- **Unir ou dominar os reinos**.
- **Missões dos reinos**: cada reino tem as suas, voltadas para expansão, domínio, economia e afins.

A história do livro das 7 Esferas não entra no jogo. Depois, o criador pode pôr personagens dela como easter eggs ou como missões.

## Mundo vivo

As pessoas se movem porque querem alguma coisa: os objetivos e as necessidades de cada NPC empurram ele pelas estradas.

- **Fora da lei**: surgem da personalidade somada à situação da pessoa; podem crescer até virar uma facção.
- **Bichos**: no mundo, só animais comuns. O editor também cria bichos fantásticos (grifo, dragão, golem…), mas eles só aparecem quando o criador põe, ou como invocação de magia e como chefes.
- **Lugares para explorar**: o criador faz, talvez com um semi-gerador para ajudar.

## HUD e telas

A base é a imagem de referência que o criador fez. Ela é arte conceitual: o jeito das telas vale, o visual segue o estilo B.

- **No jogo**: retrato com nível e nome em cima à esquerda, com 3 barras (vida, energia e estamina); minimapa com o nome do lugar em cima à direita; barra embaixo no meio (1.5: armas e magias juntas, teclas 1 a 0 e a rodinha); poções embaixo à esquerda.
- **Editores**: abas no topo (Mundo, Magias, Eventos, Pessoas, Itens, Sistema); ferramentas à esquerda, a vista 3D no meio e as propriedades à direita.
- **Criador de pessoas**: abas Aparência, Identidade, Comportamento, Habilidades, Equipamentos, Marcas e Rotina; personalidade em etiquetas, motivações e relações em barras.

## Decisões do Claude

O criador pediu que o Claude decidisse estes pontos (12/12). Ele pode trocar qualquer um.

- **Pistas na meditação**: com 2 peças certas no lugar certo, a energia vibra. Quem tem mais percepção também vê quantas peças estão certas.
- **Cancelar marca**: quem criou uma marca pode desfazê-la de qualquer distância, pela tela de magias. Aí ela para de gastar energia.
- **Fim da sincronia**: acaba quando um dos dois encerra, quando eles ficam longe um do outro (mais de 30 m por 5 s) ou quando um desmaia ou morre. Se um morre, o outro fica abalado por 30 s (atributos 15% menores).
- **História da vida anterior**: quando o jogador morre, a vida dele vai para uma crônica que a próxima pessoa pode ler. Os NPCs que conheciam o morto falam dele, os itens ficam no lugar da morte e o que ele construiu continua.
- **Força funcional em poderes abstratos**: projéteis, feixes e barreiras se chocam pela força funcional. Quando o efeito age direto numa pessoa (mente, tempo, espaço), a força funcional de quem lança enfrenta a vontade do alvo (a força funcional dele mais a percepção). Se o alvo for mais forte, o efeito diminui ou falha.
- **Crateras de magia**: magias podem abrir crateras e fissuras na superfície do chão (sem túneis). O jogador continua sem poder cavar à mão.
- **Poderes globais desde o começo**: a escala de cada magia (pessoal, área, vila, região, reino, planeta) já entra na etapa 3, junto com o executor. A etapa 9 completa os cataclismos.
- **Fome**: vai de cheia a vazia em 5 dias do mundo (mais rápido correndo ou lutando). Com fome zerada a vida para de voltar, a estamina cai 20% e a vida desce devagar até 10% — a fome sozinha não mata. A comida chega com os itens (etapa 8).
- **HUD novo (12/12)**: segue a imagem de referência. Teclas novas: I abre a ficha da pessoa, B o inventário (quando existir), J o diário (missões, crônica, vidas passadas), M o mapa. O mapa do mundo só mostra o que a pessoa já viu (110 m em volta) e isso fica salvo com o mundo, valendo para todas as vidas. Sem missões, o canto dos objetivos mostra a ambição.
- **Magias que a pessoa já sabe ao nascer**: as marcadas "inicial" no editor, da esfera dela. Por enquanto: Lança Solar e Pulso Arcano (Energia), Bola de Fogo (Matéria), Toque Restaurador e Veneno Progressivo (Vida), Teleporte Ocular (Espaço), Relâmpago Atrasado (Tempo).
- **Domínio**: limita o tamanho das áreas (explosão, onda, campo, barreira) conforme a escala da magia; não limita o alcance de projéteis, feixes e teleporte.
- **Fluxo e carga**: multiplicam o dano. **Força funcional**: decide os choques (projétil contra projétil, feixe contra feixe, contra barreira).
- **Golpes contínuos** (feixe, campo) machucam sem travar a pessoa a cada toque; golpes de magia não podem ser aparados, só defendidos.
- **Marca sem energia**: a marca gasta a energia de quem criou; quando essa energia acaba, a marca se desfaz (não passa a gastar a vida, para ninguém morrer sem perceber).
- **Mente contra vontade**: medo, confusão, controle, provocação, sono e silêncio comparam a força funcional de quem lança com a vontade do alvo (força funcional e percepção). Vontade maior diminui o tempo; muito maior, resiste.
- **Meditação**: cada tentativa passa 15 minutos no mundo e gasta 5 de energia; com percepção 16 ou mais a pessoa vê quantas peças estão certas. Descobre só magias da própria esfera.
- **Magias iniciais das outras esferas**: Ancestralidade (Guardião Ancestral, Sussurro do Medo) e Peculiaridade (Marca do Guardião).
- **Biomas do clima**: o gerador sorteia calor e umidade pelo mapa (esfria com a altura) e escolhe o bioma pelas faixas de cada um. Da lista dele, os que o clima escolhe sozinho são: campos, floresta temperada, pinheiros, floresta tropical, savana, deserto, tundra, neve, pântano e montanha. Praia, mangue, vulcão, floresta de cogumelos, terras corrompidas e zona cristalina só aparecem onde forem pintados. Faltam (precisam de forma própria): cavernas, recifes, ilhas flutuantes e vazio cósmico.
- **Perigos dos biomas**: frio (de noite, nevando ou no inverno) faz a fome cair 1,5 vez mais rápido; calor (de dia) deixa a estamina voltar 30% mais devagar.
- **Estações**: com 4 estações no calendário, a ordem é primavera, verão, outono, inverno; o verão esquenta e seca o capim, o inverno esfria (a chuva vira neve onde já é frio).
- **Fluidos**: água, lava (queimadura, nado bem lento), ácido (veneno) e fluido mágico (só brilha, sem efeito, até ele dizer qual). Todos editáveis em dados/fluidos.
- **Rio**: o criador clica da nascente até a foz; a água nunca sobe, e onde o chão sobe o leito é cavado (vira cânion). Onde cai rápido vira cachoeira.
- **Editor de mundo salva sozinho ao sair** (lagos, rios, regiões e biomas já salvam na hora).
- **Construções**: as peças são feitas de caixas, cunhas e cilindros com a cor do material (low poly puro). Vida = vida do módulo × vida do material; madeira e palha pegam fogo e o fogo pula para a peça vizinha; o que perde a ligação com o chão cai. Dormir só depois das 19h (acorda às 6h, vida e estamina cheias).
- **Vida dos NPCs**: as profissões de base são lavrador, ferreiro, artesão, taverneiro, comerciante, guarda, soldado, sacerdote, aventureiro e sem ofício (nomes de ofício, editáveis). Necessidades além da fome: sono, companhia e lazer. Criança e quem é muito mais fraco foge; guarda e soldado encaram. Moradores: uma pessoa por cama; quem mora junto é família.
- **Conversa**: as 4 opções são Conversar sobre o lugar (notícia, vida aqui, magia, voltar), Comerciar (ou Sincronizar, se for companheiro), Venha comigo (ou Pode ir) e Despedir-se. Notícias vêm só da memória da pessoa; o que ela não viu é dito como boato. A pessoa decide se vira companheira (afinidade, sociabilidade, lealdade, coragem contra prudência e trabalho).
- **Sincronia**: +35% em força, agilidade, resistência, fluxo, força funcional e defesa; quem sobra fica com 80% por 30 s. Pede afinidade 60 dos dois lados.
- **Renome**: vitória dá nível do derrotado × 8 (quase nada se ele era muito mais fraco); descoberta dá 100 (lendária 500); o mesmo feito no mesmo dia rende cada vez menos. Os títulos de exemplo do documento estão em dados/titulos, editáveis.
- **Conversa (8/B)**: a conversa ganhou grupos para caber em 4 opções: Conversar… (notícia, vida aqui, magia), Negócios… (comerciar; pagar a multa, se for guarda e você estiver procurado), Juntos… (venha comigo/pode ir, sincronizar, entrar na sua facção) e Despedir-se.
- **Reinos**: os 7 reinos são os das culturas (um por esfera). Todos começam iguais: 5000 de tesouro, 4000 de comida, 300 de exército, 6000 pessoas, ânimo 60%, imposto 8%, relações 0. Com todos os 11 crimes proibidos. Cada região do mapa escolhe o reino no editor de mundo. Tudo editável em dados/reinos.
- **Crimes**: furto, roubo, agressão, assassinato, invasão, saque, destruição, ataque a comerciante, a caravana e a autoridade, traição e função proibida, cada um com gravidade, multa e recompensa (em dados/crimes). Testemunha = quem está a até 25 m e não é do grupo de quem fez; sem testemunha fica "alguém" na crônica e ninguém é procurado. Bater em alguém pela primeira vez é agressão (num comerciante ou guarda, o crime é o deles); matar é assassinato; abrir baú na casa dos outros é furto; quebrar construção alheia é destruição.
- **Procurados e guardas**: guarda que viu vai atrás na hora; guardas do reino perseguem procurados a até 30 m. A recompensa é paga uma vez só para quem matar ou derrotar o procurado. Pagar a multa a um guarda perdoa.
- **Bandidos**: saem da própria população (sem ouro, com fome, pouca honestidade, muita ganância). Viram fora da lei e atacam quem não é do bando; bando com 3 ou mais vira facção e monta um acampamento.
- **Facções**: tipos Ordem, Companhia, Guilda, Bando e Clã; cargos Líder, Comandante e Membro. O salário é pago uma vez por dia do tesouro; cada dia sem pagar tira 15 pontos de lealdade (de 100) e abaixo de 20 a pessoa deserta (perde 20 de afinidade). NPC ambicioso com renome funda a própria ("Ordem/Companhia/Bando de <nome>"). Ordens por agora: livre, seguir, defender aqui, patrulhar, treinar, voltar para casa.
- **Bichos (8/C)**: o corpo é feito de caixas por peças (low poly puro, sem modelo de fora) e qualquer forma anda, trota, galopa, pasta, deita, morde e voa sem código por espécie. Bicho usa a mesma luta e o mesmo corpo de regras das pessoas (vida, estados, marcas). Quando a vida acaba, o bicho morre direto (não fica "derrotado"). Caçar não é crime. Densidade: bandos esperados por área de 128 m (galinha e ovelha 0,12; vaca e cabra 0,1; porco 0,08; lobo 0,07; cavalo 0,06; gato 0,05; burro, cão e águia 0,04; urso 0,025). A cada 6 dias, um bando que perdeu bicho ganha um filhote.
- **Domesticar**: dar na mão a comida que a espécie aceita, no máximo uma vez a cada 2 horas do mundo. Na primeira vez fica habituado (não foge mais de você e deixa tirar leite e lã); depois de N vezes (galinha e ovelha 2, vaca e burro 3, cavalo 4) é seu e passa a seguir. Lobo, urso e águia não se domesticam. Montar pede sela (fabricada com 4 couros e 1 tora).
- **Lobos**: caçam de noite ou com muita fome; só atacam gente com a fome bem baixa e em bando de 3 ou mais. Urso defende 9 m em volta dele.
- **Gerar vila (8/D)**: aldeia (7 casas, 3 ruas), vila (14 casas, 4 ruas), cidade (26 casas, 6 ruas). Toda vila tem taverna e oficina; vila e cidade têm templo; celeiros na borda; torre e guarita nas entradas (pode desligar). A vila nasce "Aldeia/Vila/Cidade sem nome" — o nome é seu.
- **Três níveis**: perto (110 m) com corpo; região (até 600 m) segue a cada meio segundo; longe, de hora em hora. Bando de fora da lei longe do jogador ataca quem mora a até 260 m do acampamento (chance de 15% por bandido por dia); quem é mais forte ganha (mesma conta de pontos de luta); morrem 1 ou 2, o bando leva metade do ouro de quem mora ali e todo mundo de lá lembra.
- **Lojas**: os 13 modelos do documento (preços de estoque iguais ao valor do item). Preço de compra = valor × regional × oferta × reputação (afinidade até -20%, reputação no reino até -10%). A loja paga 45% na revenda (editável). Oferta e demanda vem desligada em todos os reinos. Horário: 7h às 19h (taverna 8h às 23h, mercearia 6h às 18h, ambulante o dia todo).
- **Serviços**: pernoitar 8, curar 12, treinar 15, ensinar função 60 + 3× o custo da magia (só da sua esfera, só o que o mestre sabe), escolta 20 por um dia, viajar 10 + 1 a cada 40 m, treinar bicho 20 (até 5 vezes), galinha 12, ovelha 30, cão 45, cavalo 160.
- **Eventos sem grafo (9/A)**: o editor de eventos é um modo só, com as seis perguntas. Histórias com ramos se montam com as ações "se/senão", "com chance", "repetir", "escolha do jogador" (cada opção com suas ações) e "esperar" (em horas do mundo, salva no meio). Grafo só no editor de magia, como você pediu.
- **Disputa entre eventos**: se dois eventos mexem na mesma porta, no tempo ou na hora no mesmo instante, fica o de prioridade maior; o outro aparece no log como bloqueado. Um evento chamando outro para depois de 8 níveis.
- **Missões**: a recompensa é paga uma vez só; a mesma missão não se repete (a não ser que marque "pode ser feita de novo"). Missão com várias saídas termina pela primeira saída que ficar completa.
- **Mundo vivo (9/B)**: por dia, quem está longe pode: arrumar trabalho (6% ao dia; o ofício sai da personalidade), aposentar depois dos 62, virar caçador de recompensas (aventureiro corajoso e ganancioso), treinar (+0,2 num atributo, até 40), descobrir uma função da própria esfera meditando (chance pequena, maior com percepção, curiosidade e para sacerdote), virar mestre (5 funções da esfera e renome 300), largar o crime (com ouro e alguma honestidade), mudar de povoado (25% ao dia se a região foi destruída; pouco se o reino está infeliz). Inimizade de -50 com orgulho vira rivalidade; quem mata alguém querido vira alvo de vingança da família e dos amigos. Boatos de até 7 dias chegam a quem mora a até 600 m.
- **Guerra**: relação entre reinos piora com crimes de gente de um reino no outro e quando um reino passa fome (cobiça o mais rico); chegou a -60, é guerra. Na guerra os exércitos se gastam; quem fica com menos de 25% do exército do outro perde uma região (povoado primeiro) e vem a paz. Região com 3 construções desabando no mesmo dia fica "destruída".
- **Cataclismos (decisões do Claude, editáveis)**: cada um é uma magia comum (as peças fazem o espetáculo perto de quem lança) com operações em lote. Valores escolhidos: custo 180, recarga 900 s, aprende-se por evento. Quem lança não é atingido pelo próprio cataclismo; uma peça sem dano não conta como agressão. Aurora do Fim dura 6 h e volta ao normal; Ruptura, Oceano de Cinzas e Evolução ficam para sempre; Lei do Inquebrável protege 24 h contra impacto, fogo e corte; Silêncio do Relógio para o mundo por 20 segundos reais (o relógio do jogo fica parado, então conta em segundos); Retorno da Era Perdida volta ao retrato do começo do dia (guardo 3 dias), revive quem morreu ali e não devolve o que já foi saqueado; Chamado das Eras traz até 8 espíritos aliados por 2 h, de quem morreu no mundo e das vidas passadas; Marca do Titã dura 6 h e cada golpe vira dano em construções e onda de choque.
- **Mundo vivo, regras novas (decisões do Claude)**: caçador de recompensa só vai atrás de quem vale 20 de ouro ou mais e de quem ele acha que vence (força × coragem); sem crueldade captura, com crueldade pode matar. Fora da lei soltos a até 400 m se juntam num bando (lidera o mais cruel e ambicioso). Larga o ofício quem tem medo num ofício perigoso (soldado, guarda, aventureiro) ou é pobre e ambicioso num ofício que não dá; procura outro depois de uma semana. Vizinhos (mesma área de 48 m) ganham afinidade todo dia; com 60 dos dois lados viram amigos. Facção com líder NPC tenta chamar uma pessoa por dia. Quando morre um líder, mestre, famoso (renome 300) ou alguém com cargo: o membro mais leal, famoso e ambicioso assume, a lealdade de todos cai um pouco, o reino perde ânimo e, se quem matou é de outro reino, a tensão sobe muito.
- **Objetivos (decisões do Claude, valores editáveis no código)**: ambição "o mais forte" = mais forte que os campeões e o primeiro de todos em pontos de combate; "lendárias" = as funções lendárias da própria esfera (os cataclismos não contam); "ordem" = liderar uma facção com 5 membros; "trono" = reputação 80 num reino, renome 1000 e vencer o campeão dele, aí a coroação é automática; "vingança" = um fora da lei forte (nível +4, com bando, procurado pelo crime) que vive na região mais longe de onde a pessoa começou. O texto do motivo é genérico ("acabou com a sua família") e fica numa constante para você trocar. Campeão de cada reino: mestre da esfera do reino, nível 18, com as 6 funções mais caras da esfera (sem lendárias), mora na capital (ou numa região do reino); só existe se o reino tem região no mapa. Duelo: pelo menu "Juntos…" da conversa com o campeão; quem cai não morre; vencer em duelo dá respeito (+20 de reputação), vencer fora do duelo tira (−10). Unir: reputação 60 e o campeão vencido (ou amigo). Dominar: governar o reino ou ter todas as regiões dele num reino que você governa. Governante está acima das leis do próprio reino. Missões dos reinos: no menu "Negócios…" de guarda e soldado, até 3 por vez, uma de cada tipo. Ameaça grande: o sistema existe, a história é sua (nenhuma ameaça vem escrita).
- **Catálogo dos 200 (decisões do Claude, editáveis no editor de magias)**: nome e descrição são os seus; as peças, a raridade, o custo e a recarga fui eu que escolhi. Lendárias (só meditando): Fortaleza Emergente, Ressurreição, Renascimento Floral, Evolução Quimérica, Possessão, Rei dos Espectros, Coroa dos Sete Selos, Nome Proibido, Sala Impossível, Colapso de Dimensão, Constelação de Singularidades, Duelo Fora do Tempo, Ciclo de Cinco Instantes, Transcendência Temporal, Exército de Ecos, Último Segundo. Onde a descrição pede algo que ainda não existe (voo para pessoas, ilusão diferente para cada um, inventário à parte, conteúdo seu como fatos e diálogos), o poder faz a parte possível e fica "parcial" ou "bloqueado" com a nota em docs/CATALOGO.md.
- **Conserto**: cada peça custa o material dela (madeira: 1 tora; palha: 2 palhas; pedra e tijolo: 1 pedra bruta; rocha e cristal: 2; ferro: 1 lingote; tecido: 1). Conserta primeiro o que caiu, de baixo para cima. Os moradores consertam até 3 peças por dia quando o jogador não está perto.
- **Fauna fantástica (decisões do Claude)**: os 12 do seu documento existem como espécies que não nascem sozinhas (você põe no editor, por evento ou invocação). Corpo, cores, números e magias fui eu que escolhi, com as peças e magias que já existem; o peixe dimensional e a serpente usam o corpo de quadrúpede com pernas mínimas porque o gerador de corpo ainda não faz corpo sem pernas. Chefes (dragão de tempestade, Colosso do Vazio, Devorador de Eras): fases quando a vida cai (60/30%, 70/35%, 66/33%), cada fase com uma magia e um aviso; o Devorador tem uma fase sem magia para você ligar a um evento regional.
- **Dicas do tutorial**: aparecem uma vez cada, quando a situação acontece; ficam salvas na configuração (valem para todos os mundos).
- **Dimensões**: o Arquipélago do Vazio cria uma dimensão com terreno próprio (semente do nome, céu roxo, menos luz). A vila vai inteira com os moradores, fica um portal no lugar dela e outro lá para voltar. O nome da dimensão vem do cataclismo dele; outras dimensões são criadas no editor ou por evento.
- **Invasão**: as ondas nascem um pouco fora do lugar a defender e vão para ele; guardas e soldados enfrentam; na última onda, com 70% caído, o resto foge (conta como vitória). Perde se o jogador morrer ou se ficar sem defensor por uns segundos.
- **Armaduras (Plano 100, decisões do Claude, tudo editável no editor de itens)**: os lugares do corpo são cabeça, ombros, torso, capa, costas, mãos, cintura, pernas, pés, amuleto, dois anéis, acessório, arma e mão esquerda; você pode criar lugares seus (Itens → Lugares do corpo). Defesa por tipo de dano em porcentagem (corte, impacto, perfuração, fogo, gelo, raio e as 7 esferas), no máximo 80%, pode ser negativa (ferro conduz raio: −12%). Absorção tira um tanto fixo de cada golpe. Peso: aguenta 6 + 0,6 × força sem perder nada; cada ponto acima tira 3% de mobilidade (até 60%) e deixa a esquiva 5% mais cara. Barulho: cada ponto faz o inimigo notar de 2,5% mais longe (de 70% a 160%). Durabilidade: cada golpe recebido gasta 8% do dano em cada peça; quebrada não protege (aparece escura) até consertar na forja (metal), na bancada (tecido e couro) ou com o ferreiro (por ouro). Conjuntos: Dragão (2 peças: +10% fogo; 3: +3 resistência; 5: Marca do Dragão), tecido, couro e ferro (4 e 7 peças). A Armadura do Dragão virou um conjunto de 5 peças (elmo, armadura, manoplas, grevas, botas) porque o seu documento diz que a Marca vale "enquanto o conjunto está completo"; os nomes das 4 peças novas fui eu que pus. Marca de item ou conjunto não gasta energia e não some se outra fonte (a magia) também a segura. Gemas e runas com regras: somar, multiplicar, só a maior, a última substitui, até o limite, não acumula. Manto do Vazio: −40% de dano espacial e o poder "Atravessar barreiras" (6 s, recarga 30 s). Paredes de magia agora seguram inimigos e deixam aliados passarem; cúpula parada segura todos. Botas de Cronávia: a imagem residual leva o próximo golpe de perto em até 1,4 s depois da esquiva. Roupa cosmética: "Vestir por cima" muda só a aparência; "Esconder" tira só o visual. Os NPCs se vestem pelo ofício (campo equipamento da profissão). Roupa protege do clima (frio e calor das regiões).
- **Gente perto do jogador, por peso (decisões do Claude)**: sem teto fixo. Cada corpo pesa 1 (bicho 0,7); em luta pesa 1,6; a 35–70 m pesa 0,7 e passa a pensar e se mexer a cada 2 quadros; depois de 70 m pesa 0,45, pensa e anima a cada 3–4 quadros, anda sem o motor de física e não esbarra em gente. Quem entra em luta volta na hora ao detalhe total. O jogo olha os quadros por segundo uma vez por segundo: com gente esperando e os quadros no alvo (60, muda em Configurações → Gráficos), a capacidade sobe 8%; abaixo de 85% do alvo por 2 s, desce 10%; abaixo da metade, desce na proporção na hora. Nunca menos que 16. Quando desce, quem está mais longe (nunca a menos de 15 m) volta a viver só no registro, sem perder nada. Bichos usam até 40% do orçamento, para as pessoas virem primeiro. Corpos novos são criados um pouco a cada quadro (até 3 ms), os mais perto primeiro. F3 mostra tudo isso na tela.
- **Povoados e famílias (decisões do Claude)**: aldeia com 6 casas (uns 20), vila com 14 (uns 50), cidade com 40 e um anel de rua (uns 150), capital com 135 casas, 10 ruas saindo da praça e 3 anéis (uns 500), mais oficinas, tavernas, templos, celeiros e torres conforme o tamanho. Móveis novos: cama de casal e beliche (dormem dois). Cabana: uma pessoa; casa: casal e dois filhos no beliche; casa de dois andares: casal, dois no beliche e um terceiro adulto (avô, avó ou um filho crescido). Gerado aqui: vila com 47 moradores; capital com 489 em 170 prédios. A casa de dois andares agora tem o vão da escada aberto (antes ninguém conseguia subir) e os NPCs acham caminho dentro de casa entre os móveis e pela escada.
- **Senhas e maestria (13/12)**: ele escolheu o caminho A para as senhas (peças na ordem + selos, 4 a 6 passos, única na esfera). Decisão do Claude: os selos são os 7 símbolos das esferas. Maestria pedida por ele ("quanto mais usa, mais forte e mais rentável"); os números (10 níveis, +5% de força, −4% de energia, −3% de recarga por nível) foram decisão do Claude e ficam no editor de magias.
- **Torre e fases (13/12)**: pedidos dele. Decisões do Claude: a torre reforça Força por padrão (+10% por torre, alcance 8 m, máximo 5 por pessoa, resistência 150, dura 60 s, até 10 m de quem lança), a fase sobe a cada 0,8 s segurando e cada fase deixa a magia 25% maior. A magia "Torre de Reforço" (Matéria) tem nome provisório. Tudo muda no editor de magias.
- **Armadura gigante (13/12)**: o que ele escolheu está no PLANO_100 §14. Decisões do Claude: 7 m de altura, resistência 400, 3 de energia por segundo, golpes ×3 com 4,5 m de alcance, 30% mais lento, 40 s no máximo, a magia fica na esfera Energia mas a cor é a da esfera de quem lança, e o nome "Armadura Gigante" é provisório. Tudo muda no editor de magias (peça Colosso).
- **Combate (Plano 100, decisões do Claude, tudo em Pessoas → Regras da luta)**: Y tocado pede rendição ao inimigo da frente (até 12 m); Y segurado 0,8 s rende o jogador. Abaixo de 25% da vida o NPC pensa em se render ou fugir (de 5 em 5 s). Rendido: ajoelha, ninguém é inimigo dele, fica até 90 s ou até quem venceu se afastar 15 m. Recusou: só ouve de novo depois de 20 s. Quem aceita: guarda, soldado, caçador e o jogador prendem quem é procurado (recompensa); o jogador procurado que se rende ao guarda paga a multa, e sem ouro que chegue os guardas levam o que ele tem e a procura acaba; bandido leva 50% do ouro; os dois se poupam até o fim do dia. O cruel (chance pela crueldade) continua, e apanhar acaba a rendição. Reforço: ouvido até 35 m, uma vez a cada 30 s. Aparo perfeito: 0,08 s (o aparo comum segue 0,22 s), quem bateu fica aberto 1,5 s e volta 20 de estamina. Contra-ataque: ×1,5. Montado: +0,6 m de alcance, +6% de dano por m/s da montaria (até ×1,6), a montaria leva 25% do golpe no cavaleiro, empurrão acima de 7 derruba. Nenhuma fala nova foi escrita: os avisos são de tela ("Fulano se rendeu").
- **Evolução de NPC (Plano 100, decisões do Claude, tudo em Pessoas → Vida e gerações)**: casal com afinidade 70 dos dois a partir dos 18 anos (1% por dia); filho só de casal de mulher e homem, a mãe de 18 a 45 anos, 0,12% por dia (uns 2 anos e meio entre filhos), no mínimo 300 dias entre filhos, até 4. O filho pega a esfera de um dos pais (sorteio), o reino e a casa da mãe, o cabelo de um dos dois e o jeito na média dos dois com um pouco de sorte; o nome vem dos nomes da cultura. Irmãos e pais não casam. Velhice: o risco começa aos 65 (2% ao ano) e quase triplica a cada 8 anos; ninguém passa de 110. Herança: cônjuge; senão filhos (repartem o ouro, as coisas vão para o primeiro); senão pais e família; senão o tesouro do reino. Mestre: até 3 discípulos de 12 a 30 anos, até 300 m; aprende 3% por dia × percepção/10; forma-se sabendo 60% das funções do mestre; o jogador é aceito com afinidade 10 ou renome 50 e paga metade pela aula. Desafio: ambição 0,7 e orgulho 0,5, força de 80% de quem está no lugar, 2% por dia; quem perde o desafio perde um pouco de orgulho; o líder vencido muito orgulhoso (acima de 0,8) sai da facção.
- **Personalidades (Plano 100, decisões do Claude)**: as 23 vivências e quanto cada uma muda (de 0,01 a 0,05) estão em Pessoas → Vivências; um traço anda no máximo 0,06 por dia; o jogador não muda sozinho. Traição: risco = (1 − lealdade) × 0,4 + (1 − honestidade) × 0,3 + ganância × 0,2 + crueldade × 0,1 − afinidade/200; acima de 0,55 pode trair, com (risco − 0,55) × 25% por dia (metade disso para membro de facção, que soma a falta de lealdade na facção); leva até 30% do ouro × ganância (só quem tem ganância acima de 0,5); ataca só se a crueldade passa de 0,6 e o líder está abaixo de 50% (na luta, de 30%). Afinidade abaixo de −15: vai embora sem levar nada.
- **Animais (Plano 100, decisões do Claude)**: a serpente tem 7 segmentos e a cauda em 2 pedaços; o peixe nada a 0,7 m de fundo e, em água mais rasa, se debate; fora d'água o peixe aguenta 8 s e depois perde 3 de vida por segundo. Bicho com sede abaixo de 35% procura água até 60 m e lembra o lugar por 2 minutos. Voo montado: sobe 7 m/s, desce 9 m/s, teto de 60 m, gasta 1,5 de fôlego por segundo. Treino: 30 minutos, 20 de fôlego do dono e 30 do bicho; especialidades Luta (+10% força e defesa por grau), Corrida (+8% velocidade, +10% fôlego), Carga (+10% vida e resistência, +5% fôlego) e Guarda (+15% percepção, avisa de 18 a 34 m). Os nomes das especialidades são só funcionais; tudo muda no Registro "treino_bicho".
- **Reinos (Plano 100, decisões do Claude, tudo em Pessoas → Diplomacia e Moedas)**: aliado a partir de 50, rival abaixo de −20, hostil abaixo de −45 (a guerra segue começando em −60). Por dia: aliança 5% (relação ≥ 50), comércio 5% (≥ 10), embaixada 3% (entre hostil e aliado, dura 120 dias, +0,6 por dia). Quem perde a guerra feio (exército menor que a metade) depois de 5 dias pede a paz com 15% por dia: tributo de 2% do tesouro por 60 dias e paz garantida por 60 dias. O aliado entra na guerra com 60% × (0,5 + ânimo). Batalha: 12% por hora nas terras de quem está em guerra, a 70 m, de 6 a 14 soldados, perdedor −4% de exército e vencedor −1%, acaba em 5 minutos se ninguém cair. Caravana: 50% por dia, até 4 na estrada, 1,6 m por minuto do jogo, vale de 80 a 240, de 1 a 3 guardas, rende 10% do valor para cada reino. Moeda própria: nenhuma vem pronta; taxa de troca padrão 10%. Facções: bando e quem não é bando viram inimigos; líderes com afinidade 40 se aliam, com −40 brigam.
- **Funções e Marcas (Plano 100, decisões do Claude)**: voo de pessoa só com uma Marca de especial "voar" (no ar, pular de novo começa a voar; sobe 6 m/s, desce 8 m/s, teto 80 m; gasta o que a Marca drena). Copiar poder dura 30 s por padrão e some ao carregar o jogo. Bolsão com 8 espaços por padrão (o Bolsão Dimensional dá 12); o que está lá não cai quando a pessoa morre. Ponte até 20 m e escada em degraus de 30 cm; somem em 30 s. A Pele de Espinhos devolve 30% do dano; a Adaptação Elemental acumula defesa separada para fogo, gelo, corte e impacto; a Lua Partida dá força e agilidade de noite e defesa e percepção de dia; o Voto do Guardião leva você até o aliado com menos de 30% da vida.
- **Mapa (Plano 100, decisões do Claude)**: povoados por reino num mundo novo: 1 capital, 2 vilas e 3 aldeias (muda na tela "Novo mundo"); capital do tamanho "capital" em 4 km, "cidade" em 2 km e "vila" em 1 km. Os nomes das capitais são os das culturas dele; os das vilas e aldeias saem do gerador de sílabas dos nomes de exemplo de cada cultura (trocáveis no editor). Construções montadas só até 420 m do jogador (saem a 520 m). Chãos novos: lama (velocidade 0,75), cascalho (0,95, som de pedra), musgo (1,0) e cinzas (0,92); os nomes são rótulos de função.
- **Editores (Plano 100, decisões do Claude)**: a aba "Natureza" é o criador de plantas, pedras e cristais; as plantas do jogo base podem ser mudadas (a mudança fica no mundo) e voltam ao original. Os nomes das formas de carimbo (morro, cratera, platô, duna, vale) e das plantas novas ("Cristal novo"…) são rótulos de função. O relevo copiado é medido a partir da borda da área (o que sobe acima do chão em volta continua subindo onde for colado). "Ir ao instante" na linha do tempo roda 4 vezes mais rápido com 4 vezes mais passos de física.
- **Atalhos e música (pedidos dele em 13/12)**: Q, E e R são atalhos de arma (escolhidos no Inventário; apertar põe a arma na mão e a de antes volta para a bolsa); as magias ficam em 1 a 7 (as que estavam em Q, E e R foram para 5, 6 e 7). Música por momento: menu, explorar, vila, luta, chefe, perigo e vitória, com as 29 faixas CC0 de docs/MUSICAS.md; troca suave de 2,5 s; silêncio entre faixas ao explorar (25–70 s), na vila (8–25 s) e no perigo (20–50 s); luta e chefe emendam. Perigo = de noite fora dos povoados; vila = dentro de um povoado; chefe = fase de chefe ou cataclismo perto; vitória = a luta acabou e o jogador derrubou alguém. Cada região pode ter um momento fixo ou um arquivo próprio; o mundo pode ter músicas suas em musica/<momento>/.
- **Começos (Plano 100, decisões do Claude)**: kits e lugares por ofício e ambição em dados/comecos/base.json (os números são do Claude e editáveis).
- **Níveis dos bichos (pedido de 13/12)**: cada região começa no nível 1 e sobe +1 a cada 2 dias do mundo; os bichos soltos ficam com o nível da região quando aparecem e a cada dia novo (nunca descem). Cada nível: +12% de vida, +6% de força, resistência e defesa, +3% de agilidade e percepção (números do Claude, editáveis em Editor de pessoas → Níveis dos bichos); a região pode somar níveis ("Nível +" no editor de mundo). Chefes têm o nível deles; bichos mansos e de dono não sobem (opção no editor). Quem derrota ganha XP pelo nível (a regra das pessoas).
- **Menu inicial (pedido de 13/12)**: Continuar (mostra o mundo, quem joga, o nível e o dia), Novo jogo, Carregar, Opções, Editores, Arena de testes, Atualizar (pelo GitHub, que é público: procura, mostra as novidades, baixa só se não precisar mexer em mudanças da pasta e reinicia), Créditos (com as músicas) e Sair.
- **Decisões menores da conversa**: um modo só em todos os editores (os documentos falam em três); as 4 opções do jogador na conversa são ações (conversar sobre o lugar, comerciar, chamar para seguir, despedir-se), as falas do NPC vêm do banco; a moeda começa como "Ouro"; barra de magias 1 2 3 4 Q E R.
- **Versão 1.5 (pedidos de 13/12)**: magia na mão (rodinha escolhe, botão direito lança, segurar carrega); armas e magias na mesma barra de 10 (1 a 0), a rodinha passa em todas; arma pequena e magia de uma mão juntas, e cada magia diz quantas mãos pede (nenhuma, uma, duas); pular e chutar dá um golpe de queda; inventário com o desenho dos itens e mais fácil de pôr na barra e equipar; NPC "que morre e volta" era o derrotado levantando; mapa com a área das esferas; criar magia parecido com o craft do New Begins, aprendendo por livros e só da categoria da esfera; livros se compram ou se acham, sem um lugar só; tema de RPG escolhido por foto (falta a escolha dele).
- **Decisões do Claude na 1.5 (editáveis)**: barra com 10 espaços; chute no Q; com arma de duas mãos e magia que pede mão, a arma é guardada e o ataque sai de punho até escolher a arma de novo; regra das mãos pelas peças (duas: invocar, portal, torre, colosso, gravidade, ambiente, feixe, chão, bolsão e poderes globais; nenhuma: marcar, efeito, tempo, esperar, anular, copiar, trocar; o resto, uma); golpe de queda a partir de 0,7 m do chão, dano 16 × força da queda, área 2,2–3,2 m; derrotado fica 180 s no chão (o jogador, 25 s); peças conhecidas = as das magias que a pessoa já sabe; aprender uma magia ensina as peças dela; selos todo mundo conhece; um livro por peça de cada esfera (raro para as peças menos comuns) e um tomo por magia que pode ser ensinada; livreiro com 8 livros e mercador arcano com 3, mais da esfera do reino; baús, viajantes e chefes podem deixar livros; NPC longe lê os livros que tem e às vezes estuda uma peça (mais sacerdote e mestre).

## As 10 etapas

Ver docs/PLANO.md (com a lista detalhada do que entra em cada uma).

## Exemplos de técnicas

| Técnica          | Esfera        | Tipo            | Como é |
| ---------------- | ------------- | --------------- | ------ |
| Esfera Cinérgica | Energia       | Função          | Uma esfera vermelha que se condensa e depois dá a grande explosão |
| Olho da Marquesa | Energia       | Função lendária | Lança uma grande quantidade de energia pelos olhos |
| Marca de elite   | Vida          | Marca           | Quem tem a marca dobra os seus atributos |
| Marca do dragão  | Peculiaridade | Marca           | Dá superforça |
