# 7 Esferas — relatório final

Data: 13/12/2026. Godot 4.7.2, renderizador Compatibility. Repositório:
github.com/Generadevde/7esferas (branch main).

## Em uma frase

As 10 etapas do plano estão feitas e testadas rodando: 182 testes automáticos
passam (`0 falhas`), os 200 poderes do catálogo rodam na arena, e cada parte
foi conferida com fotos reais. O que ficou parcial está listado abaixo, com o
motivo e o caminho para continuar.

## Como abrir

Veja docs/MANUAL.md: importe `project.godot` no Godot 4.7 e aperte F5. Os
testes rodam com `godot --headless --path . -s testes/rodar.gd`.

## O que existe (com a prova)

| Parte | O que dá para fazer | Prova |
| --- | --- | --- |
| Mundo | terreno por pedaços, biomas, água, rios, lagos, estradas, céu, clima, calendário, regiões com reino, gerador por semente | teste_terreno, teste_editor_mundo, fotos das etapas 1 e 5 |
| Construções | 50 módulos, prefabs, muros, mecanismos, portas com chave e alavanca, destruição por peça com apoio, fogo, conserto com material | teste_construcoes, teste_vila_viva_de_ponta_a_ponta |
| Pessoas | corpo, rotina, necessidades, falas do seu banco, conversa de 4 opções, companheiros, sincronia, renome e títulos, culturas, profissões | teste_pessoa, teste_pessoas_vida, teste_conversas |
| Luta | golpes, defesa, aparar, esquiva, estamina, fuga, poupar ou acabar | teste_luta |
| Magia | peças, executor único jogador/NPC, Marcas, meditação, tempo local, portais, invocação, choques | teste_magia, teste_marcas |
| Catálogo | os 200 poderes (112 aprovados, 77 parciais, 11 bloqueados) | teste_catalogo, docs/CATALOGO.md |
| Poder global | escala até planeta, os 14 cataclismos, dimensões e portais | teste_poder_global, fotos 47–51 |
| Sociedade | 7 reinos simulados, leis, crimes, procurados, guardas, caçadores, bandidos, facções, guerra, conquista | teste_sociedade, teste_mundo_vivo |
| IA do mundo vivo | os 15 testes obrigatórios do documento | teste_ia_mundo (15 de 15) |
| Bichos | 12 comuns (domesticar, produzir, montar), 12 fantásticos, 3 chefes com fases | teste_bichos |
| Itens e economia | 42 itens, loot, craft, lojas, serviços, preço com fatores | teste_itens, teste_economia |
| Eventos e missões | editor de seis perguntas, missões com saídas, encontros, invasões, cenas, ameaça em capítulos | teste_eventos, teste_objetivos |
| Objetivos | ambição (5), campeões e duelo, trono, unir ou dominar, missões dos reinos, legado | teste_objetivos, fotos 52–54 |
| Save | tudo salva e volta (testado em JSON, como o jogo grava) | teste_15_salvar_e_carregar_tudo, teste_vila_viva |
| Editores | Mundo, Magias, Eventos, Pessoas, Itens e Sistema; um modo só; desfazer em todos | teste_editor_*, fotos r2 |
| Acabamento | tutorial na hora certa, qualidade baixa/média/alta, acessibilidade, manual | teste_dicas_do_tutorial, fotos r2_02 e r2_03 |

Os 12 objetos de exemplo do documento de itens, conferidos um a um:

| Objeto | Como se faz | Situação |
| --- | --- | --- |
| Baú trancado com loot | peça "baú" + tabela de loot + chave | pronto |
| Porta com chave e alavanca | porta trancada + "Ligar mecanismo" | pronto |
| Cadeira utilizável | peça com a função sentar | pronto |
| Cama que permite descanso | peça com a função dormir | pronto |
| Forja com receitas e combustível | estação "fabricar" + receitas | parcial: sem combustível |
| Bebedouro que atende animais | peça com a função beber | parcial: os bichos ainda não procuram água |
| Cerca destrutível | muro/cerca em linha | pronto |
| Torre com suporte estrutural | prefab torre + apoio das peças | pronto |
| Árvore que cresce e pode ser cortada | cortar com machado; crescer pelo poder global | parcial: árvore não cresce sozinha com o tempo |
| Cristal que alimenta portal | peça cristal + evento (interagir → abrir portal) | pronto, por evento |
| Altar que concede Marca por evento | peça rezar + evento (interagir → ensinar magia) | pronto, por evento |
| Estátua que desperta como criatura | evento (interagir → destruir área + fazer aparecer bicho) | pronto, por evento |

