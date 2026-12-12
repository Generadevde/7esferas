# Editores de itens, objetos, criaturas e comércio

MEGA PROMPT COMPLEMENTAR PARA CLAUDE \| Especificação de desenvolvimento

Quero criar equipamentos, consumíveis, objetos interativos, animais,
criaturas, moedas, lojas e serviços usando ferramentas visuais simples.
Este documento complementa os editores de mundo, magias, Marcas, eventos
e NPCs. Não substitua o que já funciona; integre e amplie.

## Princípios inegociáveis

- Simplicidade: criar um item, uma cadeira ou um lobo funcional em
  poucos minutos, com modelos iniciais e valores sensatos.

- Abrangência: combinar propriedades e comportamentos sem classes
  rígidas. Uma espada pode ser uma chave, uma montaria pode voar e uma
  árvore pode invocar criaturas.

- Beleza: modelos low poly consistentes, materiais, animações, sons e
  efeitos bem compostos.

- Independência: editar, testar, duplicar, salvar e reutilizar tudo sem
  pedir código específico para cada novo conteúdo.

## Mapa deste documento

01–05 Arquitetura, itens, armas, armaduras e consumíveis. 06–08 Craft,
loot, objetos e criação visual. 09–12 Animais, ecologia, domesticação e
chefes. 13–15 Integração e catálogos. 16–19 Moeda, lojas, economia dos
reinos, serviços e testes comerciais.

## Instrução ao Claude

Leia o projeto atual antes de implementar. Identifique os componentes
existentes, proponha migrações compatíveis, implemente funcionalidades
reais e valide com testes. Não declare pronta uma ferramenta apenas
porque sua interface existe. Os exemplos são dados criáveis pelo editor,
não scripts exclusivos.

# 01 Arquitetura e interface

Utilize uma arquitetura orientada a dados: definições compartilhadas
descrevem os recursos; instâncias armazenam o estado mutável no mundo ou
no inventário.

## Modelo comum

- ID estável, nome, descrição, ícone, etiquetas, categoria, versão,
  autor opcional, referências e variantes.

- Componentes opcionais: aparência, inventariável, equipável,
  consumível, interagível, destrutível, emissor de eventos, recipiente,
  veículo, criatura, fonte de loot e emissor de magia.

- Separar configuração de estado: uma espada tem dano-base na definição;
  cada exemplar tem durabilidade, encantamentos, dono e histórico
  próprios.

- Registro de atributos, eventos, efeitos, condições e referências
  compatível com os editores de magias e NPCs; não duplicar esses
  sistemas.

## Experiência de edição

Modo rápido: escolher modelo, preencher nome, aparência e propriedades
essenciais, testar e salvar. Modo personalizado: cartões de componentes
com edição visual. Modo avançado: lógica por nós para condições,
gatilhos, variáveis e sequências. Os três editam os mesmos dados.

Painel esquerdo com biblioteca, busca e favoritos; centro com prévia 3D
e manipulação direta; direita com propriedades; base com testes,
animação e eventos. Campos avançados recolhidos por padrão.

Ofereça comparação de versões, duplicação, desfazer/refazer, salvamento
seguro, validação de referências, filtros e miniaturas geradas
automaticamente.

## Ciclo de trabalho

Criar → pré-visualizar → testar em arena → corrigir → salvar na
biblioteca → colocar no mundo ou vincular a NPC, receita, evento ou
tabela de loot. Mudanças de definição devem informar quais instâncias e
recursos dependem dela.

# 02 Itens: categorias e propriedades

Um item é um recurso que pode existir no inventário, ser transportado,
utilizado, equipado, vendido, descartado ou materializado no mundo.

## Categorias iniciais

- Consumíveis: alimentos, bebidas, poções, elixires, medicamentos e
  substâncias fictícias.

- Equipamentos: armas, armaduras, ferramentas, escudos, acessórios,
  grimórios, bolsas e equipamentos de montaria.

- Recursos: minérios, madeira, couro, fibras, sementes, gemas,
  essências, componentes mágicos e peças de construção.

- Especiais: chaves, cartas, mapas, livros, relíquias, moedas, itens de
  missão, ovos, selos, tomos de magia e inscrições de Marcas.

## Propriedades configuráveis

Peso, volume, preço, raridade, empilhamento máximo, quantidade,
qualidade, durabilidade, condição, nível, requisitos, propriedade,
restrição de troca, perecibilidade, temperatura, cargas e recarga. Todos
opcionais quando inaplicáveis.

Inventário por slots, peso ou ambos, conforme configuração do jogo;
arrastar e soltar, dividir e unir pilhas, comparação, filtros, busca,
uso rápido, transferência entre recipientes e equipamentos.

