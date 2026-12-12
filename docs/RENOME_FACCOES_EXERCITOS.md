MEGA PROMPT COMPLEMENTAR • RENOME / FACÇÕES / EXÉRCITOS

Implemente no 7 Esferas um sistema que permita a qualquer pessoa deixar
de ser um desconhecido, conquistar um nome, reunir seguidores, fundar
uma organização e deixar um legado histórico. O jogador e os NPCs devem
seguir as mesmas regras. O combate e a magia permanecem o coração do
jogo; a administração deve ser leve, intuitiva e opcional.

## 01 \| Princípios e compatibilidade

- Preserve o limite de três companheiros pessoais, que seguem
  diretamente o personagem. Esse limite não se aplica aos membros de uma
  facção ou exército, que operam em grupos com ordens próprias. Não
  transforme centenas de soldados em companheiros individuais.

- Cada pessoa conserva sua Esfera de nascimento, atributos, nível,
  funções, Marcas, personalidade e afinidades. A sincronia continua
  restrita a duas pessoas da mesma Esfera com afinidade suficiente.
  Pertencer a um exército não concede sincronia automática.

- Mantenha uma moeda simples, o ouro, e reaproveite a economia leve dos
  reinos: tesouro, comida, população, exército, ânimo e relações. Não
  exigir administração de salários individuais, cadeias produtivas ou
  centenas de cargos.

- Respeite a morte permanente do personagem, a possibilidade de criar
  outro ou selecionar entre cinco pessoas do mesmo nível, e a dissolução
  das Marcas quando seu criador morre. A organização e os registros
  históricos podem sobreviver ao fundador.

## A experiência desejada

O personagem começa sozinho. Recruta três amigos, ganha fama ao derrotar
um campeão, funda uma companhia mercenária, contrata soldados, nomeia um
comandante e envia o grupo para defender uma vila ou conquistar uma
fortaleza. Décadas depois, outro personagem encontra aquela organização
ainda viva e ouve histórias do fundador.

## Diretriz de implementação

Este é um complemento às regras de 7 Esferas e aos editores anteriores.
As propostas de valores, títulos, cargos e comportamentos abaixo são
padrões editáveis, não novos fatos do universo. O Claude deve pedir
aprovação antes de criar conteúdo definitivo ou alterar regras
existentes.

# 02 \| Renome, reputação e títulos

Separe três conceitos: renome mede quanto o nome circulou; reputação
indica como determinado povo ou grupo julga a pessoa; poder mede a
capacidade real de combate. Um vilão pode ter grande renome e reputação
negativa. Um mestre isolado pode ser muito forte e desconhecido.

| **Faixa sugerida**       | **Renome acumulado**            |
|--------------------------|---------------------------------|
| Desconhecido / Conhecido | 0–99 / 100–499                  |
| Respeitado / Notório     | 500–1.999 / 2.000–4.999         |
| Renomado / Lendário      | 5.000–9.999 / 10.000–49.999     |
| Mítico / Imortalizado    | 50.000–99.999 / 100.000 ou mais |

## Como o nome cresce

Registre vitórias contra adversários relevantes, descoberta de funções,
criação e ensino de Marcas, feitos mágicos, proteção de pessoas, crimes,
conquistas, fundação de facções, tratados, contribuição a guerras e
eventos extraordinários. O valor deve considerar dificuldade, impacto,
testemunhas e relevância histórica. Evite ganhar fama infinita repetindo
ações triviais.

Mantenha renome global e conhecimento por reino, facção ou região.
Notícias podem circular por testemunhas, soldados, viajantes,
comerciantes e anúncios. Ações secretas permanecem desconhecidas até
serem reveladas. Boatos podem ser falsos e corrigidos; o registro real
do acontecimento não muda.

## Nomeações e epítetos conquistados

| **Título de exemplo** | **Condição editável de conquista**                  |
|-----------------------|-----------------------------------------------------|
| O Inviolável          | Sequência de duelos relevantes sem derrota.         |
| Mestre das Funções    | Descobrir ou dominar funções de alta raridade.      |
| Pai das Marcas        | Criar e manter Marcas em numerosos aliados.         |
| A Calamidade          | Provocar cataclismo de impacto continental.         |
| O Pacificador         | Contribuir decisivamente para encerrar guerras.     |
| Devorador de Reinos   | Conquistar diversos reinos.                         |
| O Fundador            | Criar organização que alcance relevância histórica. |

