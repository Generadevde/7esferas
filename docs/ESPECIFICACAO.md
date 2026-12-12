ESPECIFICAÇÃO CRIATIVA E TÉCNICA

NEW BEGINS

Quatro editores. Um mundo de possibilidades.

## Documento mestre para desenvolvimento com Claude

Mundo • Magias • Eventos • NPCs

Uma plataforma de criação de RPG 3D para inventar mundos, poderes,
personagens e acontecimentos sem programação exclusiva, com destruição
persistente e poderes de escala global.

**MUNDO \|** Terrenos, biomas, água, clima, arquitetura modular,
natureza e simulação.

MAGIAS \| As Sete Esferas, lógica modular, VFX, Marcas passivas e 200
exemplos.

**EVENTOS \|** Missões, acontecimentos, consequências, cronologia e
narrativa emergente.

**NPCs \|** Criador visual, comportamento, relações, combate, rotinas e
aprendizado.

## Mapa de leitura

Fundação e interface · **p. 2--3**

Editor de mundo · **p. 4--9**

Editor universal de magias · **p. 10--15**

Editor de eventos · **p. 16--18**

Editor e criador de NPCs · **p. 19--21**

Integração e provas · **p. 22--23**

Catálogo das Sete Esferas (200 poderes) · **p. 24--37**

Versão 2.0 • Complementos e referências visuais após o catálogo (p. 38
em diante).

# 01 \| Mandato e visão do produto

Diretriz para Claude • documento de implementação, não apenas
brainstorming

Desenvolva um conjunto integrado de editores para um RPG/sandbox 3D de
fantasia, com direção low poly ajustável, capaz de criar mundos,
poderes, acontecimentos e personagens sem escrever código para cada
conteúdo. O nome do projeto pode ser mantido conforme o repositório
atual. As Sete Esferas são a cosmologia de poderes descrita pelo
criador, não sete mundos físicos nem uma obrigação de que toda magia
combine sete elementos.

## Princípios inegociáveis

• Simplicidade: criar uma casa, um NPC, um evento ou uma magia básica em
poucos minutos. Mostrar primeiro somente as opções relevantes; avançado
sob demanda.

• Abrangência: ferramentas combináveis e extensíveis, em vez de listas
fechadas de conteúdos. Permitir inventar componentes e reutilizar
configurações.

• Beleza: resultados atraentes desde os padrões iniciais; iluminação,
materiais, animações, VFX, áudio e composição coerentes entre os
editores.

• Independência: fluxo autoral em português, offline sempre que viável,
sem IA obrigatória, sem programação manual para os conteúdos suportados.
IA opcional não pode ser requisito de execução.

• Verdade funcional: botão, aba, recurso salvo ou demonstração visual
não provam implementação. Validar comportamento real no jogo,
persistência, integração e desempenho.

## Quatro editores, um único projeto

• Mundo: terreno, biomas, água, clima, arquitetura modular, natureza,
interiores, navegação e regiões.

• Magias: composição de efeitos, lógica, aparência, áudio, interação,
progressão e as Sete Esferas.

• Eventos: acontecimentos locais e globais, missões, gatilhos,
condições, consequências e histórias emergentes.

• NPCs: aparência, corpo, atributos, equipamentos, rotinas, IA, facções,
relações, diálogos e poderes.

## Como o usuário deve trabalhar

Começar com projeto vazio ou existente, criar recursos em bibliotecas
comuns, colocar instâncias no mundo e testar imediatamente uma pequena
área. Um NPC pode aprender magia, ativar um evento, mudar uma região e
reagir às consequências. A mesma definição deve funcionar na prévia e no
jogo real.

Não presuma que as funcionalidades abaixo já existem. Inspecione a
arquitetura, identifique o que está pronto, parcial ou ausente,
reutilize o que funciona e mantenha compatibilidade. Este documento
descreve requisitos e exemplos propostos, não uma auditoria do código
atual.

# 02 \| Arquitetura, interface e fluxo compartilhado

## Experiência de edição

• Barra superior: novo, abrir, salvar, salvar como, testar,
desfazer/refazer, histórico, configurações e busca universal. Atalhos
remapeáveis e dicas contextuais.

• Biblioteca à esquerda: recursos com miniatura, pesquisa, tags, pastas,
filtros, favoritos, dependências e arrastar/soltar. Modelos iniciais
editáveis.

• Centro: viewport 3D, modos perspectiva/ortográfico/isométrico, câmera
livre, seleção simples/múltipla, gizmos de posição/rotação/escala,
grade, snap, isolamento e foco.

• Inspetor à direita: propriedades organizadas por intenção; números com
unidades, sliders, cores, curvas, referências, valores padrão e botão
restaurar. Painel inferior contextual (timeline, log, grafo ou
estatísticas).

• Modo rápido com cartões e assistentes; modo personalizado com módulos
e propriedades; modo avançado com grafos tipados e ferramentas
especializadas. Todos editam a mesma fonte de dados, sem perder ajustes
avançados ao alternar.

## Modelo de recursos

Definições versionadas e IDs estáveis para Mundo, Região, Bioma,
Material, Módulo, Estrutura, Entidade, NPC, Magia, VFX, Evento, Facção,
Item, Estado e Atributo. Separar definição, instância, estado de
execução e save. Referências por ID, não por caminhos frágeis; impedir
referências quebradas e oferecer reparo.

• Prefabs com variantes, herança controlada, cópia independente,
overrides explícitos e edição em lote. Mostrar quem usa um recurso antes
de excluí-lo.

• Registro de componentes, atributos, ações, eventos, condições e
conectores tipados. Novos módulos registrados tornam-se disponíveis nos
quatro editores.

• Barramento de eventos comum com payload tipado (origem, alvo, posição,
contexto, instante, ID de correlação). Ações despachadas por serviços
autorizados, sem execução arbitrária de código.

• Sistema de comandos reversíveis para edição, transações para ações
compostas, autosave atômico, recuperação de falha, migrações de schema e
backups. Importação/exportação com manifesto e dependências.

## Visual e acessibilidade

Estilo low poly ajustável: angular/facetado, arredondado com bevel,
estilizado equilibrado, semi-realista e blocado. Separar geometria,
material, textura e iluminação; permitir paletas compartilhadas, escala
consistente e orçamento de recursos. Interface em português, contraste,
navegação por teclado, intensidade de flashes e tremor reguláveis.

# 03 \| Mundo: estrutura territorial e terreno

## Hierarquia do mundo

• Projeto → mundos/dimensões → regiões → setores/chunks → camadas →
objetos/entidades. IDs persistentes, coordenadas locais/globais, origem
móvel se necessário, limites e conexões entre mapas.

• Criar mapas vazios, ilhas, continentes, arquipélagos, arenas, cidades,
cavernas, interiores e dimensões. Definir dimensões, unidade de medida,
seed, altitude mínima/máxima, pontos de entrada e regras de streaming.

• Visão macro com mapa topográfico, minimapa, marcadores, nomes,
fronteiras, estradas, densidade e mapas de calor. Selecionar regiões e
editar apenas o necessário.

## Escultura e edição de terreno

• Pincéis de elevar, abaixar, nivelar, suavizar, terracear, erodir,
ruído, achatamento, carimbo e desenho livre. Raio, intensidade, falloff,
máscara, simetria e pressão opcional.

• Importar/exportar heightmaps, gerar por seed, combinar camadas de
altura e editar sem destruir o original. Ferramentas de platôs, vales,
colinas, montanhas, ravinas, praias, cânions, penhascos e margens de
rios.

• Se o jogo exigir escavação, suportar terreno volumétrico/voxel por
setores ou solução equivalente; heightmap sozinho não cria túneis ou
saliências. Definir formato de bloco, tamanho, materiais por camada e
regras de suporte, desabamento e regeneração opcionais. Não substituir
terreno existente sem avaliar compatibilidade.

• Seleção por área, máscaras, recorte, copiar/colar, rotação,
preenchimento, carimbos reutilizáveis, edição de bordas e costura entre
chunks. Definir zonas intocáveis, estradas protegidas e locais
reservados.

## Geração procedural controlável

Gerar por regras de altitude, temperatura, umidade, inclinação,
distância de água e vizinhança. Prévia por região, seed fixa, regenerar
somente seleção, preservar alterações manuais, congelar resultado para
publicação. Misturar geração macro com edição manual local.

## Distribuição sem vazio artificial

Controlar densidade de pontos de interesse por área, distância
mínima/máxima entre encontros, caminhos conectados, transições naturais
e zonas de descanso. Validar acessibilidade e evitar cidades isoladas
por centenas de quilômetros vazios sem intenção autoral. Exibir
relatório de trechos sem conteúdo e rotas bloqueadas.

# 04 \| Mundo: biomas, materiais e texturas

## Editor de biomas

Cada bioma é um recurso independente: nome, ícone, faixa climática,
altitude, umidade, inclinação, solo, vegetação, fauna, água, clima,
iluminação, sons, recursos, perigos, NPCs e eventos possíveis. Criar
biomas reais ou fantásticos sem código.

• Floresta temperada, tropical, pinheiros, campos, savana, deserto,
tundra, neve, pântano, mangue, praia, montanha, vulcão, cavernas,
recifes, floresta de cogumelos, terras corrompidas, ilhas flutuantes,
zonas cristalinas, vazio cósmico e biomas personalizados.

• Máscaras de bioma por pincel, regras procedurais, zonas de transição
com largura e mistura graduais, sub-biomas e exclusões. Visualizar
fronteiras, temperaturas e habitats; pintar overrides sem alterar toda a
seed.

## Estúdio de chão e superfícies

• Camadas de grama, terra, barro, areia, pedra, neve, cascalho, lama,
musgo, cinzas, estradas, pavimento e materiais inventados. Pincel de
pintura com mistura, opacidade, falloff, ruído, altura e inclinação.

• Material com albedo/cor, normal opcional, rugosidade, metalicidade,
emissão, escala/rotação UV, tiling, variação por instância e triplanar
quando compatível. Importar texturas, gerar paletas e usar atlas;
materiais de cor sólida para low poly puro.

• Propriedades físicas independentes do visual: atrito, velocidade,
ruído de passos, pegadas, partículas, som, escorregamento, umidade,
dano, escavação e custo de navegação. Definir resistência, recursos e
transformação por clima ou magia.

• Pintar estradas, trilhas e rios via spline com largura, borda, perfil,
textura, suavização do terreno e pontes em cruzamentos. Marcas de
batalha, decalques e rastros com persistência configurável.

## Biblioteca natural

Árvores, arbustos, flores, capim, cipós, fungos, rochas, minérios,
cristais, troncos, folhas e detritos. Criador por composição de troncos,
galhos, copas e folhas, tamanhos, variantes, estações, crescimento,
sementes, colheita, recursos e resistência. Ferramenta scatter com
densidade, distância mínima, agrupamento, alinhamento ao solo e exclusão
de estradas/casas.

# 05 \| Mundo: água, atmosfera e passagem do tempo

## Água e fluidos

• Criar oceanos, lagos, lagoas, rios, córregos, cachoeiras, fontes,
poços, pântanos e água subterrânea. Desenhar margem, profundidade,
nível, leito e corrente com volumes/splines; ajustar largura e
velocidade ao longo do curso.

• Aparência: cor por profundidade, transparência, espuma, ondas,
reflexos, refração, rugosidade, cáusticas opcionais, margem molhada e
partículas. Materiais distintos para lava, ácido, névoa líquida e
fluidos mágicos.