Empilhar apenas instâncias equivalentes nas propriedades que influenciam
o gameplay. Definir regra de consumo de unidades, descarte, perda por
morte e retorno de recipientes vazios.

## Ações e identidade

Cada item pode oferecer ações contextuais: usar, equipar, ler, abrir,
quebrar, reparar, desmontar, colocar no chão, entregar, alimentar
criatura, aplicar em outro objeto, aprender poder ou vincular a um
evento.

Raridade, poder e valor não são a mesma coisa. Permitir raridades
personalizadas, nomes procedurais, variantes culturais dos sete reinos e
relíquias únicas sem duplicação acidental.

# 03 Armas, ferramentas e combate

Construir armas usando componentes de combate reutilizáveis. Não limitar
o poder a números de dano.

## Famílias e empunhadura

Espadas, adagas, machados, lanças, martelos, arcos, bestas, cajados,
foices, chicotes, garras, armas duplas, punhos, escudos ofensivos, armas
arremessáveis, ferramentas e armas mágicas customizadas.

Configurar mão esquerda, direita, duas mãos, encaixes de empunhadura,
posição ao guardar, requisitos físicos, animações, alcance, peso,
velocidade e recuperação.

## Editor de ataques

- Golpes e combos: preparação, janela ativa, recuperação, encadeamento,
  cancelamento, stamina e resposta ao impacto.

- Dano físico e mágico, crítico, perfuração, bloqueio, postura,
  resistência, impulso, área, acerto múltiplo, alvo e multiplicadores
  condicionais.

- Ataques à distância: origem, munição, trajetória, velocidade,
  dispersão, queda, penetração e efeitos no impacto.

- Ferramentas: ações válidas, materiais compatíveis, eficiência,
  desgaste, qualidade do recurso coletado e interação com terreno ou
  objetos.

## Poderes incorporados

Permitir vincular funções (feitiços) e Marcas a armas. Uma espada pode
lançar uma lâmina espacial em um ataque carregado; um arco pode invocar
flechas autônomas; um martelo pode produzir uma onda de choque.

Usar eventos do sistema de combate para efeitos de acerto, bloqueio
perfeito, golpe crítico, quebra, morte e equipamento. Prevenir ciclos de
dano reflexivo e duplicação de eventos.

Oferecer trilhas de arma, brilho, som de material, partículas e
animações de impacto; intensidade visual independente do dano. Testar
golpes contra alvos, escudos e estruturas.

# 04 Armaduras e acessórios

Equipamentos devem alterar aparência, atributos, resistências e
possibilidades de ação, com liberdade para criar peças simples ou
artefatos lendários.

## Slots e proteção

Cabeça, torso, pernas, pés, mãos, ombros, capa, cintura, anéis,
amuletos, costas e slots personalizados. Permitir roupas cosméticas e
sobreposição com regras claras.

Defesa por tipo de dano, absorção, resistência elemental, redução de
impacto, proteção contra clima, peso, mobilidade, ruído, durabilidade e
compatibilidade com espécie ou forma corporal.

Definir cobertura por região corporal quando o sistema de combate
suportar; caso contrário, aplicar proteção agregada. Não simular um
sistema anatômico inexistente.

## Conjuntos e encantamentos

- Bônus por quantidade de peças, combinação de etiquetas, material ou
  afinidade.

- Encaixes para gemas, inscrições, componentes, runas e efeitos de
  equipamento.

- Regras de acúmulo: somar, multiplicar, maior valor, substituir,
  limitar ou não acumular.

- Marcas concedidas enquanto equipado: adicionar/remover de forma
  idempotente, preservando outras fontes da mesma Marca.

## Exemplos funcionais

Manto do Vazio: reduz dano espacial e permite atravessar barreiras
elegíveis por tempo limitado. Botas de Cronávia: deixam uma imagem
residual ao esquivar. Armadura do Dragão: fortalece o portador com uma
Marca passiva enquanto o conjunto está completo.

Editor de comparação mostra o resultado líquido das trocas de
equipamento, inclusive penalidades, efeitos condicionais e sinergias.
Não esconder consequências negativas.

# 05 Consumíveis e substâncias fictícias

Criar desde uma maçã até elixires capazes de transformar o corpo,
alterar sentidos ou conceder temporariamente uma função de outra Esfera.
As substâncias aqui são mecânicas ficcionais de RPG, não receitas ou
orientações reais.

## Efeitos e uso

