# Catálogo dos 200 poderes — matriz de situação

Gerado por `ferramentas/gerar/catalogo.py`. Nome e descrição são do catálogo da especificação; as peças e os números são
propostas editáveis no editor de magias. Nenhum poder tem script próprio: todos usam as peças genéricas.

Situação: **aprovado** = as peças fazem o que a descrição pede e o teste de arena (`testes/teste_catalogo.gd`) passou;
**parcial** = funciona e foi testado, mas uma parte da descrição precisa de uma peça ou sistema que ainda não existe (está na nota);
**bloqueado** = a parte principal depende de algo que não existe (ou de conteúdo do criador); existe um preset simples no lugar.

Total: 112 aprovados, 77 parciais, 11 bloqueados.

Cena de teste: arena vazia, quem lança diante de dois bonecos a 8 m (um com o mesmo corpo de NPC). Resultado esperado: a magia
termina sem erro e faz o efeito da peça principal (dano, cura, marca, barreira, invocação, tempo ou deslocamento). Medição: o teste
registra dano total, cura total e duração.

| Nº | ID | Nome | Esfera | Tipo | Peças | Situação | Nota |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 001 | espadas_do_sentinela | Espadas do Sentinela | energia | funcao | orbitais | aprovado | já existia (etapas 3 e 4) |
| 002 | lanca_solar | Lança Solar | energia | funcao | condensar, lancar | aprovado | já existia (etapas 3 e 4) |
| 003 | pulso_arcano | Pulso Arcano | energia | funcao | onda | aprovado | já existia (etapas 3 e 4) |
| 004 | relampago_em_cadeia | Relâmpago em Cadeia | energia | funcao | corrente | aprovado | já existia (etapas 3 e 4) |
| 005 | barreira_prismatica | Barreira Prismática | energia | funcao | barreira | aprovado | já existia (etapas 3 e 4) |
| 006 | muralha_de_luz | Muralha de Luz | energia | funcao | barreira | parcial | a parede bloqueia todos; passagem só de aliados ainda não existe |
| 007 | flechas_autonomas | Flechas Autônomas | energia | funcao | orbitais | parcial | perseguem o inimigo mais perto; a marcação manual de alvos ainda não existe |
| 008 | olho_do_sol | Olho do Sol | energia | funcao | feixe | aprovado | já existia (etapas 3 e 4) |
| 009 | estrela_cadente | Estrela Cadente | energia | funcao | lancar, explodir, lancar | aprovado | já existia (etapas 3 e 4) |
| 010 | eclipse_negro | Eclipse Negro | energia | funcao | ambiente, marcar | aprovado | já existia (etapas 3 e 4) |
| 011 | lamina_fotonica | Lâmina Fotônica | energia | marca | marcar | aprovado |  |
| 012 | escudo_de_absorcao | Escudo de Absorção | energia | funcao | barreira | aprovado | já existia (etapas 3 e 4) |
| 013 | descarga_de_sobrecarga | Descarga de Sobrecarga | energia | funcao | condensar, explodir | aprovado | já existia (etapas 3 e 4) |
| 014 | prisma_divisor | Prisma Divisor | energia | funcao | condensar, feixe, feixe, feixe | parcial | os três feixes saem do prisma na direção da mira; abrir em leque precisa de um ângulo por feixe |
| 015 | aneis_de_repulsao | Anéis de Repulsão | energia | funcao | onda, onda, onda | aprovado | já existia (etapas 3 e 4) |
| 016 | farol_vivo | Farol Vivo | energia | funcao | orbitais | parcial | a luz acompanha; revelar ocultos depende de um sistema de furtividade que ainda não existe |
| 017 | corte_de_sombra | Corte de Sombra | energia | funcao | lancar, explodir | aprovado |  |
| 018 | trovao_ascendente | Trovão Ascendente | energia | funcao | esperar, feixe, corrente | parcial | o pilar sai do chão na mira e salta para os vizinhos; vários pilares de uma vez pedem marcação de alvos |
| 019 | manto_de_fotons | Manto de Fótons | energia | funcao | efeito, ambiente | parcial | ainda não há visibilidade reduzida para a IA |
| 020 | rede_voltaica | Rede Voltaica | energia | funcao | campo | parcial | área com descarga; as quatro linhas entre nós ainda são um campo único |
| 021 | selo_luminoso | Selo Luminoso | energia | funcao | barreira, explodir | parcial | protege quem lança; marcar um aliado pede alvo aliado na barreira |
| 022 | orbe_de_vigilia | Orbe de Vigília | energia | funcao | orbitais | aprovado |  |
| 023 | chicote_de_plasma | Chicote de Plasma | energia | funcao | feixe | aprovado |  |
| 024 | canhao_de_aurora | Canhão de Aurora | energia | funcao | condensar, feixe | aprovado | já existia (etapas 3 e 4) |
| 025 | reflexo_radiante | Reflexo Radiante | energia | funcao | barreira | aprovado | já existia (etapas 3 e 4) |
| 026 | mare_de_escuridao | Maré de Escuridão | energia | funcao | onda, ambiente | aprovado |  |
| 027 | fusao_de_nucleos | Fusão de Núcleos | energia | funcao | condensar, condensar, condensar, lancar, explodir | aprovado |  |
| 028 | chuva_de_fagulhas | Chuva de Fagulhas | energia | funcao | lancar | aprovado | já existia (etapas 3 e 4) |
| 029 | constelacao_guardia | Constelação Guardiã | energia | funcao | orbitais, barreira | parcial | interceptar ataques usa a barreira; as estrelas atacam quem chega perto |
| 030 | coroa_do_alvorecer | Coroa do Alvorecer | energia | funcao | condensar, onda, ambiente | aprovado |  |
| 031 | bola_de_fogo | Bola de Fogo | materia | funcao | condensar, lancar, explodir | aprovado | já existia (etapas 3 e 4) |
| 032 | chuva_de_meteoros | Chuva de Meteoros | materia | funcao | lancar, explodir | aprovado | já existia (etapas 3 e 4) |
| 033 | lancas_de_gelo | Lanças de Gelo | materia | funcao | esperar, explodir | aprovado |  |
| 034 | muralha_de_pedra | Muralha de Pedra | materia | funcao | barreira | parcial | bloqueia a passagem; a navegação dos NPCs ainda não desvia dela |
| 035 | prisao_glacial | Prisão Glacial | materia | funcao | lancar, campo | aprovado |  |
| 036 | rio_ascendente | Rio Ascendente | materia | funcao | onda | aprovado |  |
| 037 | armadura_de_granito | Armadura de Granito | materia | marca | marcar | aprovado |  |
| 038 | punhos_de_magma | Punhos de Magma | materia | marca | marcar | aprovado |  |
| 039 | tempestade_de_areia | Tempestade de Areia | materia | funcao | campo, ambiente | parcial | desgaste e lentidão; visibilidade da IA ainda não muda |
| 040 | ponte_de_cristal | Ponte de Cristal | materia | funcao | barreira | bloqueado | precisa de peça que crie chão andável entre duas superfícies; por ora é um painel de cristal |
| 041 | serpente_de_agua | Serpente de Água | materia | funcao | lancar, lancar | aprovado |  |
| 042 | mare_congelante | Maré Congelante | materia | funcao | onda | aprovado |  |
| 043 | espadas_de_gelo | Espadas de Gelo | materia | funcao | orbitais | aprovado |  |
| 044 | coluna_de_chamas | Coluna de Chamas | materia | funcao | esperar, campo, feixe | aprovado |  |
| 045 | terremoto_local | Terremoto Local | materia | funcao | onda, onda, onda | aprovado | já existia (etapas 3 e 4) |
| 046 | caverna_instantanea | Caverna Instantânea | materia | funcao | explodir | parcial | cava o terreno; validar entrada e suporte ainda não acontece |
| 047 | maos_de_argila | Mãos de Argila | materia | funcao | campo | aprovado |  |
| 048 | arco_de_metal | Arco de Metal | materia | funcao | lancar | parcial | as flechas saem da mão; o arco visível ainda não é invocado |
| 049 | prisao_de_vidro | Prisão de Vidro | materia | funcao | barreira | aprovado |  |
| 050 | avalanche | Avalanche | materia | funcao | lancar, explodir | parcial | cai na área mirada; seguir a encosta ainda não acontece |
| 051 | lotus_de_fogo | Lótus de Fogo | materia | funcao | condensar, onda, onda, onda | aprovado |  |
| 052 | escada_de_pedra | Escada de Pedra | materia | funcao | barreira | bloqueado | precisa de peça que crie degraus andáveis com caminho para a IA |
| 053 | nevoa_de_vapor | Névoa de Vapor | materia | funcao | ambiente, campo | parcial | esconde e confunde; converter água de verdade ainda não acontece |
| 054 | martelo_vulcanico | Martelo Vulcânico | materia | funcao | condensar, avancar, explodir | aprovado |  |
| 055 | cupula_de_agua | Cúpula de Água | materia | funcao | campo | aprovado |  |
| 056 | correntes_de_ferro | Correntes de Ferro | materia | funcao | lancar, campo | aprovado |  |
| 057 | fragmentacao_mineral | Fragmentação Mineral | materia | funcao | explodir | parcial | quebra o que é destrutível; loot da pedra vem das regras de quebrar pedra |
| 058 | caminho_de_geada | Caminho de Geada | materia | funcao | campo, efeito | parcial | o campo fica onde foi lançado; a trilha que segue o corpo precisa de origem móvel |
| 059 | jardim_de_cristais | Jardim de Cristais | materia | funcao | orbitais, barreira | aprovado |  |
| 060 | fortaleza_emergente | Fortaleza Emergente | materia | funcao | barreira, barreira | bloqueado | montar um prefab de verdade precisa de peça que construa (existe no editor e no gerador de vila, não numa magia) |
| 061 | toque_restaurador | Toque Restaurador | vida | funcao | efeito | aprovado | já existia (etapas 3 e 4) |
| 062 | circulo_de_regeneracao | Círculo de Regeneração | vida | funcao | campo | aprovado | já existia (etapas 3 e 4) |
| 063 | drenagem_vital | Drenagem Vital | vida | funcao | feixe, efeito | aprovado |  |
| 064 | veneno_progressivo | Veneno Progressivo | vida | funcao | lancar | aprovado | já existia (etapas 3 e 4) |
| 065 | antidoto_universal | Antídoto Universal | vida | funcao | efeito | aprovado | já existia (etapas 3 e 4) |
| 066 | mutacao_predatoria | Mutação Predatória | vida | marca | marcar | parcial | o corpo cresce e muda os atributos; trocar o modelo por um bicho depende do corpo de bicho para pessoas |
| 067 | pele_de_espinhos | Pele de Espinhos | vida | marca | marcar | parcial | responde com um pulso; devolver a fração exata do dano precisa de efeito de reflexo |
| 068 | semente_curativa | Semente Curativa | vida | funcao | condensar, campo | aprovado |  |
| 069 | asas_organicas | Asas Orgânicas | vida | marca | marcar | parcial | voo para pessoas ainda não existe (os bichos voam); por ora dá velocidade e agilidade |
| 070 | regeneracao_de_membros | Regeneração de Membros | vida | funcao | efeito | bloqueado | o corpo ainda não tem membros separados para restaurar; cura e regeneração no lugar |
| 071 | aura_de_fertilidade | Aura de Fertilidade | vida | funcao | campo | parcial | acelerar plantas é operação do poder global (crescimento); aqui é a aura |
| 072 | esporos_sonolentos | Esporos Sonolentos | vida | funcao | lancar, campo | aprovado |  |
| 073 | marca_da_decadencia | Marca da Decadência | vida | funcao | lancar, efeito | aprovado |  |
| 074 | pacto_de_sangue | Pacto de Sangue | vida | funcao | efeito, efeito | parcial | o preço é vida máxima por um tempo (o custo em vida direto ainda não é parâmetro) |
| 075 | vinculo_vital | Vínculo Vital | vida | marca | marcar | parcial | dividir o dano entre os vinculados ainda não existe; dá defesa e regeneração ao grupo |
| 076 | ressurreicao | Ressurreição | vida | funcao | efeito | parcial | levanta quem está caído e cura; morto de verdade não volta (regra de morte do jogo) |
| 077 | enxame_simbiotico | Enxame Simbiótico | vida | funcao | invocar | parcial | os organismos lutam; interceptar o dano pede peça de guarda-costas |
| 078 | raizes_famintas | Raízes Famintas | vida | funcao | campo | aprovado | já existia (etapas 3 e 4) |
| 079 | forma_microscopica | Forma Microscópica | vida | marca | marcar | aprovado |  |
| 080 | adaptacao_elemental | Adaptação Elemental | vida | marca | marcar | parcial | acumula defesa a cada golpe; separar por tipo de dano ainda não acontece |
| 081 | pulso_de_purificacao | Pulso de Purificação | vida | funcao | onda, efeito | aprovado |  |
| 082 | coracao_reserva | Coração Reserva | vida | marca | marcar | aprovado |  |
| 083 | febre_mutagenica | Febre Mutagênica | vida | funcao | lancar, efeito, efeito | aprovado |  |
| 084 | sacrificio_verde | Sacrifício Verde | vida | funcao | campo | parcial | consumir uma planta marcada do mundo ainda não acontece; cura em volta |
| 085 | parasita_arcano | Parasita Arcano | vida | funcao | lancar, efeito, efeito | aprovado |  |
| 086 | morte_silenciosa | Morte Silenciosa | vida | funcao | lancar, explodir | parcial | o golpe final forte; o limiar de vida do alvo ainda não é condição de peça |
| 087 | renascimento_floral | Renascimento Floral | vida | marca | marcar | parcial | renasce na hora; a flor com atraso ainda não aparece |
| 088 | evolucao_quimerica | Evolução Quimérica | vida | marca | marcar | parcial | garras, carapaça e asas entram como atributos; escolher as partes pede tela própria |
| 089 | erguer_esqueleto | Erguer Esqueleto | ancestralidade | funcao | invocar | parcial | levanta um guerreiro no ponto; usar o cadáver de verdade ainda não acontece |
| 090 | guardiao_ancestral | Guardião Ancestral | ancestralidade | funcao | condensar, invocar | aprovado | já existia (etapas 3 e 4) |
| 091 | exercito_dos_tumulos | Exército dos Túmulos | ancestralidade | funcao | invocar, esperar, invocar | aprovado |  |
| 092 | visao_falsa | Visão Falsa | ancestralidade | funcao | invocar | parcial | todos veem a ilusão; a máscara por observador ainda não existe |
| 093 | labirinto_mental | Labirinto Mental | ancestralidade | funcao | lancar, campo | aprovado |  |
| 094 | comando_do_soberano | Comando do Soberano | ancestralidade | funcao | condensar, efeito | aprovado | já existia (etapas 3 e 4) |
| 095 | sussurro_do_medo | Sussurro do Medo | ancestralidade | funcao | onda | aprovado | já existia (etapas 3 e 4) |
| 096 | provocacao_espectral | Provocação Espectral | ancestralidade | funcao | invocar, campo | aprovado |  |
| 097 | copia_ilusoria | Cópia Ilusória | ancestralidade | funcao | invocar | aprovado | já existia (etapas 3 e 4) |
| 098 | possessao | Possessão | ancestralidade | funcao | lancar | parcial | o alvo luta do seu lado; passar o controle do jogador para outro corpo ainda não existe |
| 099 | conselho_dos_mortos | Conselho dos Mortos | ancestralidade | funcao | invocar | bloqueado | revelar um fato escrito pelo criador precisa dos fatos dele e de diálogo com o espírito |
| 100 | correntes_da_alma | Correntes da Alma | ancestralidade | funcao | lancar, campo | aprovado |  |
| 101 | manto_do_esquecimento | Manto do Esquecimento | ancestralidade | funcao | efeito, campo | parcial | confunde quem está perto; esquecer quem você é pede ligação com a memória dos NPCs |
| 102 | grito_dos_ancestrais | Grito dos Ancestrais | ancestralidade | funcao | onda, anular | aprovado |  |
| 103 | ritual_de_familiar | Ritual de Familiar | ancestralidade | funcao | invocar | aprovado |  |
| 104 | olhar_hipnotico | Olhar Hipnótico | ancestralidade | funcao | feixe | aprovado |  |
| 105 | troca_de_lealdade | Troca de Lealdade | ancestralidade | funcao | lancar, efeito | parcial | o lado muda por um tempo e volta; a facção registrada não muda |
| 106 | espelho_de_pesadelos | Espelho de Pesadelos | ancestralidade | funcao | campo, efeito | parcial | medo e menos precisão; a ilusão diferente para cada um ainda não existe |
| 107 | muralha_de_espiritos | Muralha de Espíritos | ancestralidade | funcao | invocar, barreira | aprovado |  |
| 108 | cacador_espectral | Caçador Espectral | ancestralidade | funcao | invocar | aprovado |  |
| 109 | memoria_emprestada | Memória Emprestada | ancestralidade | funcao | lancar | bloqueado | dar a um NPC um fato ou objetivo do criador precisa dos fatos dele e de uma peça de memória |
| 110 | silencio_mental | Silêncio Mental | ancestralidade | funcao | lancar | aprovado | já existia (etapas 3 e 4) |
| 111 | chamado_da_linhagem | Chamado da Linhagem | ancestralidade | funcao | invocar | parcial | traz cópias do próprio sangue; variar por espécie depende de outras espécies jogáveis |
| 112 | marcha_dos_insepultos | Marcha dos Insepultos | ancestralidade | funcao | invocar | parcial | defendem o ponto; seguir uma rota pede peça de caminho |
| 113 | vigilia_das_almas | Vigília das Almas | ancestralidade | funcao | invocar | parcial | os espíritos guardam e lutam; avisar os guardas por evento ainda não acontece |
| 114 | sonho_compartilhado | Sonho Compartilhado | ancestralidade | funcao | campo, ambiente | parcial | todos dormem juntos; a cena ilusória ainda não existe |
| 115 | tribunal_espectral | Tribunal Espectral | ancestralidade | funcao | invocar | bloqueado | interrogar por árvore de diálogo precisa de diálogo escrito pelo criador |
| 116 | rei_dos_espectros | Rei dos Espectros | ancestralidade | funcao | invocar | parcial | aparece um espectro forte; consumir as invocações que já estão em campo ainda não acontece |
| 117 | marca_do_dragao | Marca do Dragão | peculiaridade | marca | marcar | aprovado | já existia (etapas 3 e 4) |
| 118 | marca_da_fenix | Marca da Fênix | peculiaridade | marca | marcar | aprovado | já existia (etapas 3 e 4) |
| 119 | punho_do_eco | Punho do Eco | peculiaridade | marca | marcar | parcial | um em cada três golpes (na média) volta com atraso |
| 120 | pele_de_espelho | Pele de Espelho | peculiaridade | marca | marcar | aprovado | já existia (etapas 3 e 4) |
| 121 | olho_do_duelista | Olho do Duelista | peculiaridade | funcao | lancar, efeito | aprovado |  |
| 122 | juramento_do_colosso | Juramento do Colosso | peculiaridade | marca | marcar | aprovado |  |
| 123 | marca_da_lua_partida | Marca da Lua Partida | peculiaridade | marca | marcar | parcial | de noite um conjunto; o segundo conjunto de dia pede duas condições por marca |
| 124 | fome_de_magia | Fome de Magia | peculiaridade | marca | marcar | aprovado |  |
| 125 | passo_do_fantasma | Passo do Fantasma | peculiaridade | marca | marcar | aprovado |  |
| 126 | coracao_de_relogio | Coração de Relógio | peculiaridade | marca | marcar | aprovado |  |
| 127 | marca_do_abismo | Marca do Abismo | peculiaridade | marca | marcar | aprovado |  |
| 128 | braco_de_cristal_vivo | Braço de Cristal Vivo | peculiaridade | marca | marcar | parcial | crescer com cura ainda não é gatilho de marca |
| 129 | rei_das_correntes | Rei das Correntes | peculiaridade | marca | marcar | aprovado |  |
| 130 | sangue_solar | Sangue Solar | peculiaridade | funcao | efeito, feixe | parcial | paga com vida máxima por um tempo; a cura interromper a carga ainda não acontece |
| 131 | olho_da_troca | Olho da Troca | peculiaridade | funcao | trocar | parcial | troca você com o alvo; trocar dois alvos entre si pede marcar dois |
| 132 | marca_do_silencio | Marca do Silêncio | peculiaridade | marca | marcar | parcial | força em combate; crescer enquanto não usa magia pede condição própria |
| 133 | pacto_do_cacador | Pacto do Caçador | peculiaridade | marca | marcar | parcial | acumula a cada vitória; escolher a espécie ainda não filtra |
| 134 | pele_camaleonica | Pele Camaleônica | peculiaridade | funcao | efeito, ambiente | parcial | detecção da IA ainda não muda com a aparência |
| 135 | espada_de_juramento | Espada de Juramento | peculiaridade | funcao | orbitais, efeito | aprovado |  |
| 136 | marca_do_gigante | Marca do Gigante | peculiaridade | marca | marcar | aprovado |  |
| 137 | coroa_dos_sete_selos | Coroa dos Sete Selos | peculiaridade | marca | marcar | parcial | sete cargas que somam; efeitos diferentes por ordem de ativação pedem uma tabela de selos |
| 138 | divida_de_dor | Dívida de Dor | peculiaridade | marca | marcar, efeito | parcial | aguenta agora e fica fraco depois; o saldo exato do dano adiado ainda não é guardado |
| 139 | voto_do_guardiao | Voto do Guardião | peculiaridade | marca | marcar, avancar | parcial | protege o aliado; teleportar sozinho quando ele estiver em perigo pede gatilho do aliado |
| 140 | ladrao_de_assinaturas | Ladrão de Assinaturas | peculiaridade | funcao | lancar, anular | parcial | tira as marcas do alvo; copiar o poder dele pede uma peça de cópia |
| 141 | marca_da_cacada_infinita | Marca da Caçada Infinita | peculiaridade | marca | marcar | aprovado |  |
| 142 | armadura_de_sombras_vivas | Armadura de Sombras Vivas | peculiaridade | funcao | barreira, efeito | aprovado |  |
| 143 | danca_das_armas | Dança das Armas | peculiaridade | funcao | orbitais, orbitais | aprovado |  |
| 144 | nome_proibido | Nome Proibido | peculiaridade | marca | marcar | bloqueado | ativar por uma palavra dita no diálogo precisa da palavra do criador e de gatilho de diálogo |
| 145 | teleporte_ocular | Teleporte Ocular | espaco | funcao | condensar, avancar | aprovado | já existia (etapas 3 e 4) |
| 146 | buraco_negro | Buraco Negro | espaco | funcao | condensar, campo, explodir | aprovado | já existia (etapas 3 e 4) |
| 147 | portal_gemeo | Portal Gêmeo | espaco | funcao | portal | aprovado | já existia (etapas 3 e 4) |
| 148 | troca_instantanea | Troca Instantânea | espaco | funcao | trocar | aprovado | já existia (etapas 3 e 4) |
| 149 | gravidade_invertida | Gravidade Invertida | espaco | funcao | gravidade | aprovado | já existia (etapas 3 e 4) |
| 150 | passo_dimensional | Passo Dimensional | espaco | funcao | portal, avancar | parcial | some e reaparece à frente; ir para a dimensão de verdade é ação de evento (portal) e do poder global |
| 151 | corte_espacial | Corte Espacial | espaco | funcao | feixe | aprovado | já existia (etapas 3 e 4) |
| 152 | prisao_de_distancia | Prisão de Distância | espaco | funcao | campo | aprovado |  |
| 153 | orbita_forcada | Órbita Forçada | espaco | funcao | gravidade, orbitais | parcial | puxa para o centro com esferas girando; trajetória orbital exata ainda não acontece |
| 154 | mao_distante | Mão Distante | espaco | funcao | lancar | parcial | puxa o que acerta; usar objetos (portas, alavancas) de longe pede ligação com interagir |
| 155 | encurtar_caminho | Encurtar Caminho | espaco | funcao | portal | aprovado |  |
| 156 | gravidade_lateral | Gravidade Lateral | espaco | funcao | campo | parcial | empurra para fora do centro; uma direção fixa pede vetor na peça |
| 157 | bolsao_dimensional | Bolsão Dimensional | espaco | funcao | condensar | bloqueado | guardar itens num inventário à parte pede peça de inventário |
| 158 | devolver_ao_ponto | Devolver ao Ponto | espaco | funcao | esperar, tempo | parcial | usa o retrato da peça Tempo (volta posição); a coordenada guardada para usar depois pede carga na marca |
| 159 | ruptura_do_horizonte | Ruptura do Horizonte | espaco | funcao | portal, portal | aprovado |  |
| 160 | pressao_gravitacional | Pressão Gravitacional | espaco | funcao | gravidade | aprovado | já existia (etapas 3 e 4) |
| 161 | repulsor_de_massa | Repulsor de Massa | espaco | funcao | campo | aprovado | já existia (etapas 3 e 4) |
| 162 | sala_impossivel | Sala Impossível | espaco | funcao | campo, tempo | parcial | prende o alvo numa cúpula; a arena em outra dimensão é ação de evento |
| 163 | prisma_de_direcoes | Prisma de Direções | espaco | funcao | barreira | parcial | devolve os projéteis; mandar para outra direção pede ângulo na barreira |
| 164 | fenda_de_extracao | Fenda de Extração | espaco | funcao | lancar | aprovado |  |
| 165 | ancora_espacial | Âncora Espacial | espaco | funcao | anular, campo | parcial | anula e prende; bloquear teleporte dos outros pede uma regra de área |
| 166 | chuva_de_portais | Chuva de Portais | espaco | funcao | lancar, explodir | aprovado |  |
| 167 | satelite_gravitacional | Satélite Gravitacional | espaco | funcao | lancar, gravidade | aprovado |  |
| 168 | dobra_de_escala | Dobra de Escala | espaco | marca | marcar | aprovado |  |
| 169 | corredor_espelhado | Corredor Espelhado | espaco | funcao | portal | parcial | liga dois pontos perto; entre regiões e dimensões é o portal de evento |
| 170 | salto_coletivo | Salto Coletivo | espaco | funcao | avancar, efeito | parcial | você salta e os aliados ganham pressa; levar o grupo pede teleporte em área |
| 171 | colapso_de_dimensao | Colapso de Dimensão | espaco | funcao | gravidade, explodir | parcial | o colapso visual e o dano; encerrar uma dimensão de verdade é do poder global |
| 172 | constelacao_de_singularidades | Constelação de Singularidades | espaco | funcao | gravidade, orbitais | aprovado |  |
| 173 | prisao_temporal | Prisão Temporal | tempo | funcao | tempo | aprovado | já existia (etapas 3 e 4) |
| 174 | retorno_de_dez_segundos | Retorno de Dez Segundos | tempo | funcao | tempo | aprovado | já existia (etapas 3 e 4) |
| 175 | ataque_do_amanha | Ataque do Amanhã | tempo | funcao | esperar, explodir | aprovado | já existia (etapas 3 e 4) |
| 176 | guerreiro_do_futuro | Guerreiro do Futuro | tempo | funcao | invocar | parcial | aparece uma cópia sua; um guerreiro escrito pelo criador entra pelo modelo de pessoa |
| 177 | ecos_de_batalha | Ecos de Batalha | tempo | funcao | tempo, invocar | parcial | grava e chama ecos que lutam; repetir exatamente o que foi gravado pede replay de ações |
| 178 | desfazer_ataque | Desfazer Ataque | tempo | funcao | tempo, efeito | parcial | volta o próprio corpo e cura; desfazer só um golpe registrado pede histórico de dano |
| 179 | aceleracao_pessoal | Aceleração Pessoal | tempo | funcao | tempo | aprovado | já existia (etapas 3 e 4) |
| 180 | velhice_subita | Velhice Súbita | tempo | funcao | lancar, efeito, efeito | aprovado |  |
| 181 | campo_de_lentidao | Campo de Lentidão | tempo | funcao | tempo | aprovado | já existia (etapas 3 e 4) |
| 182 | projeteis_suspensos | Projéteis Suspensos | tempo | funcao | tempo | aprovado |  |
| 183 | golpe_repetido | Golpe Repetido | tempo | marca | marcar | aprovado |  |
| 184 | relogio_quebrado | Relógio Quebrado | tempo | funcao | tempo, tempo, tempo | aprovado |  |
| 185 | atrasar_ferimento | Atrasar Ferimento | tempo | marca | marcar, efeito | parcial | aguenta agora e não regenera depois; o saldo exato do dano adiado ainda não é guardado |
| 186 | escudo_de_instantes | Escudo de Instantes | tempo | marca | marcar | aprovado |  |
| 187 | futuro_condicional | Futuro Condicional | tempo | funcao | esperar, explodir | parcial | dispara no prazo; conferir se o alvo ainda está lá pede condição de lugar na peça |
| 188 | passado_fantasma | Passado Fantasma | tempo | funcao | invocar | parcial | deixa um eco no lugar; refazer o caminho gravado pede replay de movimento |
| 189 | rejuvenescimento | Rejuvenescimento | tempo | funcao | efeito | aprovado |  |
| 190 | adiantamento_da_colheita | Adiantamento da Colheita | tempo | funcao | campo | bloqueado | avançar plantas e produção pede peça ligada ao crescimento (existe no poder global) |
| 191 | pausa_da_maldicao | Pausa da Maldição | tempo | funcao | campo, efeito | parcial | limpa e protege; pausar o relógio de cada estado pede tempo por estado |
| 192 | relampago_atrasado | Relâmpago Atrasado | tempo | funcao | condensar, explodir | aprovado | já existia (etapas 3 e 4) |
| 193 | duelo_fora_do_tempo | Duelo Fora do Tempo | tempo | funcao | tempo, tempo | parcial | o mundo quase para e você continua; manter o alvo também ativo pede escolher quem fica de fora |
| 194 | ciclo_de_cinco_instantes | Ciclo de Cinco Instantes | tempo | funcao | tempo, invocar | parcial | cinco ecos de uma vez; repetir cinco vezes o trecho pede replay |
| 195 | memoria_do_ferreiro | Memória do Ferreiro | tempo | funcao | invocar | bloqueado | a cena do artesão é conteúdo do criador |
| 196 | transcendencia_temporal | Transcendência Temporal | tempo | funcao | tempo, efeito, explodir | parcial | sem barra de fúria ainda: custa energia |
| 197 | relogio_da_ruina | Relógio da Ruína | tempo | funcao | explodir | parcial | desgasta o que é destrutível na hora; as fases de ruína pedem relógio por construção |
| 198 | intervalo_roubado | Intervalo Roubado | tempo | funcao | efeito | parcial | mais energia por um tempo; diminuir a recarga de uma magia escolhida pede peça de recarga |
| 199 | exercito_de_ecos | Exército de Ecos | tempo | funcao | invocar, esperar, invocar | parcial | ecos em ondas; de batalhas passadas de verdade pede a crônica de lutas |
| 200 | ultimo_segundo | Último Segundo | tempo | marca | marcar | aprovado |  |