• Comportamento: nado, mergulho, flutuação, corrente, afogamento,
temperatura, pesca, travessia, barcos e perigos. Usar volumes físicos e
regras de navegação; fluidos simulados apenas onde necessário, não
simular oceanos inteiros.

• Enchentes, seca, congelamento, evaporação ou alterações por
magia/evento como estados autorais ou simulações locais suportadas.
Definir prioridade de volumes e restauração. Validar fontes, margens e
conexões.

## Tempo, calendário e estações

Relógio de mundo com duração de dia ajustável, calendário, horas, dias,
semanas, meses, anos, estações e datas festivas. Suportar nascer/pôr do
sol, Lua, estrelas, fuso/localidade quando necessário, aceleração e
pausa. Separar tempo global, tempo de simulação, tempo real e relógios
locais (magias temporais).

• Estações modificam materiais, folhas, temperatura, cultivo, fauna,
roupas, eventos e comportamento. Transições interpoladas, configurações
por bioma e hemisfério opcional.

## Clima e atmosfera

• Céu, sol, lua, nuvens, vento, chuva, tempestade, neve, granizo,
neblina, poeira, ondas de calor, aurora, clima mágico. Probabilidade,
duração, intensidade, transição, direção e alcance.

• Clima global com overrides regionais; volumes climáticos e eventos de
mudança. Materiais molhados, neve acumulada, sons, iluminação,
visibilidade, efeitos físicos e impacto em NPCs.

• Luz ambiente, sombras, névoa por altura, exposição, correção de cor,
luzes locais, sondas/reflexos quando disponíveis. Presets
dia/noite/interior/caverna; prévia visual em horários e condições
diferentes.

• Áudio ambiental em zonas e volumes, transições suaves, sons de fauna,
vento, água, cidades e cavernas; música por contexto e prioridades.

# 06 \| Mundo: arquitetura modular e construções

## Oficina de módulos

Criar peças individuais por primitivas, modelos importados ou montagem
visual: fundações, pisos, paredes retas/curvas, cantos, portas, janelas,
arcos, pilares, vigas, escadas, rampas, telhados, beirais, varandas,
sacadas, pontes e suportes. Permitir mudar material, dimensões, pivô,
espessura, alinhamento, sockets e colisão.

• Snap por grade, ângulo, vértice ou socket; alinhamento automático a
chão e parede, espelhamento, duplicação, matriz linear/radial, encaixe e
corte onde suportado. Preview fantasma e indicação de colisão/encaixe
incompatível.

• Montar prefabs completos: casas, cabanas, tavernas, estábulos,
celeiros, oficinas, templos, mercados, castelos, masmorras, fortalezas,
ruínas, portais e estruturas flutuantes. Salvar variantes e trocar
paleta sem remodelar.

## Cercas, muralhas e torres

Ferramenta de desenho por linha/spline: escolher módulo de cerca/muro,
altura, espaçamento, postes, cantos, fundação, inclinação, portões,
ameias e torres de intervalo. Gerar trechos adaptados ao relevo,
evitando lacunas; permitir editar cada segmento. Oferecer madeira,
pedra, ferro, espinhos, barreiras mágicas e estilos personalizados.

• Torres circulares/quadradas, níveis, escadas internas, plataformas,
parapeitos, guaritas, pontos de vigia e armas/elementos interativos
opcionais. Muralhas conectadas com passagens e portões funcionais,
estados aberto/fechado/trancado/danificado.

## Interiores, mobília e funções

• Editor de cômodos, níveis e interiores: camas, mesas, cadeiras,
armários, baús, bancadas, fornos, lareiras, iluminação, prateleiras,
decoração, alçapões, elevadores e portas.

• Tags funcionais: dormir, comer, trabalhar, cozinhar, armazenar,
vender, fabricar, vigiar, treinar, rezar, reunir, fugir e descansar.
Definir pontos de interação, capacidade, acesso, dono e reservas para
NPCs.

• Ocultar teto/paredes em visão isométrica, volumes internos de
clima/áudio, oclusão, navegação e saídas de emergência. Conectar
interiores instanciados ou contínuos conforme arquitetura.

## Construção em jogo

Separar edição autoral de construção pelo jogador/NPC. Receitas, custos,
fases, integridade, reparo, dano, destruição, reconstrução e propriedade
configuráveis. Não exigir física estrutural completa para tudo: definir
regras opcionais e simplificadas de suporte.

# 07 \| Mundo: vida, obstáculos, povoamento e navegação

## Objetos, obstáculos e armadilhas

Rochas, troncos caídos, espinhos, valas, buracos, cercas, barricadas,
portões, pilares, pontes quebradas, escombros, gelo fino, areia
movediça, armadilhas de fantasia e zonas mágicas. Definir colisão,
escalada, salto, atravessabilidade, uso, destruição, resistência, som,
partículas, loot, dano, navegação e eventos. Colisão visual
independente, com volumes simples quando possível.

## Povoamento e pontos de interesse

• Pintar áreas de moradia, trabalho, comércio, agricultura, defesa,
religião, caça, coleta, descanso e circulação. Gerar vilas/cidades por
módulos e regras, lotes e caminhos; permitir ajustar cada edifício.

• Definir facções, proprietários, população, guardas, comerciantes,
criaturas, grupos e pontos de spawn com frequência, horários,
capacidade, condições, distância do jogador, respawn e persistência.

• Pontos de interesse: acampamentos, ruínas, recursos, chefes, dungeons,
arenas, santuários, portais, tesouros, encontros e áreas de missão.
Templates conectados a eventos e NPCs, com variações de seed.

## Natureza dinâmica

Fauna e flora por habitat, ciclo de vida opcional, crescimento,
colheita, regeneração, reprodução se suportada, migração, predação e
horários. Densidades e limites de população; objetos distantes podem ser
representados por dados agregados, sem simular todos a cada frame.

## Navegação e conectividade

• Gerar/reconstruir navegação por região e alterações locais; camadas
para caminhada, nado, voo, escalada e veículos quando presentes. Custos
por terreno, perigo, facção, horário e portas.

• Links especiais para saltos, escadas, portais e transporte; obstáculos
dinâmicos, rotas alternativas, corredores, filas e reservas de uso.
Validar alcance de portas, camas, saídas, comércios e pontos de evento.

• Ferramentas de inspeção: navmesh, caminhos, conexões, colisões,
densidade, iluminação, spawn, limites de chunk, recursos e dependências.
Testar um NPC percorrendo a rota sem iniciar o mundo inteiro.

# 08 \| Mundo: edição avançada, teste e desempenho

## Ferramentas de produtividade

Camadas (terreno, água, vegetação, estruturas, NPCs, eventos,
decoração), grupos, bloqueio, ocultação, edição em lote, seleção por
tag/material, pincéis de objetos, preenchimento, copiar regiões,
espelhamento, carimbos e presets. Exibir orçamento de instâncias e
materiais durante a edição.

## Dimensões, cavernas e regiões especiais

Editor de regiões com volumes, regras físicas, clima, música, acesso,
gravidade, relógio, limites e eventos. Conectar mundos com portais e
pontos de chegada; controlar retorno, carregamento, permissões e estados
persistentes. Gerar cavernas por volumes, corredores e salas, com
entrada, saídas, navegação, iluminação e obstáculos. Ilhas flutuantes
com suporte, rotas aéreas e limites próprios.

## Estado e persistência

Separar conteúdo base de alterações do jogador e de eventos. Salvar
deltas por chunk, entidades únicas, objetos destruídos, portas,
plantações, clima/relógio e alterações temporárias. Definir políticas:
permanente, duração, reset de região ou restauração por evento. Não
perder edição autoral ao carregar save antigo; versionar migrações.

## Performance

Streaming assíncrono de setores com orçamento e pré-carregamento,
LOD/HLOD, occlusion/frustum culling, instanciamento de
vegetação/módulos, atlas, pooling, navegação local, simulação por
distância e limites de luz/partículas. Evitar atualizações de todos os
NPCs e objetos a cada frame. Medir CPU, GPU, RAM, VRAM, draw calls,
tempo de frame e carregamento; escolher metas de acordo com hardware
real.

## Aceitação do editor de mundo

1\. Criar uma região com três biomas, montanha, rio com corrente, lago,
caverna e estrada; salvar e reabrir sem perder pintura e ajustes.

2\. Construir vila com casas, interiores, cercas, portões, muralhas e
torres por encaixe; NPCs caminham, abrem portas e usam camas/estações de
trabalho.

3\. Alterar clima, estação e hora; verificar água, luz, áudio, vegetação
e regras de gameplay na mesma área.

4\. Destruir uma ponte por evento, recalcular caminhos, restaurar ou
salvar a mudança e recarregar o mundo.

5\. Testar região isolada e comparar métricas de qualidade
baixa/média/alta, incluindo transição entre chunks.

# 09 \| Magias: as Sete Esferas

Cosmologia fornecida pelo criador na imagem de referência. Os exemplos e
regras de progressão abaixo são propostas, não alterações obrigatórias
do cânone.

## Domínios oficiais

• Energia: controla energias, luz, escuridão e manifestações
energéticas. Exemplos: feixes, auras, espadas de energia, absorção,
explosões e barreiras.

• Matéria: controla água, terra, pedra, fogo, gelo e outras substâncias.
Exemplos: muralhas, transformações materiais, projéteis, tempestades
elementais.

• Vida: controla mutação, venenos, cura, morte e processos vitais.
Exemplos: regeneração, evolução orgânica, toxinas, manipulação de
organismos.

• Ancestralidade: controle mental, alucinação, invocação de mortos-vivos
e de seres. Exemplos: espíritos, domínio da percepção, criaturas e
vínculos ancestrais.

• Peculiaridade: funções e marcas específicas, como a Marca do Dragão
que concede superforça; também permite funções de outras esferas com
alterações híbridas e diferenciadas. Não é uma esfera genérica sem
identidade: cada peculiaridade deve ter uma regra ou assinatura
singular.

• Espaço: teleporte, buracos negros, gravidade, dimensões, distâncias e
relações espaciais.

• Tempo: paralisar o tempo, criar cópias antigas de batalhas, avançar,
invocar guerreiros do futuro, desfazer ataques e criar ataques futuros.

## Regras de autoria e progressão

A esfera é um domínio de acesso, não um shader nem uma forma. Defina
separadamente esfera principal, permissões de módulos, afinidades,
afinidade híbrida opcional, raridade, mestre, requisitos, evolução,
custo e limitações. O editor autoral pode usar todos os módulos; as
regras de aprendizado do jogador/NPC são configuráveis e independentes.

• Permitir que personagens aprendam, descubram, treinem, criem ou
recebam magias conforme as regras do jogo; não impor árvore fixa de
talentos. Marcas podem ser permanentes, despertadas ou evolutivas.

• Tratar sobreposições conscientemente: espada de energia pertence à
Energia; espada de gelo à Matéria; espada temporal ao Tempo. A aparência
não determina o domínio; a função central sim. Híbridos exigem
autorização explícita.

• As esferas não precisam ter a mesma quantidade de poderes, força ou
raridade. Usar catálogo de 200 exemplos como testes de capacidade, não
como lista fechada nem balanceamento definitivo.

# 10 \| Magias: criação modular e comportamento

## Fluxo de autoria

Modo rápido: escolher função, forma, movimento, alvo e aparência; criar
magia utilizável imediatamente. Modo personalizado: módulos, cartões,
propriedades e fases. Modo avançado: grafo tipado, subgrafos, variáveis
e lógica. Todos compartilham dados. Viewport 3D, biblioteca, inspetor,
timeline e arena.

## Componentes universais