- Cura, fome, sede, energia, mana, temperatura, recuperação, buffs,
  debuffs, antídotos, transformação, resistência, percepção e alterações
  mentais.

- Ingestão, aplicação, arremesso, consumo por criatura, contato ou
  ativação ritual; definir alvo, animação, tempo de uso, interrupção e
  quantidade consumida.

- Efeito imediato, gradual, atrasado, periódico ou condicionado;
  duração, intensidade, curva de efeito, remoção e possibilidade de
  acumular.

## Drogas e riscos dentro do jogo

Permitir substâncias medicinais, estimulantes, sedativas, alucinógenas
ou mágicas inventadas. Cada uma pode ter vantagens, efeitos adversos,
intoxicação, tolerância, dependência e abstinência simuladas por estados
e atributos fictícios.

Definir limites de acúmulo, recuperação, interação com outras
substâncias, resistência da espécie, reações de NPCs e legalidade
variável entre reinos. Tudo opcional, com valores de gameplay e sem
equivalência a dosagens reais.

Exemplo: Néctar do Eco aumenta percepção espiritual durante um minuto de
jogo, depois reduz concentração; usos repetidos elevam um medidor
fictício de saturação.

## Alimentação e conservação

Valor nutricional abstrato, preferências, categoria alimentar, frescor,
deterioração, preparação, recipiente, temperatura e armazenamento.
Comida estragada pode produzir estados de gameplay configuráveis.

Exemplos: pão de Ferramar, fruta luminescente, poção de regeneração,
antídoto de Verdelume, elixir de metamorfose, água purificada e sal de
conservação.

# 06 Craft, economia e loot

O editor deve conectar recursos a fontes, transformações, mercados e
recompensas, sem obrigar o usuário a criar cada ligação manualmente.

## Receitas e fabricação

Ingredientes exatos ou por etiquetas, quantidades, ferramentas,
estações, tempo, custo, requisitos, alternativas, qualidade, subprodutos
e falhas opcionais. Permitir receitas de fabricação, reparo,
desmontagem, refino, culinária e encantamento.

Não restringir a criação a uma tabela fixa. Receitas podem ser
descobertas, aprendidas por livro ou NPC, desbloqueadas por evento ou
registradas automaticamente ao experimentar combinações válidas.

Validar consumo e produção atomicamente: impedir duplicação quando o
inventário está cheio, o jogador cancela ou a estação é destruída.

## Economia e recompensas

Preço-base, moeda, oferta, demanda, estoque, reposição, reputação,
taxas, origem cultural e restrições de comércio. Mercadores usam
inventários e tabelas configuráveis.

Tabelas de loot com pesos relativos, quantidade, condições, raridade,
grupos exclusivos, recompensas garantidas, limites por evento e
possibilidade de recompensa única. Separar chance de quantidade.

Prévia mostra probabilidades efetivas; simulação com semente fixa e
várias execuções verifica distribuição, sem alterar o mundo real do
jogo.

## Experiência de saque

Coleta no cenário, recipientes, corpos, baús, colheita, mineração,
pesca, missões e chefes. Permitir coletar tudo, comparar, transferir
para baú quando disponível e deixar itens.

Mostrar ícone, nome, raridade, quantidade, atributos e efeitos. Sons e
animações de raridade configuráveis, sem exigir uma tela de recompensa
para cada recurso comum.

# 07 Objetos físicos e destruição

Criar objetos de cenário funcionais, não apenas decoração. Integrar
diretamente ao editor de mundo e ao sistema de destruição já
especificado.

## Biblioteca e montagem

- Móveis, camas, mesas, cadeiras, portas, janelas, cofres, baús, barris,
  caixas, lanternas, estátuas, altares, árvores, rochas, recursos
  coletáveis, cercas, portões e mecanismos.

- Estações de trabalho: forja, bancada, cozinha, laboratório, tear,
  moinho, altar mágico e instalações para animais.

- Módulos estruturais com pontos de encaixe, tamanho, material, suporte,
  rotação, variantes, colisão e conexões.

## Comportamento e interação

Abrir/fechar, trancar/destrancar, sentar, dormir, guardar, coletar,
colher, acender/apagar, mover, empurrar, ativar, reparar, desmontar,
produzir e emitir sinais. Configurar condições, permissões, animações e
eventos.

Mecanismos por conexões: alavanca abre portão, placa aciona armadilha,
cristal alimenta portal, sino dispara alerta e forja consome
combustível. Estado do mecanismo deve persistir.

## Destruição e persistência

Configurar integridade, resistências, limiar de quebra, estados
intacto/danificado/arruinado, malhas alternativas, fragmentos, suporte
estrutural, propagação de fogo, loot e reparo.

