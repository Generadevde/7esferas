# Plano 100 — levar cada parte do jogo a 100

Pedido do criador em 13/12/2026: juntar as notas de 0 a 100, trabalhar uma
parte por vez até terminar, revisar e dar as notas de novo (meta: 100).

**A régua**: 100 = tudo o que os documentos dele pedem para aquela parte
(ESPECIFICACAO, ITENS_OBJETOS_ANIMAIS_ECONOMIA, IA_MUNDO_VIVO, CULTURAS,
RENOME_FACCOES_EXERCITOS, REGRAS) funciona e foi testado rodando. Conteúdo
que é dele (história da ameaça grande, fatos, diálogos, cenas) não conta
contra a nota: o sistema tem de estar pronto para ele escrever.

## Notas de partida

| Parte | Nota | Ordem |
| --- | --- | --- |
| Armaduras | 50 | 1 |
| Loot | 55 → feito | 2 |
| Armas | 70 → feito | 3 |
| Consumíveis | 75 → feito | 4 |
| Itens | 80 → feito | 5 |
| Itens no chão | 70 → feito | 6 |
| Aleatoriedade | 70 → feito | 7 |
| Combate | 85 → feito | 8 |
| Evolução de NPC | 75 → feito | 9 |
| Personalidades | 80 → feito | 10 |
| Animais | 75 → feito | 11 |
| Reinos | 85 → feito | 12 |
| Marcas | 85 → feito | 13 |
| Funções | 85 | 14 |
| Mapa | 80 | 15 |
| Editores | 85 | 16 |
| Fator replay | 65 | 17 |
| Jogabilidade | 60 | 18 |

A ordem segue a dependência: equipamento e loot primeiro (combate, replay e
jogabilidade dependem deles); jogabilidade por último, porque é a soma.

## Correção pedida no meio (13/12): gente perto do jogador por peso, sem teto

Feita logo depois das Armaduras (vem antes do Loot). O código estava abaixo
das regras dele (REGRAS, "Gente e desempenho"): teto de 64 pessoas com corpo
e povoados de 7, 17 e 32 moradores.
- [x] Orçamento por peso de processamento (mundo/orcamento.gd): cada pessoa ou bicho tem um peso; o jogo mede os quadros por segundo e põe corpos enquanto o PC aguenta; tira os mais longe quando pesa. Sem teto fixo. Feito em 13/12.
- [x] Quem está longe pensa e anima espaçado e anda sem física; vizinhança por grade (mundo/vizinhanca.gd) em vez de olhar todo mundo.
- [x] Povoados do tamanho das regras: aldeia ~20, vila ~50, cidade ~150, capital ~500 moradores (famílias: cama de casal, beliche; ruas em anel na cidade e na capital). Cada casa é desenhada numa malha só e as peças paradas não processam.
- [x] Mundo novo nasce com povoados por reino: feito na parte 15 (1 capital, 2 vilas e 3 aldeias por reino; muda na criação do mundo).

## O que falta em cada parte (lista de trabalho)

### 1. Armaduras (ITENS 04) — feito em 13/12
- [x] Aparece no corpo: cabeça, torso, pernas, pés, mãos, ombros, capa, cintura, escudo, amuleto, anéis; jogador e NPC (peças nos ossos, medidas no próprio corpo; roupa tingida; capa pendurada).
- [x] Slots: ombros, capa, amuleto, dois anéis, e lugares do criador (Registro "slots").
- [x] Defesa por tipo de dano, absorção, impacto, clima, peso e mobilidade, barulho, durabilidade com conserto (forja, bancada, ferreiro), compatibilidade com espécie.
- [x] Conjuntos (peças, material, etiqueta, esfera) com níveis; Marca do conjunto completo, idempotente e preservando outras fontes.
- [x] Encaixes de gemas e runas com as 6 regras de acúmulo.
- [x] Exemplos: Manto do Vazio (atravessa barreiras; as paredes de magia agora seguram gente), Botas de Cronávia (imagem residual), Armadura do Dragão (conjunto de 5).
- [x] Comparação ao trocar e ao tirar, com penalidades em vermelho.
- [x] Conjuntos de exemplo de tecido, couro e ferro em todos os lugares, com receitas; roupa cosmética por cima e esconder.

### 2. Loot (ITENS 06) — feito em 13/12
- [x] Raridade em todo item (comum, incomum, rara, épica, lendária, única; Registro "raridades" com cor, brilho, feixe no chão, som e aviso). Itens sem raridade ganham pelo valor; relíquias (Armadura do Dragão, Tomo do Vórtice, Ovo cristalino) são únicas no mundo.
- [x] Tabelas com pesos, chance própria, quantidade separada (qtd_pesos), condições (bioma, noite/dia, nível, reino, esfera…), grupos exclusivos, garantidos, limites, únicas no mundo (vão no save), tabela dentro de tabela, "qualquer item que…" (filtro por raridade, tipo, material…), sorte e teto de coisas.
- [x] Tabelas por inimigo (bandido, soldado, guarda, comerciante, viajante, chefe; a ficha pode dizer a dela) e da região (cada coisa no bioma certo). Quem morre deixa o que tinha mais o que a tabela dele sorteia.
- [x] Editor (Itens → Tabelas de loot): lista, ficha de cada tabela com todas as regras, e a prévia: simula com semente (lugar, hora e nível escolhidos), mostra a chance real e a média de cada coisa; não mexe no mundo.
- [x] Saque: coisa comum vai direto; o resto abre a tela de saque (nome na cor da raridade, o que faz, comparação com o que veste, pegar uma, pegar tudo, deixar). Dividir com o grupo: ouro por igual e cada companheiro leva a parte justa, escolhendo o que melhora o que ele veste (e veste).
- [x] Baús: casa (bau_casa), acampamento de fora da lei (caixote e barril de provisões); baú aberto com coisa boa também abre a tela de saque. No chão: nome e raridade visíveis, luz da cor e feixe do raro para cima, aviso no HUD ao pegar coisa rara.

