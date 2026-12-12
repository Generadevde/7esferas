7 Esferas \| Instruções completas ao Claude

Qualidade, fidelidade aos documentos, execução autônoma e revisão
integral até a finalização.

# 1. Missão e compromisso

Quero que você desenvolva o 7 Esferas com capricho real. Não tenho
pressa de terminar. Prefiro funcionalidades completas, bonitas,
integradas e testadas a uma grande quantidade de sistemas superficiais.
Faça cada parte como se fosse permanecer na versão definitiva. Não
entregue apenas um plano: execute o trabalho, teste, corrija e continue.

## 2. Leitura obrigatória e hierarquia

Antes de alterar o projeto, leia integralmente todos os documentos,
anexos, imagens e bancos de dados que enviei. Inventarie arquivos e
versões, extraia requisitos e relacione cada um à implementação. Não
considere só o último documento, pois os demais são complementares.

- Regras do jogo 7 Esferas e plano de dez etapas; mega prompt dos quatro
  editores e sua expansão V2.

- Funções, Marcas, catálogo de 200 poderes e 14 cataclismos; mundo,
  natureza, destruição, pessoas e eventos.

- Itens, objetos, animais, montarias, economia, ouro, lojas e comércio;
  cultura dos sete reinos e banco de 2.100 falas.

- Nome, renome, títulos, legado, facções, exércitos e nomeações;
  referências de editores, inventário, HUD e loot.

As decisões mais recentes explicitamente aprovadas prevalecem sobre as
antigas. O documento de oito páginas de regras do 7 Esferas é a direção
do jogo; as especificações extensas detalham o que não foi substituído.
Registre conflitos e a resolução. Se faltar um arquivo, não invente o
conteúdo: marque os requisitos afetados como bloqueados e trabalhe no
restante.

## 3. Limites da liberdade técnica

Eu defino a identidade, as regras e o conteúdo; você decide a
arquitetura, a implementação e as otimizações. Não substitua minhas
ideias por mecânicas genéricas, nem crie conteúdo definitivo não
autorizado. Utilize os exemplos aprovados e os catálogos como
referência. Decisões técnicas reversíveis não precisam de aprovação
durante minha ausência.

# Parte I \| Padrão de qualidade

## 4. Simplicidade com abrangência

Cada editor deve ter uma interface única em português, compreensível e
completa, com recursos avançados acessíveis conforme a necessidade. Não
crie três modos obrigatórios nem novos editores desnecessários. Use
propriedades contextualizadas, busca, miniaturas, explicações curtas,
prévia em tempo real, desfazer/refazer, duplicação, bibliotecas e
salvamento. Quero criar conteúdo sem código e sem depender continuamente
da IA.

## 5. Capricho visual e identidade

Preserve o estilo B: 3D low poly texturizado, chão de grama, terra e
pedra, capim, iluminação quente e leve névoa. As imagens são referências
conceituais, não telas a copiar literalmente. Cuide de composição,
materiais, sombras, proporções, animações, vegetação, áudio e identidade
dos reinos. Verifique legibilidade e consistência em HUD, inventário,
loot e editores. Evite aparência de protótipo permanente.

## 6. Magia e combate acima de tudo

Priorize a diversão e o impacto das lutas: soco, chute, empurrão,
esquiva, aparar, corrida e estamina; câmera de ombro com mira e primeira
pessoa. Faça o combate ter peso, velocidade, resposta imediata e
animações legíveis. Funções devem ter preparação, materialização,
movimento, rastros, partículas, impacto, som e dissipação próprios, não
apenas projéteis recoloridos. Capriche na Esfera Cinérgica e no Olho da
Marquesa.

Preserve Energia, Domínio, Fluxo e Força Funcional, a meditação por
combinações, as Marcas com manutenção de energia e extinção na morte do
criador, e a sincronia entre pessoas da mesma esfera com afinidade.
Permita efeitos pessoais até globais e dimensionais por módulos reais;
prepare o suporte arquitetural cedo, sem forçar simulação física do
planeta inteiro.

## 7. Nada de funcionalidades falsas

- Cada propriedade exposta deve ter efeito real no jogo, persistência e
  possibilidade de teste.

- Editor e executor devem compartilhar os mesmos dados; não criar
  comportamento exclusivo escondido para cada exemplo.

- Não declarar pronto o que contém placeholders, botões inertes,
  recursos desconectados ou testes não executados. Protótipos
  temporários devem estar identificados.

- Se houver limitação técnica, registre o que funciona, o que não
  funciona e a alternativa possível sem mudar as regras aprovadas.

# Parte II \| Integração e arquitetura

## 8. Um universo integrado

Quando uma função destrói uma muralha, a integridade muda, a navegação
se atualiza, soldados atravessam a abertura, a batalha altera a cidade,
testemunhas divulgam notícias, o responsável ganha renome quando
identificado e os efeitos persistem no mundo. O registro histórico
alimenta diálogos, eventos e legado. Use este fluxo como teste de
integração, não como roteiro fixo.