Destruição de um baú deve liberar ou destruir seu conteúdo conforme
regra explícita, uma única vez. Atualizar colisão, navegação, rotinas de
NPCs e objetivos de eventos.

Para cataclismos continentais, registrar danos e alterações por região;
materializar ruínas e fragmentos próximos ao jogador. Não criar milhões
de corpos rígidos simultâneos.

# 08 Criador visual de recursos

O usuário deve conseguir produzir uma biblioteca visual coerente sem
sair do editor para cada detalhe.

## Modelos e aparência

Primitivas, combinação de peças, malhas importadas, escala, rotação,
espelhamento, encaixes e materiais. Oferecer modelos base de armas,
armaduras, móveis, criaturas e recursos.

Direção low poly ajustável: faces planas ou suavizadas, bordas
arredondadas, proporções estilizadas ou mais humanas, paleta e densidade
de detalhes consistentes. Não confundir suavização visual com aumento
obrigatório da geometria.

Materiais com cor, textura, rugosidade, metalicidade, emissão,
transparência e variantes. Usar o estúdio VFX existente para
encantamentos, rastros, auras e impactos.

## Animações e prévias

Prévia 3D com rotação, zoom, fundos e iluminação diferentes; comparar
tamanho com personagem de referência. Gerar ícone a partir do modelo,
editar enquadramento e permitir imagem personalizada.

Configurar pontos de empunhadura, bainha, assento, carga, origem de
projéteis, olhos, boca e efeitos. Mostrar colisões e pontos de encaixe
em sobreposição.

Animar objetos com estados, curvas, keyframes e eventos; usar esqueletos
e animações compatíveis para equipamentos e animais. Validar escalas,
materiais e vínculos.

## Qualidade e produção

Permitir copiar propriedades entre recursos, criar variantes em lote,
compartilhar materiais, gerar níveis de detalhe quando suportado e
visualizar custo estimado. Evitar tornar importação externa obrigatória
para itens simples.

# 09 Criador de animais e espécies

Animais são entidades componíveis que podem ser selvagens, domésticas,
hostis, úteis, montáveis, invocadas ou chefes. Essas características não
devem ser mutuamente exclusivas.

## Identidade e corpo

Nome comum, espécie, variantes, sexo quando aplicável, idade, tamanho,
modelo, esqueleto, colisor, massa, pontos de interação, sons, animações
e aparência por estágio de crescimento.

Tipos iniciais: quadrúpedes, bípedes, aves, aquáticos, rastejantes,
insetos, criaturas voadoras e anatomias fantásticas. Permitir modelos
customizados com pontos funcionais configuráveis.

## Atributos e necessidades

Vida, força, resistência, velocidade, aceleração, stamina, mana,
percepção, peso transportável, temperatura tolerada, fome, sede,
descanso, medo, agressividade, sociabilidade e atributos personalizados.

Dieta herbívora, carnívora, onívora ou personalizada; preferências e
recursos aceitos. Animais podem buscar alimento, água, abrigo,
parceiros, ninho, território ou proteção.

## Locomoção e ações

Caminhar, correr, saltar, nadar, mergulhar, voar, planar, escalar,
escavar e teletransportar quando o sistema suportar. Configurar altura,
profundidade, velocidade e transições entre modos.

Ações: morder, chutar, agarrar, investir, cuspir, rugir, usar magia,
defender, fugir, coletar, transportar, pastar e interagir com objetos.
Usar módulos de combate e efeitos comuns.

O editor deve testar obstáculos, água, rampas, voo, colisões e animações
antes de liberar uma espécie.

# 10 Comportamento e ecologia

A fauna deve fazer parte do mundo, não ser apenas inimigos que aparecem
aleatoriamente.

## IA visual e percepção

Configurar prioridades e condições: sobrevivência, caça, fuga, descanso,
alimentação, defesa territorial, proteção de filhotes, exploração,
patrulha e resposta a dono.

Percepção por visão, audição, distância, cheiro abstrato e eventos;
memória de ameaça e localização de recursos; mudança de comportamento
conforme fome, ferimento, clima e presença de predadores.

Permitir grupos: manada, bando, alcateia, colônia, solitário e líder com
seguidores. Evitar que todos os animais reajam de forma idêntica no
mesmo quadro.

## População e reprodução

Habitat por bioma, clima, altitude, água, horário, estação e capacidade
regional. Configurar geração inicial, migração, reprodução, gestação ou
incubação, crescimento, ninhada, mortalidade e limites de população.

Filhotes herdam características configuráveis; mutações e variantes
raras são opcionais. Registrar relações, grupos e identidade dos animais
relevantes.