• Identidade, esfera, tags, ícone, descrição, custo, recarga, cargas,
requisitos, progressão, alcance, duração, interrupção, propriedade,
origem, alvos, formas, movimento, colisão, efeitos, gatilhos, condições,
fases, VFX, SFX e animações.

• Ativação: pressionar/segurar/soltar, carregar, canalizar, alternar,
passiva, ao receber/causar dano, matar, morrer, entrar em região,
atingir limiar, equipar, usar item, outra magia ou evento personalizado.

• Origem: mão, olho, boca, cabeça, peito, corpo, arma, socket, cursor,
alvo, chão, céu, posição fixa/aleatória, entidade e múltiplos pontos.
Orientar por câmera, mira, personagem, alvo, normal do solo ou eixo
customizado.

• Formas: esfera, cubo, cilindro, cone, disco, anel, cápsula, parede,
cúpula, espiral, vórtice, raio, onda, pilar, corrente, espada, lança,
cristal, tentáculo, aura, portal, campo, nuvem, fragmentos e malhas
próprias. Composição por primitivas/modelos/curvas; escala, espessura,
rotação, crescimento, deformação, quantidade e distribuição. Colisão
independente.

• Movimento: reto, arco, parábola, senoidal, espiral, órbita,
perseguição, aleatório, instantâneo, por etapas, retorno, ricochete,
rasteiro, queda, expansão, contração, fixo, vinculado, seguindo terreno
ou spline desenhada. Velocidade, aceleração, gravidade, alcance,
dispersão, precisão, penetração, giro e retargeting.

• Seleção: próprio, aliado, inimigo, neutro, criaturas, objetos,
estruturas, terreno, projéteis, magias, regiões, facções e tags. Mais
perto/longe, menor/maior atributo, aleatório, manual, raio, linha, cone,
visibilidade, marca e filtros. Ordenar, limitar, excluir e evitar
acertos repetidos.

## Fases e regras

Preparação, carga, materialização, disparo, deslocamento, impacto,
explosão, residual e dissipação. Fases simultâneas, em sequência,
condicionais, repetitivas ou interrompíveis; cada uma tem lógica e
audiovisual próprios. Permitir múltiplos emissores e instâncias com
parâmetros individuais.

# 11 \| Magias: biblioteca de efeitos e contratos

## Operações fundamentais

• Vital: dano, cura, regeneração, dreno, vida máxima, invulnerabilidade,
reviver, compartilhar/transferir dano e converter dano em cura;
respeitar regras de morte do jogo.

• Físico: empurrar, puxar, lançar, derrubar, levantar, aplicar força,
imobilizar, alterar massa/gravidade/velocidade/colisão, atrair, repelir,
destruir estruturas compatíveis.

• Estados: queimadura, gelo, veneno, paralisia, silêncio, atordoamento,
cegueira, fraqueza, fortalecimento, maldição, bênção, marca,
invisibilidade e intangibilidade. Criar estados próprios com stacks,
prioridade, duração, remoção e imunidade.

• Temporal: relógios locais, congelar/acelerar/desacelerar entidades,
regiões, projéteis e efeitos; gravar/restaurar estados, atrasar, agendar
e repetir acontecimentos; replay e ecos de batalha. Selecionar
categorias imunes, incluindo lançador, câmera e VFX.

• Espacial: teleporte, troca, portal, conexão entre regiões/mundos,
reposição, escala, orientação, vínculo espacial, deslocamento e regiões
com regras especiais.

• Mental: percepção, confusão, medo, provocação, controle, hostilidade,
facção temporária, objetivos, prioridades de IA, supressão de ações e
alucinação com visibilidade por observador.

• Invocação: criaturas, clones, armas, objetos, estruturas, projéteis,
entidades temporárias e outras magias; transformação por template.
Definir dono, lealdade, comportamento, atributos, slots, duração e
limpeza.

• Atributos: leitura e escrita de propriedades registradas; somar,
subtrair, multiplicar, dividir, limitar, substituir, interpolar,
porcentagens e fórmulas tipadas; modificadores temporários ou
permanentes.

• Sobre poderes: copiar, bloquear, roubar, conceder, refletir, absorver,
alterar custo/alcance/recarga, cancelar, converter e fundir segundo
contratos. Evitar duplicação de recompensas e recursão.

• Ambiente: alterar clima, luz, névoa, vento, temperatura, terreno
suportado, gravidade local, zonas perigosas ou de proteção; definir
duração e restauração.

## Dependências reais

Registrar capacidades do runtime e mostrar o que está suportado,
indisponível ou precisa de adaptação. Alterar terreno exige API de
edição em execução; controle mental exige API de IA; ressurreição exige
política de morte; viagem dimensional exige streaming e retorno seguro.
Não mascarar ausência de implementação com animação.

# 12 \| Magias: lógica, tempo e interações

## Gatilhos e condições

Ao ativar, entrar/sair de fase ou área, colidir, atingir
entidade/terreno/magia, receber/causar dano, derrotar, após atraso, a
cada intervalo, alcançar distância/valor, destruir, cancelar ou receber
evento. Condições de vida, mana, distância, atributos, estado, facção,
resistência, hora, clima, ambiente, probabilidade, contagem e variáveis.
E/OU/NÃO, comparações e grupos.

• Grafo visual com eventos, ações, dados, fórmulas, seleção,
transformação, ramificação, repetição limitada, sequência, paralelo,
temporizador, probabilidade, VFX/SFX, invocação e subgrafo. Tipos
claros, contexto de origem/alvo, valores locais/por
instância/persistentes e comentários.

• Encadeamento com payload, cancelamento, tratamento de falha, timeout,
prioridades, número máximo de execuções, profundidade, cooldown de
gatilho e orçamento por instância. Referências a entidades precisam
sobreviver a despawn com fallback.

## Tempo e espaço sem quebrar a simulação

• Tempo local: relógio por entidade/sistema, preservar velocidades e
timers ao congelar; ordem explícita entre física, IA, dano, animação e
partículas. Campos sobrepostos resolvem prioridade e combinação;
descongelar sem duplicar efeitos.

• Registro temporal: snapshots limitados a entidades e atributos
selecionados, intervalo e janela configuráveis; log de ações para ecos.
Escolher política para inventário, morte, loot, recargas e objetos
criados depois do snapshot. Não voltar recompensas ou eventos globais
automaticamente. Ecos não são viagem temporal literal; guerreiros
futuros são entidades autorais simuladas, não previsão do futuro real do
jogo.

• Ataques futuros: agendar comando com instante de disparo, posição/alvo
capturado ou atualizado, cancelamento e política se alvo desaparecer.
Desfazer ataque por histórico e compensação, sem reverter
indiscriminadamente outros acontecimentos.

• Teleporte: validação de superfície, ocupação, alcance, linha de visão
opcional, retorno seguro e carregamento da região. Portais com ID de
par, filtro, cooldown e prevenção de loop. Gravidade por volume/vetor,
limites de força e interação física. Buraco negro usa atração, órbita,
dano e remoção configuráveis; não precisa de relatividade física real.

## Interações

Barreira, absorção, fusão, reflexão, conversão, suspensão, atração e
reação entre poderes via regras editáveis. Definir ordem, dono após
reflexão, imunidades, conflito entre estados, consumo e limite de
reações; registrar razão do resultado.

# 13 \| Magias: estúdio de VFX e materiais

## Beleza por composição

Não aceitar apenas uma esfera colorida com partículas genéricas. Cada
preset deve ter silhueta, núcleo, borda, contraste, movimento,
antecipação, impacto e dissipação coerentes. Aparência independente de
dano. Criar efeitos delicados, sombrios, cósmicos, naturais e grandiosos
em low poly.

• Camadas: núcleo, superfície, aura, partículas internas/externas,
rastro, fragmentos, faíscas, fumaça, ondas, círculos, runas, distorção,
luz e elementos orbitais. Duplicar, ordenar, mascarar, sincronizar,
controlar visibilidade e qualidade.

• Partículas: emissão contínua/explosiva/pulsada/sequencial/evento;
taxa, forma, direção, dispersão, velocidade, aceleração, gravidade,
turbulência, rotação, escala, vida, gradiente, alfa, emissão,
textura/malha, colisão, órbita, curva e dissipação. Curvas durante a
vida; simulação GPU quando disponível, fallback e limites.

• Materiais: cor, gradiente, emissão, transparência, dissolve, Fresnel,
ruído animado, UV em movimento, bordas, refração, distorção, pulsação,
interferência, ondulação, máscaras, animação de superfície. Presets
plasma, fogo, gelo, lava, cristal, sombra, vazio, energia
cósmica/espiritual/temporal, metal e eletricidade, sem shader manual
obrigatório.

• Rastros e feixes: trilhas de projéteis e armas, raios ramificados,
feixes contínuos/pulsados, arcos, correntes, tentáculos, linhas e
vínculos entre entidades. Espessura, comprimento, curva, irregularidade,
intensidade, textura e fade.

• Impacto: clarão, onda de choque, expansão, fragmentos, poeira, fumaça,
decalque, anéis, luz, distorção, hitstop, câmera e som em camadas. O
hitstop visual não deve alterar relógio global inadvertidamente.

• Cinematografia: brilho, vinheta, desfoque, aberração, refração,
saturação, escurecimento, imagens residuais, FOV e tremor. Limites de
flash, alternativa sem estrobos e controle de intensidade; recursos
opcionais conforme renderizador.

• Círculos mágicos: anéis, símbolos, runas, texto, polígonos, linhas e
espirais; rotação/escala/brilho animados, posicionamento em chão, ar,
corpo ou entidade.

# 14 \| Magias: timeline, áudio, animação e testes

## Composição no tempo

Timeline com pistas, keyframes, curvas, interpolação, scrubbing,
reprodução, pausa, loop, avanço por quadro e marcador de evento. Animar
emissão, cor, tamanho, posição, rotação, luz, áudio, movimento e
propriedades expostas. A timeline visual coopera com fases e eventos sem
exigir duração fixa; simulação de preview deve reiniciar de forma
consistente.

## Áudio e animação

• Sons de preparação, carga, ativação, voo, impacto, explosão, ambiente
e dissipação. Volume, pitch, variação, áudio espacial, distância, loop,
filtros, fade e importação; limite de vozes simultâneas.

• Vincular a animações de conjuração, apontar, golpear, canalizar,
invocar, salto, voo, transformação e armas; eventos de animação e
sockets. Definir movimento permitido, interrupção, recuperação,
cancelamento e fallback sem animação.

## Balanceamento e biblioteca

Custos mana/vida/stamina/energia/itens/recursos próprios, recarga,
cargas, duração, conjuração, alcance, requisitos de equipamento/atributo
e limites de invocação. Permitir custo zero. Exibir dano total, DPS,
cura, consumo, alcance e quantidade de alvos em cenário controlado.
Salvar formas, materiais, partículas, áudio, animações, trajetórias,
efeitos, elementos, condições, subgrafos, fases e magias como recursos
independentes ou compartilhados.

## Arena integrada

Bonecos, inimigos móveis, aliados, grupos, objetos físicos, estruturas,
terreno, obstáculos, magias concorrentes e entidades próprias. Vida/mana
infinitas e recarga rápida apenas para testes. Pausa, slow motion, passo
a passo, reset, replay, logs, inspeção de variáveis, colisão, área,
alvo, trajetória e comparação de versões.

## Qualidade e capacidade