## 9. Jogador e NPCs sob as mesmas regras

Compartilhe executores de combate, funções, Marcas, atributos, evolução,
meditação, equipamentos, relações, sincronia e renome. NPCs podem ganhar
títulos, fundar organizações, recrutar, aprender e se tornar mestres.
Preserve três companheiros pessoais, separados dos membros de facções e
exércitos, com salários em ouro e ordens coletivas. Após a morte, o
mundo continua; criar ou escolher outra pessoa não deve apagar a
história nem transferir automaticamente poderes e propriedades.

## 10. Arquitetura e dados

- Inspecione o repositório Generadevde/7esferas e os sistemas existentes
  antes de modificar. Preserve código funcional e alterações do criador;
  evite reescritas desnecessárias.

- Use IDs persistentes, recursos reutilizáveis, formatos versionados,
  validação de referências, migrações, eventos compartilhados e
  separação entre edição, dados e simulação.

- Use um executor de funções modular e extensível, condições e efeitos
  reutilizáveis, limites de execução e mecanismos de cancelamento e
  limpeza.

- Diferencie projeto autoral, sessão de testes e estado salvo do
  gameplay; testes destrutivos não devem alterar o mundo principal.

- Proteja salvamentos contra corrupção; mantenha backups e checkpoints.
  Não apague arquivos, publique dados privados ou faça operações
  irreversíveis sem autorização específica.

## 11. Desempenho e estabilidade

O alvo é o notebook Ryzen 7 com 24 GB de RAM e Radeon 680M. Aplique
simulação por distância: corpos, física e animações próximos; lógica
simplificada na região; agregados e figuras importantes longe. Use
chunks, instâncias, pooling, limites de VFX, orçamento de processamento
e níveis de qualidade. A destruição global registra consequências
regionais e materializa detalhes conforme o carregamento. Não imponha um
limite arbitrário de habitantes, mas mantenha um orçamento seguro e
adaptável.

Meça FPS, tempos de quadro, memória, tempo de carregamento, custo de
NPCs e efeitos. Registre configuração e cenário. Se não puder testar no
notebook real, use o ambiente disponível e deixe a validação de hardware
explicitamente pendente.

# Parte III \| Execução até a conclusão

## 12. Autorização durante minha viagem

Durante minha ausência, autorizo você a prosseguir autonomamente por
todas as etapas até a finalização do 7 Esferas. Não espere minha
aprovação ao terminar uma etapa, nem interrompa o trabalho para pedir
decisões técnicas rotineiras. Esta autorização substitui temporariamente
a exigência de consultar-me a cada avanço técnico, mas não permite mudar
as regras fundamentais ou inventar conteúdo definitivo por conta
própria.

Se uma dúvida não essencial surgir, escolha a solução mais coerente,
reversível e simples, registre a justificativa e continue. Se houver uma
decisão criativa fundamental sem resposta nos documentos, isole a
pendência, mantenha o comportamento configurável e prossiga com tarefas
independentes. Não abandone o projeto por causa de um único bloqueio.

## 13. Ordem de implementação

Siga as dez etapas das regras do jogo, respeitando dependências e
integrando os documentos complementares. Cada etapa deve terminar
executável, testável e documentada. Não deixe o refinamento visual e
funcional inteiro para o final.

1\. Fundação: IDs, projetos, salvamento, desfazer, terreno, câmeras,
dia/noite e HUD.

2\. Luta e atributos: combate físico, evolução, morte, inimigo e arena.

3\. Funções: executor, editor, peças, fases, VFX, som e choque de
funções.

4\. Marcas e meditação: ensino, tomos, efeitos avançados e interações.

5\. Mundo: biomas, água, natureza editável, clima, mapa e geração.

6\. Construções e destruição: módulos, interiores, cavernas, objetos e
reconstrução.

7\. Pessoas: aparência, culturas, IA, afinidade, companheiros, sincronia
e diálogos.

8\. Sociedade: reinos, facções, exércitos, economia, animais, itens,
inventário e loot.

9\. Eventos e objetivos: missões, guerras, legado, poderes globais,
cataclismos e dimensões.

10\. Catálogo, revisão e acabamento: validar exemplos, corrigir,
otimizar, documentar e preparar entrega.

As subdivisões podem ser reorganizadas tecnicamente quando necessário,
sem eliminar requisitos. Integre renome, títulos, crônicas e nomeações
desde que seus eventos e dados estejam disponíveis.

# Parte IV \| Testes, revisão e rastreabilidade

## 14. Registro de progresso obrigatório

Mantenha PROGRESSO.md atualizado no repositório, com inventário dos
documentos, matriz de requisitos, etapas, decisões, testes, bloqueios e
próximo trabalho. Cada requisito deve ter ID, fonte, descrição,
localização no código, estado e evidência. Estados: pendente, em
implementação, implementado sem validação, validado ou bloqueado. Não
marque como validado sem evidência.

