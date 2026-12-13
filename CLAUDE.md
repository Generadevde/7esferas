# 7 Esferas — instruções para o Claude

RPG 3D low poly de magia e luta, em Godot 4.7.2 (GDScript). O criador é o João:
ele dá as regras, os poderes e a direção de arte; o Claude escreve todo o código.
Fale com ele em português, curto (ele lê no celular), e diga sempre o que você
decidiu sozinho.

## Antes de qualquer coisa

1. Leia `docs/PROGRESSO.md` (onde parou e o que vem agora).
2. Siga `docs/PLANO.md` (as 10 etapas) e `docs/REGRAS.md` (o que ele decidiu).
3. A especificação completa é `docs/ESPECIFICACAO.md` (o documento "New Begins"
   dele). Segue inteira, com as exceções que estão em REGRAS.md. Os
   complementos: ITENS_OBJETOS_ANIMAIS_ECONOMIA.md, CULTURAS.md,
   RENOME_FACCOES_EXERCITOS.md, IA_MUNDO_VIVO.md (IA e mundo vivo, último documento)
   e o banco de falas em importar/.
4. `docs/DIRETRIZ_MESTRA.md` diz como trabalhar enquanto ele viaja: seguir
   sozinho por todas as etapas sem pedir aprovação técnica, não inventar
   conteúdo definitivo, manter a matriz de requisitos (docs/REQUISITOS.md),
   fazer as duas revisões completas e entregar com relatório.

## Regras dele

- Não invente conteúdo do jogo (nomes de lugares, pessoas, poderes, histórias)
  sem perguntar. O catálogo de 200 poderes e os 14 cataclismos da especificação
  já são dele.
- Editores: um modo só, fáceis de entender e completos. No editor de magia pode
  ter grafo quando precisar.
- A magia é montada por peças; a ordem das peças é a senha da meditação.
- Jogador e NPC usam exatamente o mesmo corpo, os mesmos atributos e o mesmo
  executor de magia.
- Verdade funcional: só marque como feito o que foi testado rodando.

## Segurança

- Existe um token da PixelLab em `/home/claude/ext/pixellab_token`. Ele nunca
  entra no repositório. Antes de cada commit rode
  `git diff --cached | grep -c "$(cat /home/claude/ext/pixellab_token)"` — tem
  que dar 0.
- Não faça commit de imagens de referência de terceiros (prints de reels etc.).

## Commits

Identidade `Claude <noreply@anthropic.com>`. Termine a mensagem com:

```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01F2c9wuLKLcy7Lcsqujp311
```

Push: `git -c push.negotiate=true push -q origin main`.

## Como rodar

- Godot: `/usr/local/bin/godot` (4.7.2). Renderizador do projeto: Compatibility
  (o mesmo que roda aqui no xvfb, então o que a foto mostra é o que ele vê).
- Importar: `godot --headless --path . --import`
- Testes: `godot --headless --path . -s testes/rodar.gd` (tem que terminar com
  `0 falhas`).
- Fotos: `ferramentas/foto.sh <roteiro> <saida.png>` (xvfb + opengl3). Os
  roteiros ficam em `ferramentas/roteiros/`.

## Estrutura

- `nucleo/` autoloads: Registro (IDs e definições), Barramento (eventos),
  Comandos (desfazer), Projeto (mundos e saves), Relogio (tempo do mundo),
  Config (teclas e gráficos), Sons.
- `dados/` definições base em JSON (esferas, peças, magias, itens…).
- `mundo/` terreno, natureza, água, céu.
- `pessoas/` corpo, animação, controle, câmera, atributos, luta, IA.
- `bichos/` corpo por peças, bicho (uma Pessoa com outro corpo) e a mente dele.
- `magia/` executor, peças, efeitos visuais.
- `editores/` mundo, magias, eventos, pessoas, itens, sistema.
- `interface/` HUD, menus, tema.
- `testes/` testes automáticos.
- `ferramentas/` fotos e utilidades.
- `assets/` modelos (Quaternius, CC0) e sons.