Permita títulos históricos, regionais, honoríficos e negativos. O
personagem pode escolher o título exibido, mas não apagar feitos
conhecidos. O editor permite nome, condição, prioridade, exclusividade,
perda, alcance, reação e recompensa. Títulos não precisam conceder bônus
de combate.

# 03 \| Fundação de facções e recrutamento

## Criar uma organização em poucos cliques

No diálogo ou menu de organização, selecione Fundar facção, escolha
nome, brasão, cores, tipo, sede opcional e política de recrutamento. O
custo inicial e requisitos são configuráveis. Tipos iniciais: companhia
mercenária, ordem de guerreiros, guilda, grupo fora da lei, exército
independente e facção territorial. Todos usam a mesma estrutura de
dados.

- Recrutamento por conversa, oferta de ouro, afinidade, renome, convite,
  alistamento em sede ou integração de grupos. O NPC avalia a oferta
  conforme sua personalidade, situação, reputação do líder e relações
  entre Esferas e reinos.

- Cada membro tem um único vínculo militar principal ativo; outros
  vínculos sociais permanecem. Não duplicar pessoas ao mover um
  companheiro para um pelotão. Desligamento, expulsão, deserção e morte
  atualizam a lista imediatamente.

- O recrutado mantém suas funções, Marcas e equipamento. A facção pode
  fornecer itens, treinamento e remuneração; não cria habilidades
  inexistentes nem permite misturar Esferas arbitrariamente.

## Nomeações e cadeia de comando

| **Cargo**               | **Responsabilidade**                                   |
|-------------------------|--------------------------------------------------------|
| Fundador / Líder        | Define objetivos, autoriza gastos e nomeia sucessor.   |
| Vice-líder              | Substitui o líder conforme regras de sucessão.         |
| Comandante              | Recebe ordens gerais e conduz o exército.              |
| Capitão                 | Lidera um grupo e executa ordens locais.               |
| Soldado / Membro        | Cumpre tarefas e recebe remuneração.                   |
| Especialista (opcional) | Curador, batedor, guardião, instrutor ou outra função. |

Cargos, nomes, requisitos, permissões, quantidade de vagas e adicionais
salariais são editáveis. Nomear e destituir por um clique; o NPC avalia
aceitação. Cargos não se confundem com títulos conquistados. Um capitão
pode ser conhecido como “O Imortal”, mas perder o cargo sem perder o
título histórico.

## Grupos e exércitos

Uma facção pode organizar membros em grupos, sem limite rígido de
tamanho além do orçamento e desempenho. O jogador pode criar, renomear,
fundir e dividir grupos, escolher comandante e definir postura. Os três
companheiros pessoais podem participar da facção, mas permanecem
distintos dos grupos destacados. Se uma pessoa entrar num grupo, sua
ordem de seguir pessoalmente é suspensa enquanto estiver destacada.

# 04 \| Ouro, salários e manutenção

O objetivo é permitir criar um exército pagando ouro por dia, sem
planilhas. Cada facção tem tesouro próprio; o líder pode depositar,
retirar com permissão e consultar o saldo. Cada membro remunerado recebe
um salário diário configurável, com possibilidade de estabelecer valores
por cargo ou contrato individual.

## Regra diária simples

- No horário de pagamento definido pelo calendário do jogo, some os
  salários dos membros ativos, desconte do tesouro e credite as
  carteiras dos NPCs. A cobrança usa dias do jogo, não tempo real. Um
  registro por dia impede cobrança duplicada ao salvar, carregar ou
  avançar o relógio.

- A interface informa custo diário, saldo, autonomia e próximo
  pagamento. Exemplo ilustrativo: 30 soldados a 5 ouro e 2 capitães a 10
  ouro = 170 ouro/dia. Com 1.700 ouro e sem novas receitas, são 10 dias
  completos de salários.

- Se faltar ouro, registre o atraso por membro, pague conforme regra de
  prioridade explícita e mostre aviso. Atrasos reduzem confiança e podem
  causar recusa de ordens, deserções ou dissolução. Permitir renegociar
  salário, quitar dívidas ou dispensar membros. Não permitir tesouro
  negativo por acidente.

## Entradas e saídas

Receitas: depósitos do líder, contratos mercenários, recompensas de
missões, tributos autorizados, comércio opcional, doações e loot de
batalhas ou saques. Despesas: salários, recrutamento, compra de
equipamentos, reparos e manutenção opcional. Permita que o criador
desative despesas extras e mantenha somente o salário diário.