Predadores procuram presas compatíveis; presas evitam ameaças. Simular
oferta de recursos e população distante de forma agregada para evitar
extinções ou explosões populacionais acidentais.

## Produção animal

Recursos renováveis: ovos, leite, lã, penas, mel, essências ou outros
materiais ficcionais; definir frequência, condição de saúde, alimentação
e método de coleta. Animais também podem trabalhar, carregar, guardar e
seguir rotinas de manejo.

Integrar cercas, currais, estábulos, ninhos, bebedouros e comedouros aos
objetos interativos e ao editor de mundo.

# 11 Domesticação, companheiros e montarias

Quero poder domesticar um animal selvagem, criar laços, treiná-lo e
utilizá-lo de diversas maneiras, sem tornar todo processo obrigatório
para espécies simples.

## Domesticação e vínculo

Configurar se é domesticável, condições, alimento preferido, afinidade,
confiança, medo, paciência, tempo, requisitos e falhas. Alternativas:
adoção, criação desde filhote, resgate, compra, vínculo mágico ou
evento.

Estados: selvagem, habituado, confiável, domesticado, companheiro e
perdido. Não confundir domesticação individual com comportamento natural
de toda a espécie.

Ordens: seguir, esperar, voltar, defender, atacar, buscar, guardar área,
transportar, pastar, fugir e retornar ao abrigo. Definir alcance de
comando, obediência e prioridades de sobrevivência.

## Montarias e veículos vivos

Assentos, passageiros, animação de montar/desmontar, equipamentos,
alforjes, capacidade de carga, velocidade, stamina, colisão, câmera e
controles.

Montaria terrestre, aquática, voadora ou híbrida; combate montado,
conjuração, armas, coleta, dano compartilhado e queda conforme regras.
Permitir controlar criatura diretamente ou comandá-la.

Testar desmontagem em local seguro, transições de água/terra/ar, mudança
de região, morte, perda de conexão e recuperação do controle. Não deixar
personagem preso dentro de geometria.

## Treino e progressão

Atributos por experiência, habilidades aprendidas, especializações,
Marcas hereditárias ou adquiridas, equipamentos de proteção, cura,
descanso e vínculo. Definir limites de companheiros por jogador, sem
impor restrição à criação de espécies.

Interface simples com retrato, estado, necessidades, equipamento, ordens
e indicação de localização conhecida.

# 12 Criaturas fantásticas e chefes

O mesmo editor deve suportar um coelho, um cavalo, um dragão e uma
entidade capaz de devastar um continente.

## Funções, Marcas e Esferas

Energia: criaturas de luz, sombras e plasma. Matéria: golems, elementais
e seres minerais. Vida: mutantes e regeneradores. Ancestralidade:
espíritos, mortos-vivos e seres invocados. Peculiaridade: criaturas com
Marcas singulares ou híbridas. Espaço: seres gravitacionais e
dimensionais. Tempo: ecos e criaturas temporais.

Vincular funções ativas e Marcas passivas ao mesmo catálogo universal.
Controlar origem, alvo, condição, recarga, custos, escalas e efeitos
visuais. Criaturas não precisam possuir uma Esfera obrigatoriamente.

## Editor de chefes

Fases por vida, tempo, evento ou condição; padrões de ataque, partes
vulneráveis, habilidades, invocações, mudança de forma, imunidades
temporárias, arenas, objetivos e recompensas.

Definir sinais visuais e sonoros para ataques importantes, comportamento
legível e oportunidade de reação quando desejada. Permitir inimigos de
poder extremo sem obrigar balanceamento convencional.

Integrar destruição de cenário, reações de NPCs, alterações de bioma e
eventos regionais/globais. Poderes grandes utilizam o mesmo mecanismo de
escala do editor de magia.

## Invocações e transformações

Entidades temporárias ou persistentes, dono, lealdade, duração,
manutenção, limite, comportamento, retorno e loot permitido. Evitar que
invocações gerem recursos infinitos por engano.

Transformações do jogador ou NPC devem preservar identidade, inventário
e referências, adaptar atributos, ações, colisões e câmera, e restaurar
estado conforme regra de término.

# 13 Integração, desempenho e validação

O objetivo não é criar três ilhas de funcionalidades. Um item, objeto ou
animal deve participar das mesmas regras do mundo.

## Contratos e persistência

Eventos comuns: item utilizado, equipado, quebrado, criado, coletado;
objeto ativado, destruído, reparado; criatura nascida, domesticada,
montada, ferida, derrotada. Definir origem, alvo, IDs e contexto para o
editor de eventos.

