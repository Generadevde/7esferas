# Balanço — tabelas do jogo

Gerado por `ferramentas/balanco.gd` a partir dos dados e das mesmas fórmulas do jogo (nucleo/balanco.gd). Rode de novo depois de mexer nos dados.

**Ritmo do tempo:** 1 segundo de jogo = 1 minuto do mundo. Uma hora jogando = 60 horas do mundo (2,5 dias). A fome esvazia em 120 horas do mundo (120 min jogando) e a sede em 60 (60 min jogando).

## Primeira hora simulada (por ofício)

Jogador novo (nível 1, atributos de base), o kit do começo, uma alcateia de 3 lobos a cada 20 minutos (minutos 10, 30 e 50; os lobos têm o nível da região na hora: 1, 1 e 2, porque a região sobe 1 nível a cada 2 dias do mundo e a hora jogando é 2,5 dias). Os lobos mordem juntos; o jogador acerta 70% dos golpes, cada lobo acerta 45% das mordidas; come com a fome em 40%, bebe com a sede em 40% (do cantil ou num rio). Não conta magia, esquiva, defesa nem fugir: é o pior caso de quem só bate.

| Ofício | Arma | Dano/golpe no lobo | Menor vida | Mortes (em quais lutas) | Nível ao fim | Refeições | Goles | Idas ao rio | Comida sobrando | Ouro |
|---|---|---|---|---|---|---|---|---|---|---|
| Sem ofício | punhos | 6.2 | 0 | 3 (luta 1, 2, 3) | 1 | 0 | 1 | 1 | 1 | 5 |
| Lavrador | Foice | 10.6 | 0 | 3 (luta 1, 2, 3) | 2 | 0 | 2 | 0 | 6 | 10 |
| Ferreiro | Martelo de guerra | 18.2 | 0 | 3 (luta 1, 2, 3) | 2 | 0 | 0 | 1 | 2 | 25 |
| Artesão | Machado | 10.6 | 0 | 3 (luta 1, 2, 3) | 2 | 0 | 0 | 1 | 2 | 20 |
| Taverneiro | punhos | 6.2 | 0 | 3 (luta 1, 2, 3) | 1 | 0 | 2 | 0 | 5 | 30 |
| Comerciante | punhos | 6.2 | 0 | 3 (luta 1, 2, 3) | 1 | 0 | 0 | 1 | 2 | 80 |
| Guarda | Espada de ferro | 12.3 | 0 | 1 (luta 3) | 2 | 0 | 0 | 1 | 2 | 20 |
| Soldado | Lança de ferro | 10.6 | 0 | 3 (luta 1, 2, 3) | 2 | 0 | 0 | 1 | 2 | 15 |
| Sacerdote | punhos | 6.2 | 0 | 3 (luta 1, 2, 3) | 1 | 0 | 0 | 1 | 0 | 15 |
| Aventureiro | Arco de caça | 10.6 | 11 | 0 | 2 | 0 | 0 | 1 | 2 | 10 |

### Com a magia que nasce sabendo (sem ofício, de punhos)

A mesma hora, usando a melhor magia de dano que a esfera dá ao nascer enquanto tem energia (as de área pegam todos os lobos).

| Esfera | Magia | Menor vida | Mortes (em quais lutas) | Nível ao fim |
|---|---|---|---|---|
| Energia | Lança Solar | 0 | 1 (luta 3) | 2 |
| Matéria | Bola de Fogo | 4 | 0 | 2 |
| Vida | Veneno Progressivo | 0 | 3 (luta 1, 2, 3) | 1 |
| Ancestralidade | Sussurro do Medo | 0 | 3 (luta 1, 2, 3) | 1 |
| Peculiaridade | (nenhuma de dano) | 0 | 3 (luta 1, 2, 3) | 1 |
| Espaço | (nenhuma de dano) | 0 | 3 (luta 1, 2, 3) | 1 |
| Tempo | Relâmpago Atrasado | 11 | 0 | 2 |

## Armas (golpe leve, força 10, sem crítico, alvo sem defesa)

| Arma | Família | Dano | Dano/golpe | Dano/segundo | Alcance | Valor | Raridade |
|---|---|---|---|---|---|---|---|
| Besta | besta | 20 | 20.1 | 67.0 | 1.2 | 60 | incomum |
| Arco de caça | arco | 12 | 12.1 | 34.4 | 1.2 | 30 | incomum |
| Adaga ocular | adaga | 9 | 8.1 | 30.5 | 1.2 | 300 | rara |
| Espada orbital | espada | 16 | 16.1 | 29.2 | 1.8 | 300 | rara |
| Adaga de ferro | adaga | 8 | 7.2 | 26.1 | 1.2 | 22 | incomum |
| Arco do Eco | arco | 9 | 9.0 | 25.8 | 1.4 | 240 | rara |
| Espada de ferro | espada | 14 | 14.1 | 25.6 | 1.8 | 40 | incomum |
| Machado de Ferramar | machado | 18 | 19.9 | 24.2 | 1.7 | 220 | rara |
| Lança estelar | lanca | 13 | 13.1 | 22.6 | 2.4 | 300 | rara |
| Lança de ferro | lanca | 12 | 12.1 | 20.8 | 2.4 | 35 | incomum |
| Martelo tectônico | martelo | 20 | 23.1 | 20.4 | 1.7 | 320 | rara |
| Garras de ferro | garras | 7 | 6.0 | 19.9 | 1.1 | 28 | incomum |
| Martelo de guerra | martelo | 18 | 20.8 | 18.3 | 1.7 | 48 | incomum |
| Bastão | cajado | 8 | 8.0 | 17.7 | 1.9 | 6 | comum |
| Machadinha | arremesso | 10 | 10.0 | 16.7 | 1.2 | 10 | comum |
| Machado | machado | 11 | 12.2 | 15.6 | 1.6 | 18 | incomum |
| Faca de arremesso | arremesso | 7 | 7.0 | 15.2 | 1.0 | 6 | comum |
| Foice | foice | 12 | 12.1 | 14.5 | 2.0 | 30 | incomum |
| Cajado vital | cajado | 7 | 7.0 | 14.1 | 1.9 | 260 | rara |
| Picareta | machado | 10 | 11.1 | 13.4 | 1.5 | 18 | incomum |
| Chicote | chicote | 6 | 5.4 | 10.8 | 3.2 | 18 | incomum |