Presets completos editáveis: fogo, gelo, raio em cadeia, lâmina de
energia, portal, buraco negro, campo temporal, auras, meteoro, barreira,
corte espacial, gravidade, invocação e desintegração. Pooling,
instanciamento, LOD, consultas espaciais, redução à distância,
compartilhamento de materiais e níveis
econômico/baixo/médio/alto/ultra/custom. Medir custo real; preservar
gameplay quando reduzir VFX. Validar os 200 exemplos do catálogo por
composição, sem código exclusivo por feitiço.

# 15 \| Eventos: arquitetura e autoria

## Visão

Um evento é uma regra que observa o mundo, avalia condições e produz
consequências. Deve servir para uma porta que abre ao se aproximar, um
ataque a uma aldeia, uma história ramificada, uma guerra, uma invasão
dimensional ou um evento que modifica o mundo ao longo de dias.

## Criação simples

Assistente: Quando? Onde? Com quem? Sob quais condições? O que acontece?
O que muda depois? Exibir resumo legível em português, testar com botão
de simulação e permitir expandir para grafo avançado.

## Tipos e gatilhos

• Manual, automático, local, regional, global, aleatório ponderado,
agendado, recorrente, por missão, por NPC, por combate, por clima, por
calendário e por estado do mundo.

• Entrar/sair de área, interagir, coletar, construir, destruir, equipar,
aprender magia, atacar, receber dano, morte, nascimento quando
suportado, mudança de facção, diálogo, descoberta, horário, estação,
chuva, atributo, contagem, outra ação ou evento personalizado.

• Escopo e duração: uma vez por save, por personagem, por região, por
visita, por intervalo ou repetição limitada. Definir prioridade,
cooldown, elegibilidade, probabilidade, seed e exclusão mútua.

## Condições e ações

Condições com E/OU/NÃO, comparações, tags, grupos, variáveis
locais/globais, contadores, atributos, inventário, reputação,
propriedade, região, relógio, estado de missão e presença de entidade.
Ações: spawn/despawn, mover, mudar clima/tempo, criar diálogo, iniciar
combate, conceder/remover itens/poderes, alterar facção, trocar estado
de porta, mudar terreno, construir/destruir prefab, criar missão, tocar
áudio/VFX, alterar objetivo de NPC, acionar outra regra ou agendar
consequência.

## Grafos e cronologia

Nós de sequência, paralelo, condição, escolha, probabilidade, espera,
repetição limitada, subevento, diálogo, ação, término, falha e
cancelamento. Timeline para cenas, ondas e acontecimentos planejados.
Persistir progresso de eventos longos; tratar falhas, interrupção,
retry, rollback apenas de operações reversíveis, timeout e ausência de
alvo.

# 16 \| Eventos: histórias, missões e mundo vivo

## Diretor de acontecimentos

• Tabelas de encontros por região, nível, facção, hora, estação, clima,
perigo e histórico. Pesos, limites, intervalo mínimo, elegibilidade e
orçamento; evitar repetição e sobreposição incompatível.

• Eventos emergentes a partir de necessidades e relações: escassez,
pedido de ajuda, disputa de território, migração, comércio, ameaça,
resgate e construção. Usar eventos de sistemas reais, não narrativas
inventadas desconectadas da simulação.

• Editor de zonas com volumes e gatilhos, grupos de spawn, caminhos,
objetivos e pontos de fuga. Preview de área e mapa de dependências.

## Missões e diálogos

Objetivos de alcançar, coletar, entregar, proteger, sobreviver,
derrotar, investigar, conversar, construir, usar magia e cumprir
condição personalizada. Etapas opcionais/paralelas, falha, prazo,
recompensas, consequências, pistas, diário, marcadores e resolução
alternativa. Diálogo em árvore com escolhas, condições, reputação,
memória, idioma e eventos de saída.

## Cenas e eventos especiais

Câmeras, animações, entradas/saídas, áudio, VFX, texto, controle de
jogador temporário com retorno garantido, skip seguro, checkpoints.
Combinar gameplay com cenas sem travar simulação indevidamente. Editor
de ondas para invasões, hordas, defesa e chefes: composição, posição,
intervalo, objetivo, escalada, vitória, derrota e retirada.

## Exemplos de integração

• Vila sitiada: aviso de vigia → fechamento de portões → ondas de
inimigos → NPCs fogem/defendem → vitória ou derrota → reconstrução e
reputação. Persistir sobreviventes e danos.

• Eclipse ancestral: calendário + condição regional → céu muda →
espíritos aparecem → diálogos/ritual → recompensa ou consequências.
Restaurar ambiente ao terminar.

• Ponte destruída: dano estrutural → bloquear navegação → alterar
comércio → missão de reparo → reconstruir e liberar rota. Não duplicar
missão após recarregar.

• Duelo temporal: entrar em arena → NPC ativa magia de Tempo → ecos
reaparecem → derrota/vitória → retornar relógios, controles e estados
temporários.

# 17 \| Eventos: depuração, segurança e aceitação

## Ferramentas de teste

Simular gatilho, escolher estado inicial, forçar condição, injetar
evento tipado, alterar hora/clima, avançar tempo, executar um passo,
pausar, resetar, ver grafo ativo e inspecionar variáveis. Mostrar log
com instante, regra, entidade, ação, motivo de sucesso/falha e ID de
correlação. Exportar relatório de testes.

## Consistência e limites

• Fila de execução com ordenação estável, prioridade, orçamento por
frame e limite de profundidade. Não disparar evento recursivo sem
limite; distinguir eventos emitidos pelo teste dos reais.

• Idempotência para recompensas, spawn único, mortes e conclusão de
missão. Guardar IDs processados e checkpoints quando necessário. Evitar
duplicação ao carregar save ou entrar novamente em região.

• Locks/reservas para recursos e NPCs compartilhados, políticas de
concorrência, resolução de conflitos entre eventos e restauro de
alterações temporárias. Eventos globais podem trabalhar com dados
agregados de regiões não carregadas; instanciar efeitos visuais só
quando necessário.

• Validar referência ausente, condição impossível, ciclo sem
espera/limite, fase inacessível, recompensa duplicada, entidade
inexistente e missão sem encerramento. Diferenciar erro impeditivo de
aviso.

## Aceitação

1\. Criar cinco eventos simples no assistente sem grafo; salvar, testar
e reutilizar em outra região.

2\. Construir uma missão com duas resoluções e falha, diálogo,
recompensa única e consequência persistente.

3\. Criar uma invasão em ondas com NPCs defensores, portões e magias;
salvar no meio, recarregar e continuar sem duplicar unidades.

4\. Agendar evento climático, executar com mundo distante e verificar
estado quando jogador entra na região.

5\. Disparar duas regras concorrentes que alteram a mesma porta/tempo e
verificar a resolução e o log.

# 18 \| NPCs: criação, corpo e identidade

## Criador visual

• NPCs humanos, humanoides, criaturas, animais, monstros, espíritos e
entidades personalizadas. Raça/espécie, idade aparente, altura,
proporções, rosto, pele, olhos, cabelo, barba, chifres, asas, caudas,
membros e acessórios, conforme modelos e rigs disponíveis.

• Presets low poly angular, arredondado, equilibrado, semi-realista e
blocado. Criador modular por peças, primitivas e modelos importados,
paletas e materiais. Preview de frente/lado/costas, iluminação, escala,
poses, animações e equipamentos.

• Esqueleto, sockets, colisores, hitboxes, volumes de interação,
locomoção, animações e retargeting compatível. Validar rig, ossos
faltantes, clipping, escala, colisão e desempenho. Não prometer que
qualquer malha importada se anima automaticamente.

• Editor de roupas e armaduras por slots, camadas, variantes, cores,
acessórios e visual por estado. Separar aparência, inventário, atributos
e proteção. Suportar troca de modelo por transformação.

## Identidade e dados

Nome, título, descrição, história, espécie, facção, profissão,
residência, idioma, voz, personalidade, valores, objetivos, medos,
crenças autorais e relações. Definir NPC único ou template populacional,
geração de variantes e distribuição de nomes sem duplicar IDs.

## Atributos e recursos

Vida, mana, stamina, força, agilidade, resistência, inteligência,
percepção, velocidade, defesa, precisão, regeneração, tamanho e
atributos personalizados. Fórmulas, curvas por nível, limites,
resistências, fraquezas e estados. Inventário, equipamentos, slots,
loot, dinheiro, crafting, comércio e recursos. Separar valores base,
modificadores e valores atuais.

## Criador de espécies

Características físicas, locomoção (andar, correr, nadar, voar,
escalar), habitats, alimentação, necessidades, ciclo de vida opcional,
reprodução quando suportada, resistência, comportamentos e afinidade com
esferas. Templates de criatura com variações e componentes; permitir NPC
sem necessidades humanas.

# 19 \| NPCs: inteligência, rotina e relações

## IA por camadas

• Percepção: visão, audição, alcance, campo visual, oclusão, memória de
última posição, detecção de perigo, aliados, objetos, comida e locais.
Frequência de consulta variável por distância/importância.

• Decisão simples por prioridades/utility: selecionar objetivo conforme
necessidade, risco, personalidade, profissão e contexto; máquina de
estados ou árvore de comportamento visual no avançado. Não obrigar
usuário a entender algoritmos.

• Ações reutilizáveis: andar até, seguir, patrulhar, fugir, perseguir,
investigar, atacar, defender, usar magia, conversar, trabalhar, coletar,
fabricar, comprar, vender, dormir, comer, abrir porta, reservar objeto,
chamar ajuda e cumprir missão. Cada ação tem pré-condição, sucesso,
falha, timeout, cancelamento e fallback.

• Rotinas diárias com horários flexíveis, prioridade, local, duração,
dias, clima e interrupções. Emergências superam rotina conforme regra.
Retomar atividade ou escolher nova após combate.

## Necessidades e memória

Necessidades configuráveis (fome, sede, sono, segurança, social, lazer,
conforto, recursos); taxas, limiares e ações satisfatórias.
Personalidade afeta decisões sem criar comportamentos aleatórios
incoerentes. Memória episódica limitada, fatos, testemunhas, confiança,
reputação, amizades, rivalidades, família e vínculos. Decaimento e
capacidade configuráveis.

## Facções, sociedade e economia

Criar facções, cargos, hierarquia, territórios, alianças, hostilidade,
leis, reputação, objetivos, ordens, grupos e comunicação. Profissões com
tarefas, ferramentas, horários, locais, insumos, produtos e comércio.
Usar economia real do jogo se existir; não criar dinheiro ou itens
duplicados por simulação distante. Reservar camas, bancadas, estoques e
destinos.

## Diálogo e narrativa

Árvores de diálogo em português, condições, escolhas, variáveis,
memória, eventos e missões. Boatos com origem, transmissão e confiança;
falas reativas a estado do mundo. IA generativa opcional apenas como
extensão, nunca requisito para NPC agir, conversar ou existir offline.

# 20 \| NPCs: combate, magia, persistência e testes

## Combate e domínio das esferas

• Configurar estilos corpo a corpo, distância, defesa, esquiva,
bloqueio, suporte, invocação e fuga. Distância ideal, prioridade de
alvo, posicionamento, ameaça, reação, combos, recarga, stamina e custo
de poderes.

• Vincular magias por ID, esfera, acesso e aprendizado. IA avalia
alcance, linha de visão, área de aliados, custo, risco, estado do alvo e
recarga; escolher ação com fallback. Suportar conjuração em mãos, olhos,
arma ou corpo. Configurar resistência, imunidade, interrupção, fraquezas
e fases de chefes.

• NPCs invocados compartilham contratos de dono, facção, duração e
cleanup; clones não duplicam inventário ou recompensas por padrão.
Marcas e transformações modificam componentes e retornam ao estado
correto quando expiradas.

