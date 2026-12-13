#!/usr/bin/env bash
# Instala o 7 Esferas no Linux (Linux Mint, Ubuntu e parecidos), só para o seu usuário.
#
#   wget -qO- https://raw.githubusercontent.com/Generadevde/7esferas/main/instalar_linux.sh | bash
#
# O que ele faz:
#   - instala o git, se faltar (só aí pede a senha)
#   - baixa o Godot 4.7.2 (o motor por baixo) para ~/.local/share/7esferas/godot
#   - baixa o jogo com o git para ~/.local/share/7esferas/jogo (assim o botão Atualizar funciona)
#   - cria o comando "7esferas", o atalho no menu e na área de trabalho
# Rodar de novo atualiza o jogo. Os mundos e saves ficam em ~/.local/share/godot/app_userdata
# e não são tocados.
set -e

REPO="https://github.com/Generadevde/7esferas.git"
GODOT_VER="4.7.2"
BASE="$HOME/.local/share/7esferas"
JOGO="$BASE/jogo"
GODOT_DIR="$BASE/godot"
GODOT_NOME="Godot_v${GODOT_VER}-stable_linux.x86_64"
GODOT_BIN="$GODOT_DIR/$GODOT_NOME"
GODOT_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VER}-stable/${GODOT_NOME}.zip"
GODOT_COW="$HOME/.local/share/cow-studio/godot/$GODOT_NOME"

say() { printf '\n\033[1;33m%s\033[0m\n' "$1"; }

baixar() {
	if command -v curl >/dev/null 2>&1; then
		curl -fL --progress-bar -o "$2" "$1"
	elif command -v wget >/dev/null 2>&1; then
		wget -q --show-progress -O "$2" "$1"
	else
		echo "Preciso do curl ou do wget: sudo apt install curl"; exit 1
	fi
}

extrair() {
	if command -v unzip >/dev/null 2>&1; then
		unzip -q -o "$1" -d "$2"
	else
		python3 -m zipfile -e "$1" "$2"
	fi
}

if [ "$(uname -m)" != "x86_64" ]; then
	echo "Este instalador é para computadores x86_64 (Intel ou AMD de 64 bits)."; exit 1
fi

mkdir -p "$BASE" "$GODOT_DIR" "$HOME/.local/bin" "$HOME/.local/share/applications"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# 1. o git (o botão Atualizar do jogo usa ele)
if ! command -v git >/dev/null 2>&1; then
	say "Instalando o git (pede a sua senha uma vez)…"
	sudo apt-get install -y git
fi

# 2. o Godot (só na primeira vez; se o Cow Studio já trouxe o mesmo, copia de lá)
if [ ! -x "$GODOT_BIN" ]; then
	if [ -x "$GODOT_COW" ]; then
		say "Usando o Godot ${GODOT_VER} que veio com o Cow Studio…"
		cp "$GODOT_COW" "$GODOT_BIN"
	else
		say "Baixando o Godot ${GODOT_VER} (uns 80 MB, uma vez só)…"
		baixar "$GODOT_URL" "$TMP/godot.zip"
		extrair "$TMP/godot.zip" "$GODOT_DIR"
	fi
	chmod +x "$GODOT_BIN"
fi

# 3. o jogo
if [ -d "$JOGO/.git" ]; then
	say "Atualizando o 7 Esferas…"
	git -C "$JOGO" pull --ff-only --quiet
else
	say "Baixando o 7 Esferas (uns 100 MB)…"
	rm -rf "$JOGO"
	git clone --quiet "$REPO" "$JOGO"
fi
if [ ! -f "$JOGO/project.godot" ]; then
	echo "O download do jogo veio estranho. Tente de novo."; exit 1
fi

# 4. preparar (o Godot lê modelos, sons e músicas; na primeira vez leva alguns minutos)
say "Preparando (na primeira vez leva alguns minutos)…"
"$GODOT_BIN" --headless --path "$JOGO" --import >/dev/null 2>&1 || true

# 5. o comando, o menu e a área de trabalho
cat > "$HOME/.local/bin/7esferas" <<EOF
#!/bin/sh
exec "$GODOT_BIN" --path "$JOGO" "\$@"
EOF
chmod +x "$HOME/.local/bin/7esferas"

DESKTOP_FILE="$HOME/.local/share/applications/7esferas.desktop"
cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Type=Application
Name=7 Esferas
Comment=RPG de magia e luta
Exec="$HOME/.local/bin/7esferas"
Icon=$JOGO/assets/icone.svg
Terminal=false
Categories=Game;RolePlaying;
StartupNotify=true
EOF
chmod +x "$DESKTOP_FILE"
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true

AREA="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"
if [ -d "$AREA" ]; then
	cp "$DESKTOP_FILE" "$AREA/7esferas.desktop"
	chmod +x "$AREA/7esferas.desktop"
	command -v gio >/dev/null 2>&1 && gio set "$AREA/7esferas.desktop" metadata::trusted true >/dev/null 2>&1 || true
fi

say "Pronto: 7 Esferas instalado ($(git -C "$JOGO" log -1 --format=%h))."
echo "Abra pelo menu (7 Esferas), pelo atalho na área de trabalho, ou no terminal com: 7esferas"
echo "Para atualizar, use o botão \"Atualizar\" no menu do jogo (ou rode este comando de novo)."