### 3. Armas (ITENS 03) — feito em 13/12
- [x] Famílias com jeito próprio (Registro "familias_arma" + golpes em dados/golpes/armas.json): espada, adaga, machado, lança, martelo, cajado, foice, chicote, garras, duas armas, escudo, arco, besta e arremessáveis; cada uma com golpes leves que encadeiam e um golpe forte (segurar o ataque), animações próprias (golpes de espada, investida, arranhão, escudada…).
- [x] Uma e duas mãos (lança, martelo, cajado, foice, arco e besta usam as duas: tiram o escudo), mão esquerda (escudo ou outra arma de uma mão = duas armas), guardar na cintura ou nas costas fora da luta e voltar à mão ao atacar.
- [x] Ataques: crítico (golpe, arma e percepção), perfuração (atravessa a fila), acerto múltiplo (varredura), área (pancada do martelo, com dano em construções), postura (cheia, cambaleia), sangrar, atordoar, puxar (chicote), rompe-armadura, multiplicadores por condição (pelas costas, contra bicho, caído, defendendo). Escudo defende mais e cansa menos.
- [x] À distância de verdade: munição (flecha, virote) na bolsa, tensão do arco, besta recarrega, trajetória com gravidade e queda, atravessa alvos, para em parede de magia e construção, finca no chão e às vezes dá para recolher; arremessáveis caem no chão. Arco do Eco: a flecha volta. NPC arqueiro mantém distância e mira com a dianteira de quem corre.
- [x] Desgaste por golpe (antes as armas não gastavam) e conserto na forja; poder incorporado no golpe forte (Espada orbital solta o Corte Espacial); trilha da arma no golpe e som pelo material (corte, perfuração, impacto).
- [x] 13 armas novas (adaga, lança, martelo de guerra, foice, chicote, garras, arco de caça, besta, faca de arremesso, machadinha, escudo de madeira, flechas, virotes) com receitas e no armeiro; ofícios saem com elas (guarda e soldado com lança, aventureiro com arco…). Editor de itens: família, mãos, crítico, rompe-armadura, atravessa, munição, volta, poder no golpe forte, durabilidade.

### 4. Consumíveis (ITENS 05) — feito em 13/12
- [x] Sede (necessidade nova: esvazia em 2,5 dias, mais rápido no calor; zerada, estamina e energia voltam devagar e a vida desce até 10%) e temperatura do corpo (vai para a do lugar, a roupa protege, a água esfria; frio deixa mais lento, calor dá mais sede). HUD: gotas da sede e aviso de frio/calor. NPC mata a sede comendo à mesa. Beber no rio e encher frascos (F na água).
- [x] Motor de efeitos (pessoas/consumo.gd): imediato, gradual, atrasado, periódico, com condição e com chance; vida, energia, estamina, fome, sede, temperatura, atributos por um tempo, estados, tirar estado, função de outra esfera por um tempo, transformação do corpo (tamanho e atributos), luz, imunidade; efeito adverso "depois".
- [x] Substâncias fictícias: saturação, tolerância (o efeito bom cai), intoxicação (confuso e lento), dependência e abstinência (atributos caem até usar de novo), resistência da espécie, legalidade por reino (Pessoas → Leis: substâncias proibidas; usar onde é proibido vira crime). Néctar do Eco do jeito do documento (percepção por um minuto, depois menos concentração, saturação).
- [x] Frescor (a pilha guarda o dia; fresco, passando, estragado; estragada faz mal), sal de conservação (dura três vezes mais), recipiente vazio volta (frascos), culinária (ferver água, sopa, pão de Ferramar).
- [x] Tempo de uso (comer, beber, aplicar) e um golpe interrompe sem perder o item; dar a um companheiro; arremessar (frasco de cura quebra e cura em volta); untar a arma (veneno de lâmina: os próximos golpes envenenam); atalhos Z e X ligados (antes não faziam nada), escolhidos no inventário ou automáticos (melhor de vida e de energia). NPC ferido bebe poção.
- [x] Exemplos do documento: pão de Ferramar, fruta luminescente, poção de regeneração, antídoto de Verdelume, elixir de metamorfose, água purificada, sal de conservação; e os de I-14 com o comportamento descrito (Elixir da Lua aos poucos, Néctar do Eco).