## Vida em larga escala

Spawn/despawn, grupos, horários, capacidade, respawn, entidades únicas,
migração e morte. Separar simulação detalhada próxima, simplificada
intermediária e agregada distante. Manter fatos importantes de NPCs
únicos sem manter todos os corpos ativos. Persistir identidade, posição
lógica, inventário, relações, objetivos, progresso de eventos e estados
relevantes. NPC descarregado não deve congelar missão sem política
explícita.

## Testes e diagnósticos

Preview de corpo/rig, animação, combate, diálogo, rotina acelerada,
navegação, percepção, necessidades e relações. Exibir objetivo atual,
motivo de decisão, caminho, reservas, recursos, estado, magias elegíveis
e motivo de falha. Testar NPCs em arena e região isolada; editar
template com propagação controlada, sem sobrescrever estado individual.

## Aceitação

1\. Criar camponês, guarda, comerciante, criatura voadora e chefe com
magias distintas sem script exclusivo.

2\. Criar rotina completa com casa, trabalho, refeição e descanso;
interromper por invasão e retomar após perigo.

3\. Criar facção e relações; diálogo muda reputação, evento muda
objetivo e estado permanece no save.

4\. Criar NPC com poder ocular de teleporte e guerreiro com espadas
autônomas; ambos usam os mesmos recursos do jogador.

5\. Simular população crescente e medir gargalos, ajustando frequência e
LOD sem perder fatos persistentes.

# 21 \| Integração, implementação e revisão obrigatória

## Contratos entre os quatro editores

Mundo fornece regiões, superfícies, navegação e objetos; NPCs fornecem
atributos, inventário, IA e relações; Magias consultam e modificam
capacidades registradas; Eventos orquestram acontecimentos via contratos
comuns. Nenhum editor deve importar diretamente internals do outro para
cada caso especial. Teste isolado e runtime devem executar o mesmo
executor.

## Plano de entrega

1\. Auditar repositório e produzir matriz implementado/parcial/ausente,
dependências, riscos e plano de compatibilidade; preservar recursos
existentes.

2\. Construir fundação compartilhada (IDs, schema, registro de módulos,
save, comandos, undo, eventos, validação, preview). Entregar fatia
vertical: pequena vila, NPC funcional, magia simples, evento real e
reload.

3\. Evoluir mundo e arquitetura modular; completar NPC básico e
navegação. Expandir magias, VFX e interações; depois eventos, diálogos,
missões, IA avançada e sistemas especiais.

4\. Implementar contratos espaciais/temporais, gravação limitada,
dimensões e regras híbridas. Validar cada poder do catálogo, registrando
lacunas por módulo comum, nunca criando script especial como atalho.

5\. Otimizar e revisar UX, documentação, presets, migrações, testes
automatizados e manuais; medir no hardware-alvo. Entregar relatório de
funcionalidades reais e limitações.

## Duas revisões antes da conclusão

Revisão 1 (abrangência): conferir terrenos, texturas, água, clima,
tempo, módulos, cercas, torres, muralhas, interiores, natureza,
obstáculos, navegação, NPCs, eventos, efeitos e 200 exemplos. Validar
consistência das Sete Esferas e dependências reais.

Revisão 2 (qualidade): executar testes integrados, salvar/reabrir,
cancelamentos, conflitos, recursão, falta de alvo, regiões
descarregadas, acessibilidade e desempenho. Testar fluxo simples com
usuário sem programação. Corrigir erros encontrados e repetir testes de
regressão. Não declarar aprovação sem evidência.

## Definição de pronto

Interface funcional, persistência, runtime, teste, mensagens de erro,
tutorial contextual, presets editáveis, dependências declaradas e
integração comprovada. Se alguma capacidade for inviável na arquitetura
atual, declarar claramente o limite e o caminho de expansão. O catálogo
é uma matriz de aceitação, não uma promessa de que o motor atual já
suporta tudo.

# 22 \| Provas integradas e casos-limite

## Receitas de referência, sem script exclusivo

• Espadas do Sentinela (Energia): ativar → spawn de seis formas espada
em pontos orbitais → a cada intervalo consultar inimigo mais próximo
válido → reservar alvo → movimento de perseguição → colisão/dano →
retorno à órbita. Se não houver alvo, aguardar; destruir todas no
cancelamento. Rastro luminoso e som de lançamento.

• Teleporte Ocular (Espaço): ativação por mira → raycast do olho/câmera
→ verificar distância, destino desocupado e região disponível → mover
entidade → emitir clarão ocular e efeito de chegada. Em falha, avisar e
aplicar política de custo definida.

• Buraco Negro (Espaço): materializar esfera em posição válida → campo
de atração com queda de força por distância → selecionar corpos e
projéteis elegíveis → aplicar força e dano periódico → colapsar com onda
e limpar vínculos. VFX com núcleo escuro, disco orbital e distorção
opcional.

• Ecos de Batalha (Tempo): registrar ações e poses autorizadas durante
janela limitada → criar entidade eco → reproduzir eventos relativos ao
instante inicial → emitir ataques configurados sem loot → finalizar.
Para desfazer ataque, usar histórico de efeitos reversíveis, não replay
visual.

• Vila viva: pintar biomas e água → construir por módulos → definir
locais funcionais → criar NPCs e facções → conectar evento de invasão →
NPCs usam magias → estruturas recebem dano → navmesh atualiza → missão
de reparo → salvar/recarregar.

## Lacunas a conferir antes de prometer universalidade

A implementação precisa oferecer máscaras por observador para ilusões,
transferência de controle para possessão, reservas de alvo, histórico de
dano, relógios locais, transformações com restore, APIs de
inventário/loot, navegação dinâmica, acesso a diálogo/memória,
instâncias dimensionais e regras de morte. Cada capacidade deve ter
teste próprio; quando ausente, sinalizar no editor e priorizar módulo
reutilizável.

## Critério final do catálogo

Para cada exemplo registrar ID, esfera, módulos usados, dependências,
situação (não testado / parcial / aprovado / bloqueado), cena de teste,
resultado esperado e medição. Um caso aprovado em uma arena só passa a
aprovado integrado após teste com NPC, evento, save e mundo quando
aplicável. Os próximos capítulos enumeram exatamente 200 propostas,
ainda não executadas no motor.

# Catálogo \| Energia 1/2

EXEMPLOS 001--015 • 30 poderes desta esfera • Modelos editáveis / testes
propostos

**001 Espadas do Sentinela** Materializa seis espadas no ar; cada uma
procura o inimigo mais próximo, investe e retorna à órbita.

**002 Lança Solar** Carrega um núcleo luminoso e dispara uma lança
perfurante com rastro dourado.

**003 Pulso Arcano** Expande um anel energético que empurra inimigos e
dissipa projéteis frágeis.

**004 Relâmpago em Cadeia** Salta entre alvos próximos ainda não
atingidos; dano diminui a cada salto.

**005 Barreira Prismática** Ergue uma cúpula que refrata feixes e
consome carga ao bloquear ataques.

**006 Muralha de Luz** Cria uma parede luminosa que impede travessia
inimiga e permite passagem aliada.

**007 Flechas Autônomas** Invoca flechas energéticas que aguardam
marcação e perseguem os alvos selecionados.

**008 Olho do Sol** Dispara um feixe ocular canalizado que acompanha a
mira e acumula calor no alvo.

**009 Estrela Cadente** Lança um núcleo energético em arco que se divide
em fragmentos ao impactar.

**010 Eclipse Negro** Escurece a região, reduz a visão inimiga e cria
uma aura escura no lançador.

**011 Lâmina Fotônica** Veste a arma com energia luminosa; cada golpe
emite uma onda curta.

**012 Escudo de Absorção** Converte parte do dano energético recebido em
carga de mana, respeitando capacidade.

**013 Descarga de Sobrecarga** Libera a carga armazenada em explosão;
intensidade cresce conforme o acúmulo.

**014 Prisma Divisor** Um raio atravessa um prisma invocado e se divide
em três feixes direcionados.

**015 Anéis de Repulsão** Emite anéis concêntricos sucessivos que
repelem objetos e criaturas.

# Catálogo \| Energia 2/2

EXEMPLOS 016--030 • 30 poderes desta esfera • Modelos editáveis / testes
propostos

**016 Farol Vivo** Invoca luz flutuante que acompanha o usuário e revela
entidades ocultas compatíveis.

**017 Corte de Sombra** Dispara arco escuro que deixa marca energética;
segundo acerto detona a marca.

**018 Trovão Ascendente** Cria pilares elétricos do chão até o céu em
posições inimigas marcadas.

**019 Manto de Fótons** Distorce a luz ao redor do usuário e reduz sua
visibilidade por tempo limitado.

**020 Rede Voltaica** Liga quatro nós energéticos; inimigos que cruzam
as linhas recebem descarga.

**021 Selo Luminoso** Marca aliado com escudo que explode em luz quando
sua proteção se esgota.

**022 Orbe de Vigília** Cria esfera estacionária que detecta inimigos e
dispara pulsos automaticamente.

**023 Chicote de Plasma** Estende um feixe curvo que acompanha o
movimento da mão e puxa o alvo atingido.

**024 Canhão de Aurora** Acumula energia em círculos giratórios e libera
um feixe crescente em três fases.

**025 Reflexo Radiante** Reflete projéteis energéticos elegíveis,
transferindo sua propriedade ao defensor.

**026 Maré de Escuridão** Propaga onda escura rasteira que enfraquece a
emissão luminosa da região.

**027 Fusão de Núcleos** Funde duas esferas próprias em um projétil
maior, consumindo ambas.

**028 Chuva de Fagulhas** Distribui microprojéteis em cone; cada impacto
cria faíscas e pequeno dano.

**029 Constelação Guardiã** Posiciona estrelas orbitais que interceptam
ataques até gastar suas cargas.

**030 Coroa do Alvorecer** Cria espetáculo de luz e anéis solares em
fases, sem dano ou efeito de combate.

# Catálogo \| Matéria 1/2

EXEMPLOS 031--045 • 30 poderes desta esfera • Modelos editáveis / testes
propostos

**031 Bola de Fogo** Projétil flamejante explode ao colidir e aplica
queimadura em área.

**032 Chuva de Meteoros** Cria rochas incandescentes no céu que caem em
posições variadas e deixam crateras onde suportado.

**033 Lanças de Gelo** Ergue estacas sob alvos marcados após aviso
visual no chão.

**034 Muralha de Pedra** Levanta segmentos sólidos que bloqueiam
passagem e alteram navegação.

**035 Prisão Glacial** Forma cápsula de gelo ao redor do alvo; rompe por
dano ou duração.

**036 Rio Ascendente** Conduz água por uma curva ascendente e empurra
criaturas em contato.

**037 Armadura de Granito** Reveste o corpo com placas pétreas, aumenta
defesa e reduz velocidade.

**038 Punhos de Magma** Cada golpe deixa uma poça de lava temporária com
dano periódico.

**039 Tempestade de Areia** Cria volume de areia que reduz visibilidade
e causa desgaste periódico.

**040 Ponte de Cristal** Gera módulos de cristal entre duas superfícies
válidas, com duração e colisão.

**041 Serpente de Água** Projétil serpenteante segue o terreno e se
divide em dois ao atingir obstáculo.

**042 Maré Congelante** Onda de água avança e aplica estado de
congelamento em superfícies compatíveis.

**043 Espadas de Gelo** Cria lâminas físicas orbitais; cada disparo
fragmenta no impacto.

**044 Coluna de Chamas** Ergue fogo vertical em posição marcada, com
atraso e duração controlados.