Conservar IDs, dono, inventário, estado, posição, vínculos, progressão,
danos e eventos relevantes. Migrar versões antigas, validar referências
removidas e oferecer fallback explícito.

NPCs compram, vendem, produzem, equipam, cuidam de animais e reagem a
objetos destruídos usando as ferramentas existentes.

## Escalabilidade

Simulação detalhada próxima, simplificada em distância intermediária e
agregada em regiões distantes. Definir orçamentos para IA, navegação,
física, VFX e criação de entidades; usar pooling e instanciamento quando
apropriado.

Não atualizar todas as necessidades a cada quadro. Distribuir consultas
e decisões no tempo, compartilhar recursos gráficos e usar navegação
local. Registrar consequências distantes sem depender de animação ou
física ativa.

## Testes e entrega

- Criar, editar, duplicar, salvar, fechar e reabrir cada tipo; conferir
  estado e referências.

- Validar inventário cheio, pilhas, troca de equipamento, consumo
  interrompido, baú destruído, loot único e Marca removida ao
  desequipar.

- Validar domesticação, reprodução, montaria, morte, mudança de região,
  transformação e retorno ao jogo salvo.

- Medir tempo de quadro, memória e entidades em testes representativos;
  comparar com o projeto atual. Entregar relatório de funcionalidades
  reais, dependências, limitações e testes executados.

# 14 Catálogo de exemplos: itens e objetos

Criar estes exemplos exclusivamente com o editor. Eles são propostas,
não itens obrigatórios da história. Usá-los para revelar lacunas na
arquitetura.

## Itens e equipamentos (20 exemplos)

01 Espada orbital: invoca lâminas que atacam inimigos próximos. 02
Machado de Ferramar: corta madeira e rompe armaduras. 03 Arco do Eco:
projéteis retornam ao dono. 04 Cajado vital: alterna cura e dano.

05 Escudo do Horizonte: reflete magias elegíveis. 06 Martelo tectônico:
gera impacto e dano estrutural. 07 Adaga ocular: teleporta ao alvo
visado válido. 08 Lança estelar: penetra múltiplos alvos.

09 Manto ancestral: revela espíritos. 10 Botas gravitacionais: alteram
queda. 11 Armadura do Dragão: concede Marca de força. 12 Anel
cronológico: reduz recarga sob condição.

13 Pão rústico: recupera fome. 14 Elixir da Lua: restaura mana gradual.
15 Néctar do Eco: percepção e saturação fictícia. 16 Antídoto verde:
remove venenos elegíveis.

17 Ovo cristalino: choca criatura. 18 Tomo do Vórtice: ensina função de
Espaço. 19 Chave mutável: abre fechaduras compatíveis. 20 Bolsa
dimensional: amplia armazenamento sob regras definidas.

## Objetos físicos (12 exemplos)

01 Baú trancado com loot. 02 Porta com chave e alavanca. 03 Cadeira
utilizável. 04 Cama que permite descanso. 05 Forja com receitas e
combustível. 06 Bebedouro que atende animais.

07 Cerca destrutível. 08 Torre com suporte estrutural. 09 Árvore que
cresce e pode ser cortada. 10 Cristal que alimenta portal. 11 Altar que
concede Marca por evento. 12 Estátua que desperta como criatura quando
ativada.

# 15 Catálogo de exemplos: criaturas

Cada criatura abaixo deve nascer de uma combinação de aparência,
atributos, comportamentos, funções, Marcas e habitat, sem código
dedicado à espécie.

## Fauna comum (12 exemplos)

01 Galinha: bando, ovos e fuga. 02 Vaca: pastagem, leite e reprodução.
03 Ovelha: lã e manada. 04 Cabra: escalada e leite. 05 Porco: busca
alimento e abrigo. 06 Cavalo: domesticação, carga e montaria.

07 Burro: carga resistente. 08 Cão: guarda e companheiro. 09 Gato: caça
pequenos animais. 10 Lobo: alcateia e caça. 11 Urso: território e
defesa. 12 Águia: voo e caça.

## Fauna fantástica (12 exemplos)

01 Grifo: montaria aérea. 02 Dracono: montaria resistente ao fogo. 03
Serpente das brumas: camuflagem e veneno fictício. 04 Golem de minério:
trabalho e combate.

05 Cervo luminoso: cura aliados próximos. 06 Corvo ancestral: revela
espíritos. 07 Lobo temporal: cria imagens residuais. 08 Peixe
dimensional: atravessa portais aquáticos.