### 5. Itens (ITENS 02, 06) — feito em 13/12
- [x] Desmontar (gerado da receita: volta metade, ou o que o item disser), refinar (fundir ferro, ferver água), consertar (já havia), encantar (Registro "encantos": fogo, gelo, trovão na arma; vigor e guarda na armadura; um por peça). Qualidade pela perícia de quem faz (Ruim → Obra-prima; pesa no dano e na defesa) e falha opcional (dificuldade da receita contra perícia e percepção: perde metade do material). Subprodutos com chance (fundir ferro às vezes dá pepita).
- [x] Receitas aprendidas: por livro (Caderno de Ferramar, Manual do armeiro), com um mestre (serviço "Aprender uma receita" do ferreiro, artesão e taverneiro), por acontecimento (ação de evento "Ensinar receita") e experimentando (juntar itens na estação).
- [x] Combustível: forja e lareira precisam de fogo (lenha: uma tora = 40%), fazer gasta, o fogo fica salvo na construção. Produção que abastece as lojas: o que se fabrica é feito no dia com 8 h de trabalho e material comprado com o caixa (antes aparecia do nada).
- [x] Fabricar atômico: as entradas vão para uma reserva; não cabe na bolsa = nem começa; fechar a tela, sair de perto ou a estação quebrar devolve tudo. Corrigido: a loja usava a receita de desmontar como se fosse de fazer.
- [x] Editor de receitas de verdade (Itens → Receitas): estação, tipo, como se aprende, dificuldade, nível e ofício, entradas por item ou filtro, saídas com chance, ferramentas, prévia do desmontar.

### 6. Itens no chão — feito em 13/12
- [x] Dono e furto: a bolsa sabe de quem é (quem largou, quem morreu); pegar o de outro à vista vira furto ou saque (de inimigo não). NPCs pegam: bandido sempre, ganancioso e quem está sem dinheiro também; o honesto não pega o que é de outro; o dono busca o que é dele.
- [x] Limpeza de hora em hora: comum some em um dia, incomum em dois, bolsa de quem morreu em três, raro fica.
- [x] Bolsas perto (mesmo dono) juntam e as pilhas se somam; nome e raridade visíveis (luz, feixe, nome flutuando); cai com um pulinho até o chão. O save guarda dono, tipo e hora.

### 7. Aleatoriedade — feito em 13/12
- [x] Variação nos itens: equipamento que cai sai com qualidade sorteada pela raridade (comum 0,80–1,10 … lendária 1,20–1,45) e, do raro para cima, um bônus num atributo; aparece na descrição e conta nos números.
- [x] Acontecimentos do mundo (dados/eventos/acasos.json + dados/encontros): viajantes de passagem, mercador ambulante (com loja), tempestade, achado no chão (da região) e achado raro, lobos à noite (floresta, pinheiros, tundra), bandidos na estrada (campos e savana ao entardecer). Antes o diretor de encontros existia mas não tinha nenhum encontro. Ação nova de evento: "Deixar um achado no chão".
- [x] Encontros por bioma e hora (com chance, peso, intervalo e máximo por dia); cada vez gera gente nova. Sorteio repetível (Sistema → Sorte do mundo): com a semente ligada, o que cai de quem morre, o que tem nos baús, os encontros e os acontecimentos de cada hora saem sempre iguais.

### 8. Combate — feito em 13/12
- [x] Pedir rendição e render-se (jogador e NPC): Y tocado pede, Y segurado rende; o NPC muito ferido decide entre lutar, fugir e se render (coragem, orgulho, força dos dois, quantos de cada lado); guarda, soldado e caçador pedem rendição antes de lutar com procurado ou fora da lei. Depois: quem faz justiça prende (recompensa) ou cobra a multa do jogador (sem ouro, levam o que ele tem); bandido leva metade do ouro; os outros poupam; o cruel continua batendo e a rendição acaba. O jogador decide com F: deixar ir, exigir o ouro (roubo se foi ele quem começou) ou levar à justiça.
- [x] Chamar reforço: quem aperta (ferido ou mais fraco; guarda sempre) chama; vêm os do mesmo bando, facção, líder, família, amigos e o guarda que defende quem é da lei, até 35 m.
- [x] Golpes por família de arma (feito nas Armas); luta montada (bate e mira de cima, alcance e carga pela velocidade, a montaria leva parte do golpe, empurrão forte derruba, as pernas ficam no assento); aparo perfeito (janela de 0,08 s: quem bateu fica aberto 1,5 s, o fôlego volta) e contra-ataque (×1,5 em quem está de guarda aberta).
- [x] Gatilhos de evento novos: aparar (só perfeito, se quiser), alguém se render, rendição aceita, pedir reforço, cair da montaria.
- [x] Editor de pessoas → Regras da luta: todos esses números.