Loot coletivo: o grupo registra o que recolheu; a política configurável
divide ouro e itens entre tesouro, líder e participantes. Objetos e ouro
são transferidos de uma fonte real do jogo, nunca duplicados. O saque
tem consequências de reputação, leis e relações.

## Lealdade sem burocracia

Lealdade individual e ânimo coletivo devem reagir ao pagamento,
vitórias, derrotas, respeito, afinidade, medo e decisões do líder.
Utilize poucos indicadores claros: leal, satisfeito, insatisfeito, em
risco de deserção. Um membro pode abandonar ou trocar de facção; o
sistema não deve tratar todos como marionetes.

## Tela de organização

Uma única tela mostra nome, brasão, líder, membros, grupos, tesouro,
custo diário, lealdade, relações e ordens em execução. Botões
principais: recrutar, depositar ouro, nomear, criar grupo, dar ordem e
dispensar. Recursos avançados aparecem apenas quando necessários.

# 05 \| Ordens e comportamento militar

O jogador seleciona um grupo no mapa ou na tela de organização, escolhe
uma ordem, indica um alvo válido e confirma. O comandante distribui
tarefas automaticamente. As ordens são ações do jogo, baseadas em seus
sistemas de combate, movimentação, eventos e IA.

| **Ordem**           | **Comportamento esperado**                                                         |
|---------------------|------------------------------------------------------------------------------------|
| Seguir / Reunir     | Deslocar-se até o líder ou um ponto de reunião.                                    |
| Mover / Acampar     | Viajar até local selecionado e permanecer ali.                                     |
| Defender / Guardar  | Proteger pessoa, objeto, vila ou território.                                       |
| Patrulhar           | Percorrer rota escolhida e reagir a ameaças.                                       |
| Atacar              | Enfrentar entidade ou grupo hostil indicado.                                       |
| Saquear             | Recolher recursos de alvo permitido pelas regras do jogo; registrar consequências. |
| Conquistar          | Disputar controle de região ou fortaleza com regras editáveis.                     |
| Escoltar / Resgatar | Proteger ou recuperar entidade designada.                                          |
| Retirar / Recuar    | Abandonar confronto e reagrupar-se em segurança.                                   |
| Treinar / Descansar | Melhorar atributos conforme regras ou recuperar recursos.                          |
| Cancelar / Voltar   | Interromper missão e retornar à sede ou ponto escolhido.                           |

## Posturas e autonomia

Posturas simples: defensiva, equilibrada, agressiva e evitar combate.
Permitir limites de perseguição, preservação da vida, uso de funções,
destruição de estruturas e tratamento de derrotados de acordo com as
regras e personalidades do jogo. Ações hostis contra reinos neutros
exigem confirmação clara do jogador. O NPC pode recusar ordem impossível
ou incompatível com suas regras.

Cada ordem registra alvo, prioridade, estado (aguardando, viajando,
executando, concluída, falhou, cancelada), progresso e motivo de falha.
Se o alvo morrer, mudar de dono ou deixar de existir, reavaliar a
missão, sem loops infinitos. Ordens podem ser substituídas ou
enfileiradas.

## Combate e magia coletiva

Perto do jogador, os membros usam o mesmo executor de funções e combate
individual, respeitando energia, domínio, fluxo, força funcional,
estamina e afinidades. Comandantes podem coordenar aliados; funções
poderosas, Marcas e cataclismos mantêm suas regras existentes. Evite
fogo amigo quando a função permitir filtragem de alvos; poderes
indiscriminados têm suas consequências normais.

# 06 \| Facções, território e história viva

## Organizações criadas pelos NPCs

NPCs podem fundar facções, recrutar, nomear, pagar, receber contratos,
defender-se, dissolver grupos, formar alianças ou entrar em conflito
conforme objetivos, personalidade e recursos. Use o diretor de eventos
já previsto: não é necessário simular um plano estratégico completo para
cada NPC. Limite a frequência de decisões e valide custos e condições
antes da criação.

## Diplomacia e território

Reutilize as relações dos reinos: aliado, neutro, rival, hostil e em
guerra, com valores editáveis. A facção pode ter sede, acampamento ou
regiões controladas. Conquistar uma região modifica o controle e
desencadeia eventos, não altera automaticamente todos os habitantes ou a
Esfera de ninguém. A aceitação de membros de outros reinos segue as
regras de 7 Esferas. Permita tratados, contratos, rendição e dissolução.

## Crônicas e biografia automática