09 Tartaruga colossal: plataforma de carga móvel. 10 Dragão de
tempestade: voo e relâmpagos. 11 Colosso do Vazio: atração gravitacional
e fases de chefe. 12 Devorador de Eras: suspende processos locais e
dispara evento de escala regional configurável.

## Critério definitivo

Quero criar uma criatura, equipá-la com uma sela fabricável,
domesticá-la usando alimento, atribuir uma Marca de voo, montar nela,
lançar uma magia e ver os NPCs reagirem à destruição causada, salvar e
reencontrar tudo depois.

Se qualquer passo exigir programação exclusiva, identifique o componente
universal ausente e implemente-o ou documente a dependência real.
Priorize uma fatia vertical funcional antes de expandir dezenas de
opções superficiais.

A simplicidade está na utilização; a profundidade está na combinação.

# 16 Criador de moedas e carteira

Quero uma economia simples para jogar e abrangente para editar. O padrão
é uma moeda universal, mas o criador pode acrescentar moedas regionais
ou especiais sem exigir que todo jogador lide com câmbio.

## Modo simples: uma moeda

- Nome, ícone, modelo 3D, descrição, valor inicial, limite opcional e
  forma de exibição. Exemplo provisório: Ouro.

- Carteira numérica, sem ocupar espaço no inventário por padrão. Exibir
  saldo no inventário, loja e recompensa; permitir ocultá-lo no HUD.

- Valores inteiros na menor unidade; se houver frações, usar unidades
  inteiras escalonadas para evitar erros de arredondamento. Não usar
  números de ponto flutuante para saldos.

- Ganhar por venda, trabalho, missões, saque e eventos; gastar em itens,
  serviços, reparos, montarias, construção e outros custos.

## Modo avançado: moedas personalizadas

Criar moedas de reino, fichas de arena, créditos de guilda, cristais e
moedas de evento. Definir aceitação, conversão opcional, arredondamento,
limites, transferibilidade e validade. Permitir uma moeda universal com
nomes ou ícones culturais sem criar saldos separados.

Ouro físico opcional: converter uma pilha de moedas em saldo ou retirar
saldo em um item, em uma única transação. Nunca contar o mesmo valor
simultaneamente na carteira e no inventário.

Regras de perda por morte, roubo no jogo, depósitos em cofre,
recompensas compartilhadas e moedas vinculadas ao personagem são
opcionais.

## Operações e controle

Disponibilizar receber, gastar, transferir, consultar saldo e converter
via eventos autorizados. Validar saldo, limites e destinatário; impedir
valores negativos, duplicação, repetição de recompensa e overflow.
Registrar origem, destino, valor e motivo em histórico de transações.

Teste: saldo inicial 100, recompensa 40, compra 30, venda 12; saldo
final 122. Cancelar compra ou falhar por falta de espaço deve preservar
todos os saldos e estoques.

# 17 Editor de lojas e comerciantes

Uma loja deve ser um componente que pode ser vinculado a NPC, banca,
prédio, baú comercial, caravana ou entidade personalizada. Criar uma
loja básica deve levar menos de dois minutos.

## Criação rápida

1\. Escolher tipo de loja. 2. Escolher comerciante e localização. 3.
Adicionar itens da biblioteca. 4. Definir preço e estoque. 5. Testar
compra e venda.

Modelos: ferreiro, armeiro, alfaiate, alquimista, taverna, mercado,
mercearia, estábulo, vendedor de animais, livreiro, joalheiro, mercador
arcano e vendedor ambulante. Todos editáveis.

## Propriedades da loja

- Nome, ícone, reino, facção, dono, localização, horário, moedas aceitas
  e condições de acesso.

- Estoque manual ou tabela por categorias, quantidade, qualidade,
  raridade, condição, preço individual, limite de compra e reposição por
  tempo ou evento.

- Compra de itens do jogador: categorias aceitas, multiplicador de
  revenda, orçamento opcional, itens proibidos, recompra e regras de
  negociação.

- Descontos por reputação, relações, profissão, Marca, missão,
  quantidade e eventos. Permitir vendedores de serviços e lojas que
  apenas compram ou vendem.

## Interface de comércio

Painel com saldo, itens da loja, itens do jogador, filtros, comparação
de equipamentos, quantidade, preço unitário e total. Botões comprar,
vender e confirmar; informar falta de saldo, espaço ou requisito. Não
exigir vários cliques em compras comuns.

Itens únicos e usados preservam instância, durabilidade e encantamentos
ao mudar de proprietário. Compra e venda alteram carteira e inventários
atomicamente. A oferta deve ser revalidada na confirmação se houver
mudança de estoque.

## Exemplo editável