## Comida e bebida (quanto segura, em minutos jogando)

| Item | Fome | Sede | Min. de fome | Min. de sede | Valor |
|---|---|---|---|---|---|
| Sopa | 50 | 25 | 60 | 15 | 10 |
| Pão de Ferramar | 55 | 0 | 66 | 0 | 8 |
| Carne assada | 45 | 0 | 54 | 0 | 8 |
| Pão rústico | 40 | 0 | 48 | 0 | 4 |
| Leite | 15 | 25 | 18 | 15 | 3 |
| Água purificada | 0 | 50 | 0 | 30 | 3 |
| Fruta luminescente | 15 | 15 | 18 | 9 | 6 |
| Água | 0 | 35 | 0 | 21 | 1 |
| Carne crua | 15 | 0 | 18 | 0 | 3 |
| Ovo | 10 | 0 | 12 | 0 | 2 |
| Néctar do Eco | 5 | 0 | 6 | 0 | 40 |

## Experiência

| Nível | XP para o próximo | XP total | Derrotas de alguém do mesmo nível |
|---|---|---|---|
| 1 | 100 | 100 | 4 |
| 2 | 282 | 382 | 6 |
| 3 | 519 | 901 | 7 |
| 4 | 800 | 1701 | 8 |
| 5 | 1118 | 2819 | 9 |
| 6 | 1469 | 4288 | 10 |
| 7 | 1852 | 6140 | 11 |
| 8 | 2262 | 8402 | 12 |
| 9 | 2700 | 11102 | 12 |
| 10 | 3162 | 14264 | 13 |
| 11 | 3648 | 17912 | 14 |
| 12 | 4156 | 22068 | 14 |

## Preços de base por tipo de item

| Tipo | Itens | Menor | Mediano | Maior |
|---|---|---|---|---|
| especial | 1 | 500 | 500 | 500 |
| acessorio | 3 | 90 | 260 | 350 |
| chave | 1 | 120 | 120 | 120 |
| gema | 5 | 60 | 60 | 80 |
| livro | 3 | 40 | 60 | 400 |
| runa | 3 | 50 | 50 | 50 |
| equipamento | 1 | 40 | 40 | 40 |
| arma | 21 | 6 | 35 | 320 |
| armadura | 35 | 6 | 31 | 600 |
| consumivel | 18 | 1 | 10 | 80 |
| recurso | 13 | 1 | 4 | 25 |
| municao | 2 | 1 | 2 | 2 |

## Magias por esfera (dano somado das peças, sem maestria nem carga)

| Esfera | Magias | Custo médio | Recarga média (s) | Dano médio (das que dão dano) | Dano por energia |
|---|---|---|---|---|---|
| Tempo | 30 | 42 | 118.1 | 52 | 1.7 |
| Vida | 31 | 36 | 98.6 | 29 | 1.0 |
| Energia | 35 | 36 | 63.7 | 173 | 6.3 |
| Matéria | 33 | 35 | 70.5 | 85 | 3.3 |
| Peculiaridade | 35 | 36 | 101.8 | 663 | 24.5 |
| Espaço | 31 | 39 | 85.2 | 87 | 2.2 |
| Ancestralidade | 30 | 41 | 102.7 | 13 | 0.6 |

## Magias que mais dão dano por energia (as 15 primeiras)

| Magia | Esfera | Custo | Recarga | Dano | Dano/energia |
|---|---|---|---|---|---|
| Dança das Armas | Peculiaridade | 30 | 25.0 | 1260 | 42.0 |
| Flechas Autônomas | Energia | 24 | 12.0 | 1000 | 41.7 |
| Espadas do Sentinela | Energia | 30 | 14.0 | 1178 | 39.3 |
| Constelação Guardiã | Energia | 30 | 22.0 | 840 | 28.0 |
| Espada de Juramento | Peculiaridade | 26 | 30.0 | 675 | 26.0 |
| Espadas de Gelo | Matéria | 26 | 14.0 | 640 | 24.6 |
| Jardim de Cristais | Matéria | 28 | 22.0 | 480 | 17.1 |
| Órbita Forçada | Espaço | 30 | 18.0 | 230 | 7.7 |
| Orbe de Vigília | Energia | 22 | 18.0 | 150 | 6.8 |
| Corte Espacial | Espaço | 26 | 6.0 | 160 | 6.2 |
| Sangue Solar | Peculiaridade | 10 | 12.0 | 55 | 5.5 |
| Rede Voltaica | Energia | 26 | 14.0 | 120 | 4.6 |
| Relógio da Ruína | Tempo | 30 | 30.0 | 120 | 4.0 |
| Constelação de Singularidades | Espaço | 70 | 90.0 | 273 | 3.9 |
| Morte Silenciosa | Vida | 36 | 30.0 | 140 | 3.9 |