**045 Terremoto Local** Aplica impulsos radiais periódicos e abala
estruturas destrutíveis.

# Catálogo \| Matéria 2/2

EXEMPLOS 046--060 • 30 poderes desta esfera • Modelos editáveis / testes
propostos

**046 Caverna Instantânea** Esculpe um volume no terreno editável e
valida entrada, suporte e saída.

**047 Mãos de Argila** Modela mãos de terra que prendem temporariamente
os pés do alvo.

**048 Arco de Metal** Invoca arco e flechas metálicas temporárias que
desaparecem após uso.

**049 Prisão de Vidro** Forma painéis transparentes quebráveis ao redor
de uma área.

**050 Avalanche** Solta massas de neve e rochas por encosta definida,
com colisão e dissipação.

**051 Lótus de Fogo** Cria círculo de chamas cujas pétalas se abrem em
ondas sucessivas.

**052 Escada de Pedra** Gera degraus até ponto elevado validado, com
links de navegação.

**053 Névoa de Vapor** Converte água de uma zona suportada em nuvem que
oculta visão e depois condensa.

**054 Martelo Vulcânico** Materializa martelo de rocha quente; impacto
gera fissura visual e onda física.

**055 Cúpula de Água** Aprisiona fluido em volume esférico; aplica
resistência de movimento e nado.

**056 Correntes de Ferro** Invoca correntes físicas simplificadas que
limitam distância entre entidades.

**057 Fragmentação Mineral** Desfaz rocha elegível em fragmentos físicos
e loot conforme regra.

**058 Caminho de Geada** Congela trilha atrás do usuário, modificando
atrito até derreter.

**059 Jardim de Cristais** Faz crescer cristais por fases, criando
cobertura e reflexos coloridos.

**060 Fortaleza Emergente** Monta prefab de muralhas, torre e portão no
terreno validado; registra propriedade e duração.

# Catálogo \| Vida 1/2

EXEMPLOS 061--074 • 28 poderes desta esfera • Modelos editáveis / testes
propostos

**061 Toque Restaurador** Cura um aliado selecionado e exibe luz
orgânica pulsante.

**062 Círculo de Regeneração** Área restaura vida periodicamente
enquanto aliados permanecem dentro dela.

**063 Drenagem Vital** Canaliza transferência de vida do inimigo ao
usuário com limite por segundo.

**064 Veneno Progressivo** Aplica toxina que ganha intensidade por
stacks e decai após expiração.

**065 Antídoto Universal** Remove estados tóxicos elegíveis e concede
resistência temporária.

**066 Mutação Predatória** Troca modelo e componentes de combate por
forma bestial temporária.

**067 Pele de Espinhos** Estado reativo devolve parte do dano corpo a
corpo recebido.

**068 Semente Curativa** Planta organismo temporário que libera cura
quando aliado entra em alcance.

**069 Asas Orgânicas** Concede forma alada e locomoção de voo enquanto
consome recurso.

**070 Regeneração de Membros** Restaura componente corporal danificado
quando sistema de membros estiver disponível.

**071 Aura de Fertilidade** Acelera crescimento de plantas elegíveis na
região sem duplicar colheitas.

**072 Esporos Sonolentos** Nuvem de esporos acumula sonolência e
interrompe ação ao alcançar limiar.

**073 Marca da Decadência** Reduz cura recebida e aplica dano vital
periódico até ser removida.

**074 Pacto de Sangue** Gasta vida para restaurar mana de um aliado com
limite mínimo de vida.

# Catálogo \| Vida 2/2

EXEMPLOS 075--088 • 28 poderes desta esfera • Modelos editáveis / testes
propostos

**075 Vínculo Vital** Distribui parte do dano entre aliados vinculados,
sem recursão.

**076 Ressurreição** Revive entidade elegível com vida parcial,
respeitando regras de morte e loot.

**077 Enxame Simbiótico** Invoca organismos vinculados que interceptam
dano e se dissipam ao gastar cargas.

**078 Raízes Famintas** Faz raízes crescerem, prenderem inimigos e
drenarem vida periodicamente.

**079 Forma Microscópica** Reduz tamanho e colisão do corpo, altera
atributos e restaura ao terminar.

**080 Adaptação Elemental** Detecta tipo de dano recebido e acumula
resistência temporária correspondente.

**081 Pulso de Purificação** Remove estados negativos filtrados dos
aliados em uma onda circular.

**082 Coração Reserva** Ao sofrer golpe fatal elegível, consome carga
para impedir morte e recuperar vida.

**083 Febre Mutagênica** Aplica estado que alterna modificadores de
atributo conforme fases da mutação.

**084 Sacrifício Verde** Consome uma planta marcada para converter
recurso natural em cura local.

**085 Parasita Arcano** Marca alvo; quando ele gasta mana, uma fração é
drenada ao usuário.

**086 Morte Silenciosa** Aplica marca vital que finaliza alvo abaixo de
limiar permitido, salvo imunidade.

**087 Renascimento Floral** Após morte elegível, gera flor que revive
usuário uma vez após atraso.

**088 Evolução Quimérica** Escolhe mutações compatíveis (garras,
carapaça, asas) e combina modificadores temporários.

# Catálogo \| Ancestralidade 1/2

EXEMPLOS 089--102 • 28 poderes desta esfera • Modelos editáveis / testes
propostos

**089 Erguer Esqueleto** Invoca morto-vivo aliado a partir de cadáver
elegível, consumindo a referência conforme regra.

**090 Guardião Ancestral** Conjura espírito com comportamento de
proteção e duração definida.

**091 Exército dos Túmulos** Invoca grupos de mortos-vivos por ondas até
o limite de entidades.

**092 Visão Falsa** Cria imagem ilusória visível apenas a observadores
afetados.

**093 Labirinto Mental** Aplica confusão e objetivos falsos à IA, sem
alterar a navegação real.

**094 Comando do Soberano** Assume temporariamente o controle de NPC
elegível e restaura seu comportamento depois.

**095 Sussurro do Medo** Faz alvos assustados priorizarem fuga para
posições seguras.

**096 Provocação Espectral** Cria espírito que atrai ameaça inimiga e
desaparece ao receber dano limite.

**097 Cópia Ilusória** Projeta duplicata visual sem inventário, colisão
ou dano; distrai alvos vulneráveis.

**098 Possessão** Transfere controle para entidade permitida, mantendo
corpo original protegido por regra configurável.

**099 Conselho dos Mortos** Invoca espírito que inicia diálogo e revela
fato autoral registrado.

**100 Correntes da Alma** Vincula dois alvos; sair do raio aplica
enfraquecimento espiritual.

**101 Manto do Esquecimento** Reduz reconhecimento do usuário por NPCs
afetados sem apagar permanentemente memória.

**102 Grito dos Ancestrais** Onda sonora espiritual interrompe
conjuração e causa medo temporário.

# Catálogo \| Ancestralidade 2/2

EXEMPLOS 103--116 • 28 poderes desta esfera • Modelos editáveis / testes
propostos

**103 Ritual de Familiar** Invoca criatura companheira com follow,
proteção e comando de retorno.

**104 Olhar Hipnótico** Canaliza controle mental ocular em alvo visível
até perder alcance ou sofrer interrupção.

**105 Troca de Lealdade** Muda facção temporariamente; preserva facção
original para restauração.

**106 Espelho de Pesadelos** Exibe ilusões personalizadas por observador
e reduz precisão de ataques.

**107 Muralha de Espíritos** Alinha invocações defensivas que bloqueiam
alvos conforme regras de colisão.

**108 Caçador Espectral** Invoca criatura que persegue inimigo marcado e
retorna ao dono após cumprir objetivo.

**109 Memória Emprestada** Concede temporariamente a um NPC um fato ou
objetivo autoral sem sobrescrever sua história.

**110 Silêncio Mental** Bloqueia ações de conjuração selecionadas até a
duração terminar.

**111 Chamado da Linhagem** Invoca seres ancestrais diferentes conforme
espécie ou facção do usuário.

**112 Marcha dos Insepultos** Cria sequência de invocações que percorrem
uma rota e defendem um destino.

**113 Vigília das Almas** Espíritos patrulham região, emitem evento ao
detectar invasores e alertam guardas.

**114 Sonho Compartilhado** Inicia cena ilusória sincronizada para grupo
de alvos com saída segura.

**115 Tribunal Espectral** Invoca figuras que interrogam NPC por árvore
de diálogo e emitem resultado de evento.

**116 Rei dos Espectros** Transforma invocações próprias elegíveis em
entidade superior, consumindo-as.

# Catálogo \| Peculiaridade 1/2

EXEMPLOS 117--130 • 28 poderes desta esfera • Modelos editáveis / testes
propostos

**117 Marca do Dragão** Marca permanente ou ativável que multiplica
força e libera golpes físicos especiais.

**118 Marca da Fênix** Ao morrer sob condição válida, consome uma carga
única para renascer com aura flamejante.

**119 Punho do Eco** Cada terceiro golpe reproduz um impacto reduzido na
posição original após atraso.

**120 Pele de Espelho** Reflete uma categoria de ataque marcada, mas
perde proteção durante a recarga.

**121 Olho do Duelista** Marca oponente único; aumenta precisão contra
ele e reduz eficácia contra outros.

**122 Juramento do Colosso** Aumenta defesa e massa enquanto personagem
permanece imóvel.

**123 Marca da Lua Partida** Alterna dois conjuntos de atributos
conforme fase lunar ou condição autoral.

**124 Fome de Magia** Absorve projéteis elegíveis e transforma carga
acumulada em força física.

**125 Passo do Fantasma** A cada esquiva perfeita, concede breve
intangibilidade e deixa duplicata ilusória.

**126 Coração de Relógio** Converte dano recebido em carga; ao atingir
limiar, reduz relógio local de inimigos.

**127 Marca do Abismo** Ao derrotar inimigo marcado, cria pequeno
vórtice gravitacional por duração limitada.

**128 Braço de Cristal Vivo** Forma híbrida concede arma
orgânico-mineral que cresce ao receber cura.

**129 Rei das Correntes** Golpes consecutivos criam vínculos que puxam
alvos em direção ao último atingido.

**130 Sangue Solar** Gastar vida carrega feixes de luz; cura interrompe
a carga conforme regra.

# Catálogo \| Peculiaridade 2/2

EXEMPLOS 131--144 • 28 poderes desta esfera • Modelos editáveis / testes
propostos

**131 Olho da Troca** Ao marcar dois alvos com o olhar, troca suas
posições se ambas forem válidas.

**132 Marca do Silêncio** Concede força crescente enquanto usuário não
utiliza habilidades ativas.

**133 Pacto do Caçador** Escolhe uma espécie; acumula bônus temporário
contra ela por derrotas elegíveis.

**134 Pele Camaleônica** Copia paleta do ambiente e reduz detecção;
movimento rápido rompe efeito.

**135 Espada de Juramento** Invoca lâmina que aumenta poder ao proteger
aliado e enfraquece ao abandoná-lo.

**136 Marca do Gigante** Acumula escala e massa por golpes recebidos;
retorna ao normal após combate.

**137 Coroa dos Sete Selos** Sete cargas autorais liberam efeitos
distintos conforme a sequência de ativação.

**138 Dívida de Dor** Adia parte do dano recebido e aplica saldo ao
terminar a transformação.

**139 Voto do Guardião** Vincula aliado escolhido; teleporta usuário
para defendê-lo em condição crítica.

**140 Ladrão de Assinaturas** Copia temporariamente um poder elegível
com custo e aparência modificados.