Cada acontecimento relevante gera um registro com ID, data do mundo,
participantes, local, ação, resultado e alcance da notícia. Exemplos:
fundou uma ordem; descobriu uma função; venceu um mestre; nomeou um
comandante; perdeu uma guerra; destruiu uma fortaleza; assinou paz;
morreu. Não registre cada passo ou ataque comum. Vincule o registro a
pessoas, organizações e regiões para consultar a história por vários
caminhos.

Os NPCs usam o banco de diálogos existente com variáveis para nome,
título, local, feito e facção. Exemplo: “Dizem que {nome}, o {titulo},
fundou {faccao} depois da batalha de {local}.” A fala só é usada se o
personagem conhece o acontecimento. Não gerar referências a fatos que
nunca ocorreram.

## Morte, sucessão e legado

- Quando o líder morre, interrompa suas ordens pessoais, remova suas
  Marcas conforme a regra original e registre sua morte. As ordens do
  exército continuam sob o comando válido, se houver. Não ressuscitar o
  líder nem transferir seus poderes automaticamente.

- A organização pode passar ao sucessor nomeado, ao vice-líder, a um
  candidato escolhido pela própria facção ou se fragmentar, conforme
  regra editável. Se não houver sucessor, aguardar resolução ou
  dissolver. Tesouro e bens coletivos permanecem na organização.

- O jogador que começa outra vida não recebe automaticamente o exército
  anterior. Pode tentar ingressar, herdar ou disputar liderança por
  regras normais. Discípulos, funções ensinadas, descendentes,
  monumentos, ruínas, conquistas e notícias continuam existindo.

Permita eventos de homenagem, estátuas, túmulos, livros e nomes de
lugares, com modelos e critérios editáveis pelo criador. A fama pode
enfraquecer com o tempo, mas grandes feitos permanecem no registro
histórico.

# 07 \| Editor, desempenho e validação

## Integração sem um novo estúdio gigantesco

Adicione áreas de Renome e Legado ao editor de Pessoas, e Facções e
Ordens ao editor de Eventos ou Sistema. Mantenha um modo de edição em
português, com propriedades simples, pesquisa, modelos, prévia e
validação. Tudo deve salvar por ID e ser reutilizável.

- Editáveis: títulos e limiares, feitos e pontuação, difusão da fama,
  cargos e permissões, tipos de facção, recrutamento, salários,
  lealdade, loot, sucessão, ordens, posturas, regras territoriais e
  eventos. Nenhum título ou facção precisa ser escrito manualmente no
  código.

- Integre com os editores de pessoas, mundo, itens, funções, Marcas e
  eventos. O criador deve conseguir definir, por exemplo, uma ordem que
  só recruta usuários do Tempo e um título concedido a quem vencer seu
  mestre.

## Simulação por distância

Use a mesma estratégia das regras do jogo: próximo (cerca de 100 m como
ponto de partida), combate e física completos; na região, grupos com
deslocamento e resolução de conflitos simplificados; longe, estados
agregados, eventos e personagens importantes acompanhados
individualmente. Não instanciar todos os soldados de um exército
distante. A resolução abstrata precisa registrar mortes, ferimentos,
gastos, loot e alterações territoriais sem duplicação. Ao aproximar-se,
materializar a situação real registrada, com IDs persistentes.

Use orçamento de atualização, limites de instâncias visuais e testes no
Ryzen 7 com 24 GB de RAM e Radeon 680M. Não prometer capacidade de
milhares de combatentes renderizados simultaneamente. Escalas maiores
dependem de medição real.

## Implementação e testes de aceitação

- Primeiro: registro histórico, renome, títulos, grupos, recrutamento,
  tesouro e salário. Depois: ordens, nomeações, relações e IA de
  facções. Por fim: sucessão, território, diálogos e simulação distante.
  Integrar principalmente nas etapas 7–9 já previstas, sem atrasar o
  primeiro combate jogável.

- Validar: recrutar além de três sem ampliar os companheiros pessoais;
  pagar 10 dias inclusive após salvar; testar falta de ouro; nomear e
  substituir comandante; atacar e cancelar; saquear sem duplicar loot;
  NPC fundar facção; conquistar um título; líder morrer e Marcas
  sumirem; sucessor assumir; voltar com novo personagem e encontrar o
  legado.

- Cada teste deve usar os próprios editores e sistemas reais, com
  evidência no jogo. Informar limitações e dependências. Não apresentar
  botões vazios como funcionalidades concluídas.

Critério final: conseguir viver como aventureiro solitário ou fundador
de uma ordem lendária, dar ordens com poucos cliques e ver o mundo
lembrar o que aconteceu, inclusive quando o personagem que começou tudo
já morreu.