## Revisão 1 — abrangência (funcional e técnica)

Reli o plano e a matriz de requisitos linha por linha e comparei com o
código e com os testes. O que achei e consertei nesta revisão:

- O projétil batia no chão antes de ver quem estava no caminho do quadro;
  com o jogo lento, ele errava o alvo.
- Peça sem dano não punha estado (sono, controle, confusão); o Campo também não.
- A magia continuava rodando quando quem lançou saía do mundo.
- Invocação tirada do mundo por outra coisa quebrava a peça.
- O editor Sistema e a aba de equipamentos do editor de pessoas eram
  espaços vazios; agora funcionam.
- O tamanho da interface só valia depois de mexer na configuração.
- O teste de arena dos 200 deixava zonas de tempo e restos para os outros
  testes; agora limpa.
- A matriz (docs/REQUISITOS.md) e o plano foram atualizados com o estado
  real de cada item.

## Revisão 2 — experiência e acabamento

Percorri o menu, as configurações, a criação da pessoa, o jogo (HUD, diário,
conversa, comércio, mapa) e os editores pelas fotos reais (xvfb, o mesmo
renderizador que você usa). Consertei:

- O rótulo "Etapa 3" no canto do menu.
- Mensagens de validação de eventos com palavras sem acento ("missao").
- A câmera da prévia de bichos cortava os grandes (agora usa o tamanho real).
- As cores dos 156 poderes novos: gelo azul, fogo laranja, vazio roxo etc.,
  em qualquer esfera; três poderes ganharam visual melhor.
- Desfazer e refazer pelo teclado não valiam em todos os editores.

Beleza e diversão precisam do seu julgamento: as fotos mostram o que existe,
mas não substituem jogar.

## Desempenho

Veja docs/DESEMPENHO.md. Resumo (processador, máquina sem placa de vídeo):
um dia de 1000 pessoas longe custa 26 ms; 40 NPCs com corpo, 8 ms por quadro;
um cataclismo de planeta se espalha sem passar de 24 ms num quadro. O tempo
de desenho só dá para medir no seu notebook (o passo a passo está no arquivo).

## O que ficou parcial e por quê

- **Construir jogando** (pôr peça por peça durante o jogo): existe no
  editor e o conserto com material existe; falta o modo de construção no
  jogo com custo e fases.
- **Navegação**: os NPCs passam pelas portas e refazem o caminho na hora,
  mas não há malha de navegação; em construções muito fechadas eles podem
  travar.
- **Linha do tempo da magia com scrub** e som escolhido por fase.
- **Pincéis**: carimbo, máscara, simetria, copiar e colar área; ponte por
  linha; mais materiais de chão e pegadas; criador de árvores.
- **Diplomacia** entre facções, pedir rendição e reforço, loot coletivo,
  caravanas, moedas próprias, produção que abastece as lojas.
- **Catálogo**: 77 poderes parciais e 11 bloqueados. Os bloqueados dependem
  de conteúdo seu (fatos, diálogos, cenas) ou de peças novas (inventário à
  parte, chão andável, degraus). A nota de cada um está em docs/CATALOGO.md e
  na ficha da magia.
- **Corpos dos fantásticos**: são feitos pelo mesmo gerador de bichos
  (caixas low poly); o peixe e a serpente usam corpo de quadrúpede com
  pernas mínimas. Funcionam, mas merecem modelos melhores.
- **Conteúdo seu**: a ameaça grande tem o sistema de capítulos, mas
  nenhuma história escrita (a regra é não inventar conteúdo).

## Como continuar

1. Jogar uma hora e anotar o que não ficou bonito ou divertido.
2. Escrever a primeira ameaça grande (Eventos → Ameaça grande).
3. Medir os quadros por segundo no notebook (docs/DESEMPENHO.md).
4. Próximas peças de magia que destravam mais do catálogo: "chão andável"
   (Ponte de Cristal, Escada de Pedra), "inventário à parte" (Bolsão
   Dimensional), "copiar poder" (Ladrão de Assinaturas).
5. Modo de construção no jogo, usando os módulos e o conserto que já existem.

## Onde está cada coisa

- docs/MANUAL.md — como abrir, controles, tutorial, os editores.
- docs/PROGRESSO.md — o que foi feito em cada etapa e onde parou.
- docs/REGRAS.md — todas as suas decisões e as que eu tomei sozinho.
- docs/REQUISITOS.md — a matriz de requisitos com a prova de cada um.
- docs/CATALOGO.md — os 200 poderes com a situação.
- docs/DESEMPENHO.md — as medições.
- docs/CHANGELOG.md — as mudanças por etapa.