### 9. Evolução de NPC — feito em 13/12
- [x] Mestre e discípulos: o mestre da esfera aceita jovens ambiciosos e curiosos da mesma esfera (até 3); perto dele o discípulo treina mais e aprende as funções que o mestre sabe; sabendo 60%, se forma. O jogador pede na conversa ("Pedir para ser discípulo") e o mestre ensina as funções da esfera pela metade do preço.
- [x] Desafiar por posição: líder de facção e campeão do reino. Quem é ambicioso, orgulhoso e quase tão forte desafia: longe, por cálculo; perto, duelo de verdade (ninguém morre) e quem cair perde. O jogador pode desafiar o líder da facção dele na conversa.
- [x] Casais (afinidade alta dos dois; as casas geradas já vêm com casal e filhos), filhos que nascem (esfera de um dos pais, jeito misturado dos dois, mesma casa e reino), velhice (risco que cresce com a idade) e herança (cônjuge, senão os filhos, senão os pais e a família, senão o reino; perto, a bolsa do corpo passa a ser do herdeiro).
- [x] Gatilhos novos: nascer uma pessoa, casar, virar discípulo, se formar, desafio, herança, e "morte" com o motivo (velhice). Editor de pessoas → Vida e gerações.

### 10. Personalidades — feito em 13/12
- [x] Traição: companheiro (do jogador ou de NPC) e membro de facção com pouca lealdade, pouca honestidade e muita ganância trai: leva ouro (o membro, do tesouro), larga quem seguia e, se é cruel e o líder está quase caindo na luta, ataca. Quem perde a confiança (afinidade abaixo de −15) só vai embora. O risco sai da personalidade e da afinidade, nunca de sorteio puro.
- [x] A personalidade muda com o que a pessoa vive: 23 vivências (vencer, perder, se render, poupar, ser cruel, matar, luto, ser traído, trair, casar, ter filho, aprender, descobrir, se formar, desafios, recompensa, amizade), no máximo 0,06 por traço por dia; o jogador não muda sozinho. Editor de pessoas → Vivências (criar, mudar, desligar).
- [x] Gatilhos novos: alguém trair, companheiro ir embora, o jeito de alguém mudar.