Ferraria do reino: espada 80, escudo 60, reparo 10, recompra de minério
4 por unidade. Reposição diária de itens comuns; artefato único nunca
reaparece automaticamente. Loja fecha à noite e reabre se o dono ou um
substituto estiver disponível.

# 18 Economia dos reinos e circulação

O mundo pode oferecer uma economia viva sem virar um simulador
financeiro obrigatório. O padrão funciona com preços fixos; habilitar
oferta e demanda apenas onde interessar.

## Configurações por reino e cidade

- Moedas aceitas, taxa de comércio opcional, preço regional, produtos
  típicos, mercadorias importadas, bens proibidos, horários, facções e
  regras de acesso.

- Editor de perfis econômicos reutilizáveis: capital rica, vila
  agrícola, cidade mineradora, fronteira em guerra, porto, mercado
  arcano e assentamento isolado.

- Preço padrão: preço-base × fator regional × fator de oferta × fator de
  reputação. Todos os fatores iniciam em 1; arredondar uma vez, aplicar
  limites e apresentar valor final antes de confirmar. Preço manual pode
  ignorar fatores.

## Produção e distribuição opcional

Produtores entregam recursos, oficinas transformam insumos, caravanas
transportam mercadorias e lojas vendem. Usar receitas existentes e
inventários reais ou estoques agregados, conforme distância do jogador.

Permitir reposição instantânea configurada, fornecimento por evento, por
produção, ou por caravana. Não obrigar cadeias completas para uma loja
funcionar.

Eventos de guerra, seca, prosperidade, destruição ou reconstrução podem
alterar estoques, fechar lojas e modificar preços dentro de limites
definidos. Não aplicar multiplicadores cumulativos a cada atualização.

## Outras atividades comerciais

Contratos de entrega, encomendas, recompensas de caça, aluguel de
quarto, transporte, trabalho, feiras, trocas diretas, compra de terras e
construção. Criar como serviços e eventos reutilizáveis, sem sistemas
separados por atividade.

Banco, cofres, empréstimos e impostos são módulos opcionais desativados
por padrão. Se habilitados, definir regras fictícias, vencimentos,
custos, limites e consequências com clareza; nunca exigir isso para
jogar.

## Persistência e desempenho

Salvar estoque, preços efetivos quando necessário, saldo do comerciante,
relações e últimas reposições. Simular mercados distantes por intervalos
ou eventos, sem manter cada vendedor processando a cada quadro.

# 19 Serviços, integração e testes comerciais

Além de comprar objetos, o jogador deve conseguir contratar ações e
serviços por meio da mesma interface de comércio. Tudo deve ser
configurável no editor.

## Editor de serviços

- Definir nome, ícone, descrição, preço, moeda, requisitos, duração,
  disponibilidade, prestador e ação executada.

- Serviços iniciais: reparar, encantar, identificar relíquia, aprender
  função, adquirir Marca, curar, descansar, viajar, treinar montaria,
  contratar guarda, construir e transportar itens.

- Ação pode disparar um efeito, evento, receita ou tarefa de NPC.
  Serviços demorados têm estado de pedido, prazo, cancelamento, entrega
  e reembolso configuráveis.

- Exemplo: mestre arcano vende treinamento em uma função da Esfera do
  Espaço; verificar requisitos, conceder aprendizado uma única vez e
  cobrar somente quando a operação puder ser confirmada.

## Integração com o mundo

Editor de mundo coloca a loja ou banca; criador de NPC define vendedor,
rotina e relações; editor de itens fornece mercadorias; editor de magias
e Marcas fornece serviços; editor de eventos controla horários
especiais, destruição e recuperação.

Uma loja destruída perde acesso à interação e segue política
configurável de estoque e recuperação. Um vendedor morto pode ser
substituído conforme regra de sucessão. Evitar reaparecimento indevido
de itens únicos ou duplicação entre ruínas e novo estoque.

## Critérios de aceitação

- Criar moeda, loja, comerciante, estoque, serviço e região comercial
  sem código exclusivo. Comprar e vender com saldo e inventário
  corretos.

- Validar compra sem dinheiro, inventário cheio, estoque esgotado,
  desconto, horário fechado, reembolso e moeda não aceita.

- Salvar e recarregar após uma venda, uma reposição e uma destruição de
  loja; conferir estado idêntico e ausência de duplicações.

- Testar modo simples com preços fixos e moeda universal; depois ativar
  moedas especiais e oferta e demanda sem quebrar lojas anteriores.

- A interface deve esconder os módulos avançados quando desligados. O
  jogador não precisa aprender economia para comprar uma espada.