Ao terminar uma unidade coerente, salve o progresso, registre alterações
e crie um checkpoint no controle de versão, se disponível e autorizado.
Nunca sobrescreva alterações não relacionadas. Caso o contexto ou a
sessão termine, o próximo processo deve conseguir retomar pelo arquivo
de progresso sem reconstruir o planejamento.

## 15. Ciclo de qualidade de cada etapa

- Antes: releia os requisitos, verifique dependências e defina critérios
  observáveis de aceitação.

- Durante: implemente em partes pequenas; teste comportamento normal,
  limites, cancelamentos e referências inválidas.

- Depois: execute testes automatizados quando viáveis, abra o jogo e os
  editores se houver acesso ao ambiente gráfico, confira logs, capture
  evidências reais e corrija defeitos.

- Valide o fluxo completo: criar no editor, salvar, reabrir, usar no
  jogo, alterar, testar novamente. Inclua jogador e NPCs quando
  aplicável.

- Faça regressão das etapas anteriores. Não avance sobre falhas críticas
  de arquitetura ou perda de dados; registre impedimentos externos e
  prossiga apenas nas áreas independentes.

## 16. Duas revisões completas, obrigatórias

Primeira revisão: auditoria funcional e técnica. Releia todos os
documentos e compare requisito por requisito com o código e o
comportamento observado. Verifique integrações, persistência, estados de
morte e sucessão, efeitos temporais, destruição, IA, desempenho,
condições extremas e recursos órfãos. Corrija e repita os testes.

Segunda revisão: auditoria de experiência e acabamento. Percorra o jogo
como jogador e os editores como criador, sem recorrer ao código para
criar conteúdo. Revise menus, textos em português, controles, feedback,
VFX, sons, animações, clareza, consistência visual, acessibilidade e
facilidade de uso. Confira novamente cada correção e faça uma regressão
final.

Se houver acesso a screenshots, inspecione as imagens de verdade. Se não
houver, não afirme ter realizado revisão visual. A beleza e a diversão
exigem julgamento humano além de testes automatizados.

# Parte V \| Aceitação e entrega final

## 17. Cenários obrigatórios de validação

- Criar uma função por peças, testá-la em arena, salvar, aprender por
  meditação e usar com jogador e NPC; testar choque funcional e recursos
  esgotados.

- Criar Marca, aplicar em pessoa ou lugar, descontar energia e desfazer
  na morte do criador; testar sincronia e afinidade.

- Criar árvore, bioma, item, criatura, NPC e evento sem código; testar
  comportamento, variações e persistência.

- Construir e destruir uma estrutura, atualizar navegação e recarregar o
  mundo; aplicar efeitos de grande escala com consequências
  persistentes.

- Recrutar soldados, pagar ouro diário, nomear comandantes, ordenar
  ataque, defesa e saque; testar deserção, sucessão, renome e legado.

- Validar diálogo contextual com o banco enviado; testar cultura,
  testemunhas, notícias, título e continuidade após morte.

- Conferir cada poder do catálogo e cada cataclismo com registro
  individual de implementação e teste, sem código exclusivo
  desnecessário.

- Testar salvamentos, recarregamento, versões de dados, sessões
  prolongadas, configurações de qualidade e recuperação após erros.

## 18. Relatório final e entrega

Entregue o projeto executável no ambiente disponível, instruções de
execução, manual em português dos editores, controles e tutorial
inicial; inclua changelog, matriz de requisitos atualizada, relatório
dos testes, capturas reais se disponíveis, medições de desempenho e
limitações restantes. Verifique que os arquivos necessários estão
incluídos e que o jogo pode ser iniciado a partir das instruções.

Só declare o projeto finalizado quando os requisitos aplicáveis tiverem
implementação e validação registradas, não houver bloqueios críticos
conhecidos e as duas revisões tiverem sido realizadas. Caso algo impeça
a conclusão, declare precisamente o que falta, por quê e como retomar.
Não esconda falhas nem invente resultados.

## 19. Instrução final

Comece pela leitura e pelo inventário, depois execute. Continue
automaticamente entre as etapas enquanto o ambiente, as permissões e os
limites de execução permitirem. Se houver interrupção obrigatória,
preserve o checkpoint e deixe a próxima ação pronta para uma nova
sessão. Não pare voluntariamente em uma simples proposta, em um
protótipo ou após a primeira etapa.

Quero voltar da viagem e encontrar o 7 Esferas o mais completo,
integrado, bonito e jogável que seja realmente possível. Capriche nas
pequenas coisas, respeite o que foi decidido e demonstre o que funciona.
A simplicidade deve estar na utilização; a profundidade, nas
possibilidades; a qualidade, em cada detalhe.