### 11. Animais — feito em 13/12
- [x] Corpos sem pernas: serpente (segmentos que ondulam, bote, enrolada para dormir e se defender) e peixe (cauda que bate, barbatanas, se debate fora d'água). A Serpente das brumas e o Peixe dimensional usam esses corpos.
- [x] Asas certas no voo: asa mais comprida que larga, afinando para a ponta, com o osso da frente; bate abrindo e fechando e plana reta; as quatro pernas vão para trás no voo.
- [x] Bichos procuram água: com sede, vão até a beira (lembram onde fica) e bebem; peixe fica na água e, fora dela, perde a vida.
- [x] Montaria que voa controlada por quem monta: pular sobe, esquivar desce; voar cansa a montaria e, sem fôlego, ela desce.
- [x] Treino do bicho com o dono: especialidade (luta, corrida, carga, guarda), treinar junto (30 min, fôlego dos dois), graus aos 5, 15 e 30 treinos; o de guarda avisa quando alguém hostil chega perto.

### 12. Reinos — feito em 13/12
- [x] Diplomacia (mundo/diplomacia.gd): aliado, neutro, rival, hostil, em guerra; tratados de aliança, paz (segura a guerra), tributo (quem perde feio pede a paz e paga), comércio (rende tesouro) e embaixada (aproxima). Os reinos decidem sozinhos; o aliado entra na guerra de quem foi atacado. Facções: aliadas e inimigas (bando × ordem, líderes que se gostam ou se odeiam); membros de facções inimigas brigam e aliados vêm no reforço; o líder (jogador) propõe aliança, paz ou inimizade na tela da facção.
- [x] Caravanas entre povoados (mundo/caravanas.gd): do mesmo reino ou de reinos com comércio; andam no tempo do mundo; perto do jogador viram mercador, guardas e burro de carga que seguem viagem; chegando rendem para os reinos; bandidos no caminho saqueiam (longe) e atacar o mercador acaba com a caravana.
- [x] Moedas próprias (opcionais, pessoas/moedas.gd): o ouro pode ter outro nome em cada reino (o mesmo saldo); moeda com saldo próprio vale nos reinos que a escolhem: preço nela, quem tem paga com ela, quem não tem paga em ouro na hora (com a taxa), vendendo recebe nela; serviço "Trocar moedas". Editor de pessoas → Moedas e Reinos.
- [x] Batalha de verdade perto do jogador (mundo/batalhas.gd): em guerra e nas terras de um dos reinos, de vez em quando os exércitos aparecem a uns 70 m e lutam com corpo (em número proporcional ao exército de cada um); quem cair inteiro perde; o resultado pesa no exército e no ânimo; quem sobra vai embora. Editor → Diplomacia (números e como os reinos estão agora).

### 13. Marcas — feito em 13/12
- [x] Duas condições numa Marca (condicional): a segunda condição e "e"/"ou"; condições novas: vida alta, energia baixa, aliados perto, sozinho, na água, chovendo.
- [x] Acúmulo por tipo de dano: a reativa e a acumulativa podem disparar só com um tipo (corte, fogo, uma esfera…).
- [x] Refletir o dano exato: "devolve parte do dano recebido" (0,5 = metade) em quem bateu; o reflexo não volta.
- [x] Gatilho de cura: "ao ser curado" e "ao curar" (toda cura de magia avisa).
- [x] Gatilho de aliado em perigo: alguém do lado dele, no raio, abaixo da vida escolhida; a magia do gatilho vai nele.

### 14. Funções
- [x] Senhas da meditação (achado em 13/12; ele escolheu o caminho A): a senha é a ordem das peças completada com selos até 4–6 passos, única dentro da esfera (antes: 131 senhas de uma peça só e 125 repetidas). Os selos são os 7 símbolos das esferas. O editor mostra a senha e sorteia outra ou volta à automática. Teste: 0 repetidas nas 223.
- [x] Maestria (pedido de 13/12): cada magia tem a sua, por pessoa (jogador e NPC). Sobe 1 por lançamento e mais 1 no primeiro acerto; 10 níveis (10, 30, 60, 100, 160, 240, 340, 460, 600, 800); cada nível dá +5% de força, −4% de energia, −3% de recarga (no 10: +50% / −40% / −30%). Aparece no Grimório, avisa quando sobe, é salva com a pessoa, e os números mudam no editor de magias.
- [x] Peça nova **Torre** (pedido de 13/12): torre no chão que reforça um atributo de quem lançou e dos aliados perto; cada torre soma o reforço (3 × 10% = +30%); máximo por pessoa (a mais velha cai); pode ser destruída por golpes, magias e explosões (o dono e os aliados não a derrubam). NPC usa a torre na luta e vai derrubar torre de inimigo. Magia nova "Torre de Reforço" (Matéria; nome provisório, esperando o dele).
- [x] **Carga por fases** (pedido de 13/12, "segurando"): o Condensar tem "Fases da carga" e "Tempo de cada fase"; segurando, cada fase acende, faz barulho, treme e deixa a magia maior (feixe mais largo, projétil e explosão maiores) e mais forte. O Canhão de Aurora ficou com as três fases do catálogo dele (024).
- [x] **Armadura gigante projetada** (pedido de 13/12, "armadura enorme, tipo um projetado, um megazorde"; respostas dele: nasce em fases segurando, energia da cor da esfera, copia os golpes, segura o dano, gasta energia sem parar, anda junto). Peça nova **Colosso**: esqueleto → tronco e braços → corpo inteiro com pernas, chifres e espada; o soco vira golpe do gigante (alcance 4,5 m, acerta todos na frente, ×3); o dano cai nele primeiro e o que passa vai para quem está dentro; gasta energia e a energia não volta enquanto está de pé; anda junto 30% mais lento, com passos pesados; a câmera se afasta; lançar de novo desfaz. NPC usa na luta. Magia "Armadura Gigante" (Energia; nome provisório).
- [x] Peças e regras novas (13/12): Chão andável (ponte e escada com colisão), Bolsão (inventário à parte, com tela), Copiar poder (a última função do alvo, por um tempo), ângulo por peça (lado e cima: leque de feixes), prisma que devolve para o lado, condições de lugar (alvo no lugar, água, altura) e de vida do alvo, voo de pessoa (Marca com "voar": pular sobe, esquivar desce), e nas Marcas: duas condições, tipo de dano, reflexo exato, cura, aliado em perigo e "ir até" o aliado.
- [x] Ilusão por observador e replay de ações (13/12, depois das partes 15–18): toda pessoa guarda o rastro dos últimos 12 s (onde estava, para onde olhava, os golpes); a peça de tempo que grava passa a gravação adiante e os ecos (cópia ou ilusão) refazem o caminho e os golpes em laço, em fila; "Refazer os últimos (s)" no Invocar faz o mesmo sem peça de tempo. "Ilusão por observador" faz uma ilusão para cada inimigo perto, com outra cara, que só ele vê e com quem só ele luta (quem está de fora quase não vê). Aprovadas: 092, 106, 177, 188, 194 (a 114 continua parcial: a cena do sonho é conteúdo dele).
- [ ] Meta dos 200 aprovados: hoje 131 aprovados, 61 parciais, 8 bloqueados (eram 112, 77, 11). Os 8 bloqueados dependem de conteúdo dele (fatos, diálogos, cenas) ou de sistemas grandes (membros do corpo, construir prefab por magia). A lista de cada parcial, com o que falta, está em docs/CATALOGO.md.

### 15. Mapa — feito em 13/12
- [x] Navegação que se atualiza com construções: o caminho por fora desvia das casas, das paredes de magia e da água funda (A* numa grade leve feita na hora, só quando a linha reta está bloqueada); casa nova ou casa que cai muda o caminho na hora; por cima de ponte a água não bloqueia.
- [x] Mundo novo já nasce com povoados por reino: 1 capital (o nome é o da capital nas culturas dele), 2 vilas e 3 aldeias por reino (número do Claude, dá para mudar na criação do mundo), com moradores da cultura, bichos de fazenda, estradas de cada povoado até a capital e entre capitais vizinhas, e o território de cada reino (região grande dividida ao meio entre vizinhos). Em 4 km são 7 reinos e 42 povoados; em 2 km a capital vira cidade; em 1 km, vila. Roda uma vez, na primeira vez que o mundo abre (com barra de progresso). O mundo principal que já existe não muda.
- [x] Construções por perto: só as que estão a até 420 m de quem joga ficam montadas; as outras ficam nos dados com o estado guardado (parede quebrada continua quebrada) e voltam quando o jogador chega perto. Sem isso, 42 povoados seriam uns 250 mil nós.
- [x] Nomes de lugares pelo gerador das culturas: junta sílabas dos nomes de exemplo de cada cultura (Aurel, Lia, Elian, Sora → Sorel, Liara, Aulian…), sem repetir e sem palavras comuns do português.
- [x] Ponte por linha (editor, ferramenta "Muro e cerca", tipo Ponte): duas pontas; o tabuleiro sobe em arco para passar acima da água e ganha pilares até o fundo a cada 8 m onde fica alta.
- [x] Mais materiais de chão: lama (mais lenta, deixa pegada), cascalho (som de pedra), musgo e cinzas, numa segunda camada de pintura; aparecem no pincel "Pintar o chão" e o capim não nasce em cima.

### 16. Editores — feito em 13/12
- [x] Linha do tempo da magia (editor de magias, embaixo da prévia): uma faixa por peça, de quando começou a quando acabou no último teste, com a agulha do tempo; clicar ou arrastar na régua roda a magia de novo depressa (com mais passos de física, o resultado é o mesmo) e para naquele instante; ▶/⏸ continua e para. Som por fase: cada peça tem "Som ao começar" (com ▶ ouvir), e o ♪ aparece na faixa.
- [x] Pincéis no editor de mundo: Carimbo (morro, cratera, platô, duna, vale ou o que foi copiado; tamanho, altura e giro, R gira); Máscara para todos os pincéis (só no plano, só no declive, acima/abaixo de uma altura, só dentro da seleção); Simetria para todos os pincéis (espelho lado a lado, frente e trás, quatro lados, giro em 4, com centro escolhido); Selecionar área (arrastar) com copiar (relevo e pintura), girar 90°, colar com um clique (a borda se mistura) e regenerar só a seleção (volta ao chão do gerador). Tudo desfaz.
- [x] Criador de árvores, arbustos, pedras e cristais (aba nova "Natureza" nos editores): forma nova "cristal"; ajustes de cada forma (bolas e tamanho da copa, achatar, altura e grossura do tronco, inclinação; camadas e largura do pinheiro; pedaços e aspereza da pedra; pontas, altura, abertura e base do cristal), cores, tamanho, onde nasce (quantidade, mata, altitude, inclinação, evitar terra/areia) e o que dá ao colher (ferramenta, item, quantidade); prévia com três tamanhos e uma pessoa de 1,8 m. As plantas novas entram nos biomas e nascem no mundo.

### 17. Fator replay — feito em 13/12
- [x] Começos diferentes por esfera, ofício e ambição: na criação da pessoa entrou o **Ofício** (os 10 do jogo) e um resumo de onde começa e com o quê. O reino vem da esfera; o ofício decide o kit (roupa, ferramenta ou arma, comida, ouro) e o lugar (lavrador e sem ofício: aldeia; ferreiro, artesão e taverneiro: vila; comerciante, guarda, soldado e sacerdote: capital; aventureiro: na estrada, fora de um povoado); a ambição soma ao kit (poção, ouro, facas) e pode mudar o lugar (o trono começa na capital; as funções lendárias, na aldeia mais longe). Nasce na praça do povoado do reino (mundo povoado) ou no ponto de sempre (mundo antigo). Dados em dados/comecos (editáveis). Vale também para a vida nova depois da morte.
- [x] Variedade de itens, loot e acontecimentos: feita nas partes 1–7.

### 18. Jogabilidade — feito em 13/12
- [x] Construir jogando (tecla N): escolher a construção (cabana, casa, casa grande, taverna, celeiro, oficina, templo, torres, guarita), ver o material de cada fase e o que tem, pôr no chão com a prévia verde/vermelha (roda gira; não pode em água, em cima de outra construção nem em chão inclinado: o chão não é mexido no jogo) e trabalhar na obra com F. Três fases (alicerce, paredes, telhado e móveis), cada uma paga ao começar e com a planta transparente da fase; a placa mostra o andamento; a força acelera; fica do jogador.
- [x] Balanço com tabela: docs/BALANCO.md (gerado por ferramentas/balanco.gd com as fórmulas do jogo): armas (dano por golpe e por segundo), comida e bebida (quanto segura), XP por nível, preços por tipo, magias por esfera e as de mais dano por energia, e a **primeira hora simulada** de cada começo (fome, sede, lutas, nível).
- Achado do balanço (para ele decidir): uma alcateia de 3 lobos no nível 1, só batendo, derruba quase todos os começos; com a magia de nascença, Energia, Matéria e Tempo aguentam; Vida, Ancestralidade, Peculiaridade e Espaço nascem sem magia de dano (as delas são de cura, medo, marca e teleporte, que a simulação não usa). Um lobo sozinho não derruba ninguém. Nenhum número foi mudado.

## Revisão final (13/12) — notas novas

Mesma régua do começo: 100 = tudo o que os documentos dele pedem para a
parte funciona e foi testado rodando (conteúdo que é dele não conta contra).
Testes da revisão: suíte inteira (ver o registro abaixo) e fotos de cada
parte visual.

| Parte | Antes | Agora | O que separa do 100 |
| --- | --- | --- | --- |
| Armaduras | 50 | 97 | Peças novas de armadura são conteúdo dele (o sistema aceita). |
| Loot | 55 | 97 | Tabelas por inimigo e região prontas; as relíquias únicas são dele. |
| Armas | 70 | 96 | Revisão de 13/12: garras, arco e besta corrigidos; o chicote ainda é duro (a ponta não cai: precisa de corda com física). |
| Consumíveis | 75 | 97 | Os comestíveis novos que ele vai mandar entram pelo editor. |
| Itens | 80 | 97 | Sistema completo; itens novos são conteúdo dele. |
| Itens no chão | 70 | 98 | — |
| Aleatoriedade | 70 | 96 | Mais encontros e acasos são conteúdo (o diretor e o editor existem). |
| Combate | 85 | 96 | O balanço (tabela) mostrou que alcateia de 3 lobos no nível 1 derruba quem só bate; números esperando a decisão dele. |
| Evolução de NPC | 75 | 96 | — |
| Personalidades | 80 | 96 | — |
| Animais | 75 | 95 | Os 12 + 12 bichos dele estão no jogo; corda/cauda com física e mais animações finas ficam para depois. |
| Reinos | 85 | 96 | — |
| Marcas | 85 | 97 | — |
| Funções | 85 | 93 | Catálogo: 131 de 200 aprovados (61 parciais, 8 bloqueados por conteúdo dele ou sistemas grandes); a lista do que falta em cada uma está em docs/CATALOGO.md. |
| Mapa | 80 | 96 | Tipos de mundo (vazio, ilhas flutuantes, deserto) ficaram para a próxima versão, a pedido dele. |
| Editores | 85 | 96 | — |
| Fator replay | 65 | 96 | Começos por esfera, ofício e ambição; os kits são números do Claude (editáveis). |
| Jogabilidade | 60 | 95 | Construir jogando e a primeira hora simulada prontos; o ajuste do perigo do começo espera a decisão dele. |

**Média: 96.** A única abaixo de 95 é Funções (93): subir pede ir aprovando
as parciais do catálogo uma a uma (cada uma diz o que falta).

## Registro do andamento

(cada parte terminada ganha uma linha aqui, com o commit e os testes)

- 13/12 — Armaduras: pessoas/equipamento.gd (regras), visual_equipamento.gd +
  malha_equip.gd + capa_pendurada.gd (no corpo), dados de 37 peças novas,
  4 conjuntos, 8 gemas/runas; editor de itens com Proteção, Encaixe,
  Conjuntos e Lugares do corpo; inventário com comparação. Testes:
  teste_armaduras (12). Fotos: roteiro armaduras.
- 13/12 — Povoados maiores: aldeia, vila (~50), cidade (~150) e capital
  (~500, ruas em anel); famílias (cama de casal, beliche); cada casa numa
  malha só; peças paradas sem processar; caminho por dentro de casa (grade
  por andar, desvia dos móveis, sobe a escada); casa de dois andares com vão
  de escada (antes ninguém subia) e mesa fora da porta da casa (antes ninguém
  chegava na cama). Testes: teste_povoamento (capital), teste_pessoas_vida
  (cama em cabana, casa e casa de dois andares).
- 13/12 — Gente por peso, sem teto: mundo/orcamento.gd, mundo/vizinhanca.gd,
  níveis de detalhe em Pessoa, Corpo, Mente, ControleIA e MenteBicho;
  população e fauna no mesmo orçamento; F3 mostra o orçamento; Configurações
  → Gráficos → quadros por segundo desejados. Medido aqui (2 núcleos, sem
  placa), o que 120 NPCs somam por quadro: juntos perto do jogador 15,8 →
  10,7 ms; espalhados por 150 m, 0,4 ms. Testes: teste_orcamento (4).
- 13/12 — Loot: pessoas/loot.gd (tabelas completas, simulação), raridade.gd,
  saque.gd (grupo), interface/tela_saque.gd, editores/editor_loot.gd; 11
  tabelas novas; bolsas no chão com nome, cor e feixe. Testes: teste_loot (9).
  Fotos: roteiro saque.
- 13/12 — Armas: pessoas/armas.gd, projetil_fisico.gd, luta.gd (famílias,
  forte, varredura, área, perfuração, crítico, postura, distância),
  visual_equipamento.gd (guardar, mão esquerda); 39 golpes, 15 famílias, 13
  itens, 12 receitas. Testes: teste_armas (6). Fotos: roteiro armas.
- 13/12 — Consumíveis: pessoas/consumo.gd (efeitos, substâncias, frescor,
  atalhos, frascos, untar), sede e temperatura em Pessoa, HUD, beber no rio;
  12 itens novos, 3 receitas. Testes: teste_consumiveis (7).
- 13/12 — Itens: pessoas/craft.gd (reserva, qualidade, falha, desmontar,
  experimentar, fogo, encantar), tela_craft.gd, editor_receitas.gd,
  dados/encantos, loja que produz. Testes: teste_craft (4).
- 13/12 — Itens no chão: item_no_chao.gd (dono, crime, limpeza, juntar,
  queda), Mente "pegar_item", mundo limpa de hora em hora. Testes:
  teste_chao (2).
- 13/12 — Aleatoriedade: nucleo/sorte.gd (semente, variação), 7
  acontecimentos e 10 encontros de base, ação "achado". Testes:
  teste_acaso (4).
- 13/12 — Combate: pessoas/rendicao.gd (rendição e reforço), estado
  "rendido" em Pessoa, ControleIA (lutar, fugir ou render; pedir antes;
  reforço; aceitar ou não), tecla Y, escolha com F, luta montada
  (pernas_montado.gd), aparo perfeito e contra-ataque, 5 gatilhos,
  dados/combate e Regras da luta no editor. Testes: teste_combate (10).
  Fotos: roteiro combate.
- 13/12 — Evolução de NPC: mundo/geracoes.gd (casais, filhos, velhice,
  herança), pessoas/discipulos.gd, pessoas/desafio.gd, casal e filhos nas
  casas geradas, opções na conversa, mestre ensina com desconto, 7
  gatilhos, Vida e gerações no editor. Testes: teste_geracoes (5).
- 13/12 — Personalidades: pessoas/vivencia.gd (vivências por evento, com
  limite por dia), pessoas/traicao.gd (companheiro, facção, na luta,
  abandono), dados/vivencias (23), avisos na tela, 3 gatilhos, editor de
  Vivências. Testes: teste_personalidade (4).
- 13/12 — Animais: corpo de serpente e de peixe (corpo_bicho.gd), asas e
  pernas no voo, sede e beira d'água (mente_bicho.gd), peixe só na água,
  voo montado (bicho.gd + controle do jogador), bichos/treino_bicho.gd e
  a tela do bicho. Testes: teste_animais (6). Fotos: roteiro animais.
- 13/12 — Reinos: mundo/diplomacia.gd, mundo/batalhas.gd,
  mundo/caravanas.gd, pessoas/moedas.gd, ação "viajar" na Mente, gente de
  passagem que some, facções aliadas e inimigas, tela da facção, loja e
  serviços com moeda do reino, editor (Diplomacia, Moedas). Testes:
  teste_reinos (6). Fotos: roteiro batalha.
- 13/12 — Marcas: magia/marcas.gd (duas condições, filtro de tipo de
  dano, reflexo exato, cura, aliado em perigo), aviso de cura em
  instancia_magia.gd, campos novos da peça Marcar. Testes: teste_marcas2 (5).
- 13/12 — Funções: peças copiar, bolsao e chao (magia/pecas), ângulo por
  peça e condições novas (instancia_magia.gd), devolução com ângulo
  (barreira), voo de pessoa (pessoa.gd), tela do bolsão; 14 funções do
  catálogo passaram a aprovadas (14, 40, 52, 67, 69, 80, 86, 123, 128,
  139, 140, 157, 163, 187). Testes: teste_funcoes (6).
- 13/12 — Mapa: mundo/navegacao.gd (caminho por fora), streaming das
  construções em mundo.gd, mundo/povoamento_inicial.gd (povoados por reino,
  estradas e territórios), mundo/nomes_lugar.gd, ponte por linha
  (FerramentasConstrucao.def_ponte), segunda camada de pintura do chão
  (dados_terreno, malha_terreno CUSTOM0, chao.gdshader). Testes: teste_mapa (8).
- 13/12 — Editores: editores/linha_tempo_magia.gd + ir_para na prévia,
  "som" por peça no executor; editores/ferramentas_terreno.gd (carimbo,
  máscara, simetria, seleção); editores/editor_natureza.gd + formas com
  ajustes e cristal (mundo/formas.gd); colheita pela definição da planta.
  Testes: teste_editores (5).
- 13/12 — Fator replay: pessoas/comeco.gd + dados/comecos (kit e lugar por
  ofício e ambição), ofício na criação da pessoa. Pedidos dele no meio:
  Q, E e R viraram atalhos de arma (magias em 1 a 7), músicas CC0 por
  momento (29 faixas, docs/MUSICAS.md, troca suave em Sons + TrilhaJogo),
  revisão das armas (garras, arco e besta com pegada nova). Testes:
  teste_replay (3), teste_atalhos_trilha (2).
- 13/12 — Jogabilidade: construcoes/obra.gd + interface/tela_construir.gd
  (construir jogando, tecla N), nucleo/balanco.gd + ferramentas/balanco.gd
  (docs/BALANCO.md) e a primeira hora simulada. Testes: teste_replay
  (construir), teste_balanco (2).
- 13/12 — Funções (volta): magia/repeticao.gd + rastro na Pessoa (replay de
  ações), ilusão por observador (peca_invocar + Relacoes.ve). Catálogo: 131
  aprovados. Testes: teste_funcoes (+2).
- 13/12 (depois da revisão) — Pedidos dele: níveis dos bichos por região
  (mundo/nivel_regiao.gd, dados/niveis; +1 a cada 2 dias), menu inicial
  completo (Continuar com resumo, Novo jogo, Carregar, Opções, Atualizar,
  Créditos), botão Atualizar (nucleo/atualizador.gd, git), chicote anotado
  para a versão 2.0. BALANCO.md refeito com os lobos subindo de nível.
  Testes: teste_animais (+1), teste_menu (2), teste_balanco ajustado.
