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
| Loot | 55 | 2 |
| Armas | 70 | 3 |
| Consumíveis | 75 | 4 |
| Itens | 80 | 5 |
| Itens no chão | 70 | 6 |
| Aleatoriedade | 70 | 7 |
| Combate | 85 | 8 |
| Evolução de NPC | 75 | 9 |
| Personalidades | 80 | 10 |
| Animais | 75 | 11 |
| Reinos | 85 | 12 |
| Marcas | 85 | 13 |
| Funções | 85 | 14 |
| Mapa | 80 | 15 |
| Editores | 85 | 16 |
| Fator replay | 65 | 17 |
| Jogabilidade | 60 | 18 |

A ordem segue a dependência: equipamento e loot primeiro (combate, replay e
jogabilidade dependem deles); jogabilidade por último, porque é a soma.

## O que falta em cada parte (lista de trabalho)

### 1. Armaduras (ITENS 04)
- [ ] Aparece no corpo: cabeça, torso, pernas, pés, mãos, ombros, capa, cintura, escudo; jogador e NPC.
- [ ] Slots que faltam: ombros, pernas, anéis, amuletos (além dos atuais).
- [ ] Defesa por tipo de dano (corte, impacto, perfura, fogo, gelo, raio, espacial…), absorção, peso que tira mobilidade, durabilidade.
- [ ] Conjuntos: bônus por quantidade de peças; Marca do conjunto completo (Armadura do Dragão), idempotente.
- [ ] Encaixes de gemas/runas com regras de acúmulo.
- [ ] Exemplos funcionais: Manto do Vazio, Botas de Cronávia, Armadura do Dragão.
- [ ] Comparação ao trocar (resultado líquido, sem esconder penalidades).
- [ ] Conjuntos de exemplo por material (tecido, couro, ferro) em todos os slots.

### 2. Loot (ITENS 06)
- [ ] Raridade em todo item (comum → lendário) com cor, som e brilho.
- [ ] Tabelas com pesos, chance separada de quantidade, condições, grupos exclusivos, garantidos, únicos, limites.
- [ ] Tabelas por inimigo (bandido, soldado, guarda, comerciante, viajante), por bioma/região e por chefe.
- [ ] Prévia de probabilidade e simulação com semente no editor, sem mexer no mundo.
- [ ] Saque: pegar tudo, comparar, deixar; loot coletivo do grupo.
- [ ] Baús das vilas e acampamentos com tabelas.

### 3. Armas (ITENS 03)
- [ ] Famílias com jeito próprio: espada, adaga, machado, lança, martelo, arco, besta, cajado, foice, chicote, garras, armas duplas, punhos, escudo ofensivo, arremessáveis.
- [ ] Uma e duas mãos, mão esquerda, guardar nas costas/cintura.
- [ ] Ataques: combos por família, crítico, perfuração, postura, acerto múltiplo.
- [ ] À distância de verdade: munição, trajetória, queda, penetração.
- [ ] Desgaste e conserto; poder incorporado em ataque carregado; trilha e som de material.

### 4. Consumíveis (ITENS 05)
- [ ] Sede e temperatura; efeitos imediato, gradual, atrasado, periódico.
- [ ] Buffs, debuffs, transformação, percepção, função de outra esfera por um tempo.
- [ ] Substâncias com efeito adverso, tolerância, dependência e abstinência fictícias; legalidade por reino.
- [ ] Frescor e deterioração; comida estragada; culinária.
- [ ] Arremessar e aplicar em outro; tempo de uso e interrupção.
- [ ] Os exemplos: pão de Ferramar, fruta luminescente, antídoto de Verdelume, elixir de metamorfose, água purificada, sal de conservação.

### 5. Itens (ITENS 02, 06)
- [ ] Desmontar, refinar, consertar item, encantar; qualidade e falha opcional.
- [ ] Receitas descobertas, aprendidas por livro/NPC, por evento, por experimentar.
- [ ] Combustível nas estações; produção que abastece as lojas.
- [ ] Craft atômico (inventário cheio, cancelar, estação destruída).

### 6. Itens no chão
- [ ] NPCs pegam (gananciosos, bandidos, quem precisa); dono e furto.
- [ ] Limpeza com o tempo (comum some, raro fica, bolsa de morte fica mais).
- [ ] Juntar pilhas perto; nome e raridade visíveis; física ao cair.

### 7. Aleatoriedade
- [ ] Variação nos itens (qualidade e atributos sorteados por raridade).
- [ ] Acontecimentos aleatórios do mundo (viajantes, mercador ambulante, tempestades, achados).
- [ ] Encontros por bioma e hora; sorteio com semente para repetir quando quiser.

### 8. Combate
- [ ] Pedir rendição e render-se; chamar reforço.
- [ ] Golpes por família de arma; luta montada; bloqueio perfeito com evento.

### 9. Evolução de NPC
- [ ] Aprender com mestre (discípulos), desafiar por posição.
- [ ] Nascer (casais, filhos) e morrer de velhice, herança.

### 10. Personalidades
- [ ] Traição (de companheiro, membro de facção, aliado).
- [ ] A personalidade muda com o que a pessoa vive.

### 11. Animais
- [ ] Corpos sem pernas (serpente, peixe) e asas certas no voo.
- [ ] Bichos procuram água; montaria que voa controlada pelo jogador.
- [ ] Treino do bicho além do serviço.

### 12. Reinos
- [ ] Diplomacia (alianças, tratados, tributo, embaixadas) e entre facções.
- [ ] Caravanas entre cidades; moedas próprias (opcionais).

### 13. Marcas
- [ ] Duas condições numa Marca; acúmulo por tipo de dano; refletir dano exato; gatilho de cura; gatilho de aliado em perigo.

### 14. Funções
- [ ] Peças novas que destravam o catálogo: chão andável, inventário à parte, copiar poder, ângulo por peça, condição de lugar, voo para pessoas, ilusão por observador, replay de ações.
- [ ] Meta: os 200 aprovados (fora o que depende de conteúdo dele).

### 15. Mapa
- [ ] Navegação (malha) que se atualiza com construções.
- [ ] Nomes de lugares pelo gerador (das culturas); ponte por linha; mais materiais de chão.

### 16. Editores
- [ ] Linha do tempo da magia com scrub e som por fase.
- [ ] Pincéis: carimbo, máscara, simetria; selecionar área, copiar, colar, girar; regenerar só a seleção.
- [ ] Criador de árvores, arbustos, rochas e cristais.

### 17. Fator replay
- [ ] Começos diferentes por esfera, ofício e ambição (lugar e kit).
- [ ] Tudo das partes 1–7 (variedade de itens, loot e acontecimentos).

### 18. Jogabilidade
- [ ] Construir jogando (custo, fases).
- [ ] Balanço com tabela (dano, custo de magia, fome, preços, XP) e teste da primeira hora simulada.

## Registro do andamento

(cada parte terminada ganha uma linha aqui, com o commit e os testes)