**141 Marca da Caçada Infinita** Alvo derrotado transfere marca ao
próximo inimigo válido, com bônus limitado.

**142 Armadura de Sombras Vivas** Invoca proteção ancestral que absorve
luz energética e se fortalece até limite.

**143 Dança das Armas** Troca automaticamente arma invocada conforme
sequência de golpes e condição de alvo.

**144 Nome Proibido** Ao receber evento de palavra autoral em diálogo,
ativa estado singular com custo e cooldown.

# Catálogo \| Espaço 1/2

EXEMPLOS 145--158 • 28 poderes desta esfera • Modelos editáveis / testes
propostos

**145 Teleporte Ocular** Seleciona superfície pela direção do olhar;
valida destino e teleporta o lançador com brilho nos olhos.

**146 Buraco Negro** Conjura núcleo escuro que atrai entidades e
projéteis, causa dano e colapsa após duração.

**147 Portal Gêmeo** Cria duas entradas vinculadas que transportam alvos
elegíveis com cooldown antirretorno.

**148 Troca Instantânea** Troca posição de duas entidades após validar
ocupação e permissões.

**149 Gravidade Invertida** Volume aplica gravidade para cima; restaura
vetor original ao sair.

**150 Passo Dimensional** Desloca usuário para dimensão vinculada e
registra ponto de retorno seguro.

**151 Corte Espacial** Executa dano em linha instantânea independente da
viagem de um projétil.

**152 Prisão de Distância** Cria campo que aumenta custo de movimento de
quem tenta escapar.

**153 Órbita Forçada** Captura entidades elegíveis em trajetórias
orbitais ao redor de âncora espacial.

**154 Mão Distante** Interage com objeto marcado dentro do alcance
permitido, sem mover o personagem.

**155 Encurtar Caminho** Conecta duas âncoras por passagem temporária
que reduz percurso de navegação.

**156 Gravidade Lateral** Volume aplica força horizontal constante e
altera movimento de objetos físicos.

**157 Bolsão Dimensional** Armazena objetos elegíveis em inventário
separado de capacidade limitada.

**158 Devolver ao Ponto** Registra coordenada espacial e permite
retornar sem restaurar vida ou tempo.

# Catálogo \| Espaço 2/2

EXEMPLOS 159--172 • 28 poderes desta esfera • Modelos editáveis / testes
propostos

**159 Ruptura do Horizonte** Cria sequência de portais que redireciona
projétil entre pontos marcados.

**160 Pressão Gravitacional** Aplica força descendente e imobilização
gradual em área.

**161 Repulsor de Massa** Repele corpos próximos com intensidade baseada
em distância e massa.

**162 Sala Impossível** Transfere alvo permitido para arena instanciada
e devolve ao término.

**163 Prisma de Direções** Redireciona projéteis que atravessam um
volume para orientação configurada.

**164 Fenda de Extração** Puxa objeto distante elegível por portal até
posição segura próxima do usuário.

**165 Âncora Espacial** Impede teleporte e deslocamentos especiais de
alvos em região marcada.

**166 Chuva de Portais** Abre portais aéreos que emitem projéteis
previamente configurados em posições variadas.

**167 Satélite Gravitacional** Cria ponto móvel de atração que segue
curva e transporta objetos elegíveis.

**168 Dobra de Escala** Altera tamanho físico e visual de entidade com
validação de colisão e restauração.

**169 Corredor Espelhado** Conecta pares de entradas entre regiões,
mantendo orientação transformada ao atravessar.

**170 Salto Coletivo** Teleporta grupo aliado para posições distribuídas
em torno de um destino válido.

**171 Colapso de Dimensão** Encerra região temporária, evacua entidades
e libera VFX de colapso sem perder saves.

**172 Constelação de Singularidades** Cria três buracos negros com
órbita conjunta e limites de força/entidades.

# Catálogo \| Tempo 1/2

EXEMPLOS 173--186 • 28 poderes desta esfera • Modelos editáveis / testes
propostos

**173 Prisão Temporal** Congela relógios locais de inimigos e projéteis
dentro do campo, excluindo usuário e câmera.

**174 Retorno de Dez Segundos** Restaura snapshot selecionado de posição
e vida, sem duplicar inventário ou recompensas.

**175 Ataque do Amanhã** Agenda golpe para instante futuro, com alvo ou
posição definidos na conjuração.

**176 Guerreiro do Futuro** Invoca versão futura autoral de um guerreiro
por template, com equipamentos e duração.

**177 Ecos de Batalha** Reproduz ações registradas de uma batalha
passada por entidades fantasma e regras de dano.

**178 Desfazer Ataque** Cancela efeitos reversíveis de um golpe
registrado, preservando acontecimentos independentes.

**179 Aceleração Pessoal** Multiplica relógio de movimento e ações
autorizadas do usuário durante duração limitada.

**180 Velhice Súbita** Aplica modificadores de desgaste temporário e
aparência envelhecida, sem mudar idade canônica obrigatoriamente.

**181 Campo de Lentidão** Reduz relógios locais conforme distância ao
centro, com regra de sobreposição.

**182 Projéteis Suspensos** Congela projéteis elegíveis e os libera com
velocidade armazenada ao terminar.

**183 Golpe Repetido** Registra ataque atual e agenda uma repetição com
dano e alvo ajustáveis.

**184 Relógio Quebrado** Alterna períodos de aceleração e congelamento
em uma área com aviso visual.

**185 Atrasar Ferimento** Registra parte do dano em saldo e aplica em
instante futuro, sem repetir recompensa.

**186 Escudo de Instantes** Restaura posição anterior após impacto
elegível uma vez por carga.

# Catálogo \| Tempo 2/2

EXEMPLOS 187--200 • 28 poderes desta esfera • Modelos editáveis / testes
propostos

**187 Futuro Condicional** Agenda ação que só dispara se condição de
alvo ainda for verdadeira no prazo.

**188 Passado Fantasma** Cria eco visual de percurso registrado que
reproduz movimento sem colisão.

**189 Rejuvenescimento** Remove estados de desgaste elegíveis e restaura
aparência/atributos configurados.

**190 Adiantamento da Colheita** Avança relógio de crescimento de
plantas selecionadas, respeitando produção e estoque.

**191 Pausa da Maldição** Suspende timers de estados selecionados
enquanto entidade permanece no campo.

**192 Relâmpago Atrasado** Marca chão com runas e dispara relâmpago após
atraso independente do lançador.

**193 Duelo Fora do Tempo** Suspende relógios locais externos à arena e
mantém participantes ativos até fim seguro.

**194 Ciclo de Cinco Instantes** Repete trecho de ações gravadas de um
eco cinco vezes com orçamento limitado.

**195 Memória do Ferreiro** Reproduz animação e ações autorais de antigo
artesão em cena interativa.

**196 Transcendência Temporal** Com fúria cheia, suspende inimigos,
amplia golpes físicos e libera impactos acumulados ao terminar.

**197 Relógio da Ruína** Acelera fases de deterioração de estrutura
elegível, respeitando resistência e eventos.

**198 Intervalo Roubado** Reduz recarga de magia escolhida mediante
custo e limite por ativação.

**199 Exército de Ecos** Invoca registros de combatentes de batalhas
passadas em ondas, sem duplicar loot.

**200 Último Segundo** Ao detectar derrota elegível, restaura snapshot
limitado e consome carga irrepetível por encontro.

# 23 \| Destruição: do objeto ao mundo

Diretriz complementar obrigatória: o mundo não é apenas cenário. Deve
possuir estado físico e estrutural modificável em tempo de jogo. A
destruição deve ser configurável, persistente e integrada aos NPCs,
eventos, magias e construção.

## Editor de destruição por recurso

Cada objeto, componente, construção, rocha, árvore, terreno ou região
pode declarar sua destrutibilidade: indestrutível, dano visual,
quebrável, modular, fraturável ou deformável. Expor vida estrutural,
dureza, resistência por tipo de dano, massa, suporte, limiar de fratura,
reparabilidade, materiais resultantes e regras de proteção. Permitir
selecionar vários recursos e editar em lote.

## Casas, torres, muralhas e objetos

Uma casa deve poder perder porta, janela, telhado, parede, piso e
pilares individualmente; uma torre pode perder sustentação e cair;
muralhas podem ganhar brechas transitáveis. Configurar conexões de
suporte, ancoragem e propagação de falha. Simular fragmentos próximos ao
jogador com física limitada, depois convertê-los em destroços estáticos,
loot ou ruína. Objetos menores podem quebrar, incendiar, congelar,
derreter ou ser deslocados quando a regra do material permitir.

## Terreno, natureza e água

Permitir crateras, fissuras, elevação, remoção de blocos ou volumes,
colapso de cavernas, erosão simplificada e alterações de biomas. Se o
terreno atual usa apenas heightmap, não prometer túneis ou balanços até
existir representação volumétrica ou módulos compatíveis. Árvores podem
cair e queimar; água pode mudar de leito por regras de inundação e
volumes, sem exigir simulação global de fluidos.

## Consequências e reconstrução

A destruição altera colisões, rotas, pontos funcionais, abrigo,
inventários, propriedade e missões. NPCs detectam perigo, fogem, ajudam,
reparam ou abandonam locais; facções reagem. Salvar alterações por ID e
região, com versão, integridade e estado de reparo. Permitir regeneração
natural, reconstrução manual, automática ou mágica. O editor deve
mostrar prévia de danos, suporte e limites de propagação.

• Ferramentas: pincel de destruição, teste de impacto, mapa de
resistência, visualização de suporte, restauração de região e simulação
sem gravar.

• Teste mínimo: destruir uma parede, derrubar uma torre, abrir uma
cratera, alterar navegação, salvar, recarregar e reconstruir sem
duplicar loot.

# 24 \| Escalas de poder e efeitos globais

Não limitar feitiços ao tamanho de uma arena. A escala é uma propriedade
independente da esfera, do dano, do custo e do espetáculo visual. O
criador decide os limites de seu universo; o motor deve controlar o
custo computacional, não impor um teto narrativo arbitrário.

## Seletor de alcance e autoridade

Oferecer níveis: pessoal, alvo único, área local, edifício, vila,
cidade, região, reino, continente, global/planetário e dimensional. Cada
nível resolve uma seleção de alvos ou regiões, não apenas um raio
gigantesco. Permitir regiões personalizadas, zonas excluídas, facções,
camadas, dimensões, filtros e prioridade. Definir se o poder atravessa
obstáculos, fronteiras ou mundos carregados.

## Operações universais de grande escala

Adicionar ações em lote para modificar terreno, clima, biomas, atributos
e estados de populações, gravidade, iluminação, integridade estrutural,
recursos, relógios locais e regras temporárias. Permitir agendar frentes
de propagação, ondas de impacto, duração, atraso, intensidade por
distância, zonas seguras, reversibilidade, resistência e efeitos
secundários. Uma magia pode afetar o continente inteiro sem
necessariamente destruir nada.

## Simulação hierárquica e persistente

No entorno ativo, usar física, colisão, partículas e entidades
detalhadas. Nas regiões distantes, aplicar operações agregadas por
região/chunk, registrar diferenças persistentes e materializar ruínas,
alterações ecológicas e consequências quando forem carregadas. Usar
filas com orçamento por quadro, processamento idempotente, IDs de
operação, checkpoints, cancelamento definido e retomada após save. Não
instanciar milhões de corpos, nem varrer todos os NPCs a cada frame.

## Controle temporal e espacial extremo

Escopos temporais podem suspender entidades elegíveis, relógios de clima
ou regiões inteiras, mantendo relógios de interface, câmera, efeitos
autorizados e gerenciamento de save independentes. Reversão global
requer snapshots/deltas de estados registrados; não prometer restaurar o
que não foi gravado. Portais e rupturas dimensionais operam sobre IDs de
mundos e políticas de transferência; preservar identidade, inventário e
causalidade.

## Experiência do usuário

No modo rápido: escolher o que faz, escala e aparência; no
personalizado: ajustar filtros, propagação, consequências e custo; no
avançado: compor ações e eventos. Exibir mapa de alcance, previsão de
regiões afetadas, estimativa de desempenho, avisos de dependência e
simulação de impacto antes da confirmação de alterações permanentes.

# 25 \| Cataclismos: exemplos adicionais

Os 200 exemplos originais continuam intactos. Estas 14 receitas
complementares demonstram poderes de escala continental, global ou
dimensional, usando os mesmos módulos genéricos. Os nomes e valores são
propostas editáveis, não balanceamento definitivo.

C01 Aurora do Fim \[Energia\] Apaga a luz natural de um continente;
auroras e tempestades energéticas atravessam regiões.

C02 Sol de Mil Lâminas \[Energia\] Materializa enxames de espadas
luminosas em regiões marcadas, atacando alvos elegíveis por ondas.

C03 Ruptura Continental \[Matéria\] Uma frente de deformação abre
fissuras, derruba módulos frágeis e altera rotas e rios compatíveis.

C04 Oceano de Cinzas \[Matéria\] Converte biomas selecionados em
paisagem vulcânica por propagação regional e modifica recursos.

C05 Primavera Absoluta \[Vida\] Regenera biomas, cura populações
elegíveis e acelera crescimento em todo o mundo.

C06 Evolução Planetária \[Vida\] Aplica mutações definidas a espécies
elegíveis por região e geração, preservando histórico.

C07 Chamado das Eras \[Ancestralidade\] Invoca espíritos de registros
ancestrais em vários territórios, com orçamento e objetivos.

C08 Sonho do Mundo \[Ancestralidade\] Aplica uma ilusão coletiva a
observadores elegíveis, com estados mentais e aparência por observador.

C09 Marca do Titã Primordial \[Peculiaridade\] Uma marca passiva
autoriza força estrutural colossal e ondas de choque proporcionais ao
impacto.

C10 Lei do Inquebrável \[Peculiaridade\] Marca que protege construções
vinculadas de categorias de destruição em todos os territórios
registrados.

C11 Singularidade Soberana \[Espaço\] Cria um buraco negro de alcance
regional a planetário, com atração local e efeitos agregados distantes.

C12 Arquipélago do Vazio \[Espaço\] Transfere regiões elegíveis para
dimensão própria, preservando vínculos e regras de entrada.

C13 Silêncio do Relógio \[Tempo\] Suspende os relógios de simulação
selecionados globalmente, exceto entidades autorizadas.

C14 Retorno da Era Perdida \[Tempo\] Restaura estados registrados de
regiões inteiras a um checkpoint, com regras para loot, mortes e
conflitos.

# 26 \| Criador de Marcas e passivas

As Marcas são poderes persistentes vinculados a personagens, criaturas,
itens ou linhagens. Podem representar dons inatos, conquistas, maldições
ou peculiaridades. Não devem exigir que o jogador pressione uma tecla
para produzir seu comportamento passivo.

## Tipos de Marcas

Passiva constante (atributos, resistência, sentidos); condicional (vida
baixa, noite, bioma, esfera); reativa (ao receber dano, esquivar, matar,
curar); acumulativa (cargas, evolução, experiência); aura (aliados ou
inimigos próximos); transformadora (forma, aparência, anatomia);
vinculada (arma, familiar, facção); híbrida (altera funções de outra
esfera). Uma Marca pode conceder uma magia ativa adicional, mas sua
existência e regras são passivas.

## Editor visual e regras

Criar aba Marcas no editor de magias, com os mesmos módulos de efeitos,
condições, eventos e VFX. Campos: nome, símbolo, esfera, raridade,
origem, descrição, portador, requisito, gatilho, efeito, intensidade,
duração, cargas, recarga interna, evolução, remoção, incompatibilidades,
prioridade e política de empilhamento. Permitir vínculos com ossos do
corpo e VFX discretos ou manifestações grandiosas. Uma marca sem VFX
também é válida.

## Ciclo de vida e integração

Adquirir por nascimento, aprendizado, evento, loot, item, pacto,
linhagem ou comando. Definir se ocupa slot, é permanente, transferível,
removível, pode evoluir ou ser herdada. NPCs e jogador usam o mesmo
executor. Registrar modificadores por fonte e remover apenas os daquela
marca ao desequipar/perder. Prevenir duplicação de bônus ao carregar o
jogo e ciclos de eventos entre marcas.

## Exemplos de Marcas editáveis

Dragão: força e resistência; Fênix: renasce uma vez por ciclo; Espelho:
reflete projéteis elegíveis; Predador: ganha velocidade ao perseguir;
Guardião: protege aliados próximos; Olho do Horizonte: amplia percepção
e concede teleporte ocular; Devorador: absorve parte de energia
recebida; Tempo Partido: chance de suspender um atacante; Titã: aumenta
capacidade de afetar estruturas; Semente Eterna: regenera vida e
vegetação ao redor.

• Mais exemplos: Marca das Sete Lâminas (espadas autônomas), Sangue de
Cristal (armadura ao receber dano), Herança Ancestral (eco protetor),
Vazio Vivo (resistência espacial), Pacto do Inverno (aura de gelo),
Última Chama (bônus em vida baixa).

• Teste: equipar, acumular, salvar, recarregar, trocar item, remover
marca e verificar que modificadores, efeitos e cargas permanecem
corretos.

# 27 \| Inventário, HUD e loot

As telas de jogo fazem parte do mesmo ecossistema de autoria. Devem
refletir os recursos criados nos editores, com leitura clara, atalhos
personalizáveis e identidade visual comum. Os conceitos anexos são
diretrizes, não exigência de copiar cada detalhe.

## Inventário e equipamentos

Tela com modelo 3D do personagem, slots de equipamento por categoria e
mãos independentes, grade de itens com quantidade, raridade, peso ou
capacidade configurável, busca, filtros, ordenação, comparação, divisão
de pilha e arrastar/soltar. Mostrar atributos efetivos, requisitos,
efeitos e Marcas ativas. Permitir equipar, usar, descartar, mover ao baú
e inspecionar. Definir itens vinculados, únicos, durabilidade, economia,
permissões e persistência.

## HUD em gameplay

Priorizar visão do mundo e impacto visual dos poderes. Vida, mana, vigor
e recursos configuráveis; hotbar, mãos equipadas, recargas, cargas,
efeitos ativos e símbolos de Marcas. Mostrar alvos, alertas de eventos,
bússola/minimapa opcional e ações contextuais. Se o projeto usar Q/E
para habilidades e F para Transcendência, preservar a opção; não impor
atalhos das imagens. Expor fúria, mira e indicadores de impacto, escala
de magia e avisos de cataclismos apenas quando necessários.

## Loot e editor de recompensas

Loot no mundo, baús, entidades e conclusão de eventos; painel de
espólios com ícone, nome, raridade, tipo, quantidade, propriedades e
comparação. Ações: coletar um, coletar tudo, enviar ao baú quando
disponível, fechar e filtrar. Tabelas de loot editáveis por pesos,
condições, quantidade, garantias, raridades, sementes e exclusões.
Suportar tomos de magia, Marcas, componentes, materiais, armas,
armaduras e moedas. Não perder itens se inventário cheio; evitar
duplicação por recarregar ou por ecos temporais.

## Consistência e acessibilidade

Usar componentes de UI compartilhados, tooltips legíveis, navegação por
teclado/mouse, escala de fonte, indicadores que não dependem apenas de
cor, contraste e redução de flashes/tremor. A raridade deve ser
identificável por nome e ícone. Testar resolução 1366×768 e outras
proporções; painéis recolhíveis e informações avançadas por demanda.

# 28 \| Provas e revisão dos complementos

Ampliar a matriz de aceitação original sem abandonar nenhuma exigência
anterior. O Claude deve testar os novos recursos como sistemas reais e
relatar o que ficou parcial ou bloqueado.

## Cenários de validação integrados

1\. Um mago usa espadas autônomas e derruba uma torre: módulos perdem
suporte, destroços aparecem, rotas se atualizam, NPCs reagem e o loot
não duplica. 2. Uma ruptura continental atinge regiões carregadas e
descarregadas: o mapa registra alteração, o save conserva os resultados,
a visita posterior materializa o estado correto. 3. Um buraco negro
global usa orçamento de operações, filtros e exclusões; a câmera e os
efeitos próximos continuam responsivos. 4. Uma Marca passiva muda força
e dispara efeitos reativos sem tecla; após removê-la, os valores e
inscrições retornam ao estado correto.

## Cenários de integridade

5\. Reverter um evento regional registrado sem restaurar itens já
coletados indevidamente; distinguir rollback do editor e magia temporal
em gameplay. 6. Salvar durante operação global, reabrir, retomar uma
única vez e cancelar conforme regra explícita. 7. Destruir abrigo de NPC
distante, carregar sua região e observar reação coerente. 8. Coletar
loot com inventário cheio, comparar equipamento e adquirir uma Marca sem
perda ou duplicação de recursos.

## Revisão dupla obrigatória

Primeira passagem: auditar arquitetura, dependências, seleção
territorial, física, representação de terreno, relógios, IDs, efeitos,
Marcas, UI, persistência e capacidade de composição de todos os
exemplos. Segunda passagem: executar testes de regressão, medir
FPS/tempo por operação/memória/save, inspecionar navegação, interface e
efeitos visuais, verificar cancelamento, recuperação e consistência.
Corrigir e repetir até os critérios previstos serem satisfeitos; não
inventar resultados.

## Limites de implementação

Nenhum exemplo global pressupõe que todo o planeta tenha física
detalhada ativa. A implementação deve usar níveis de simulação e
representar consequências distantes de forma coerente. Medir e
configurar limites de recursos conforme hardware; oferecer efeitos de
qualidade alta e versões econômicas. Se um sistema ainda não existir,
mostrar sua dependência e criar um plano de módulo reutilizável.

## Resultado esperado

Um autor pode construir uma cidade, criar seus habitantes, atribuir
Marcas, inventar um poder continental, definir o evento que o
desencadeia e assistir ao mundo reagir, reconstruir ou permanecer em
ruínas. Tudo pelos editores, sem script específico para cada conteúdo.

# 29 \| Referências visuais: mundo e magia

Conceitos ilustrativos em low poly estilizado, UI escura com detalhes
dourados e acentos de cor por esfera. Rótulos, números e controles nas
imagens são exemplos, não requisitos de balanceamento.

## 01. Editor de mundo



## 02. Editor de magias e Marcas



# 30 \| Referências visuais: eventos e NPCs

## 03. Editor de eventos


persistência de eventos.

## 04. Criador de NPCs


equipamentos, rotina, habilidades e Marcas.

# 31 \| Referências visuais: inventário e HUD

## 05. Inventário


selecionado.

## 06. HUD de gameplay


Combate em terceira pessoa, recursos, habilidades, minimapa e efeitos de
escala épica.

# 32 \| Referência visual: loot e identidade geral

## 07. Loot e espólios


e tomos podem ser recompensas.

## Visão conjunta das sete telas


Usar a identidade visual como ponto de partida. Priorizar legibilidade,
consistência e a possibilidade de recolher controles avançados.
