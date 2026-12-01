#!/usr/bin/env bash
# Haalt de nieuwste versie van GitHub en start het spel.
#
#   ./start.sh                              spelen
#   ./start.sh -e                           de Godot-editor openen
#   ./start.sh --headless -- --autotest     de autotest draaien
#
# Alles wat je na ./start.sh typt, gaat ongewijzigd naar Godot.
#
# Vindt hij Godot niet? Geef dan het pad op in GODOT, bijvoorbeeld:
#   GODOT=~/Downloads/Godot_v4.7.2-stable_linux.x86_64 ./start.sh
# Zet "export GODOT=..." in je ~/.bashrc of ~/.zshrc, dan hoeft dat maar één keer.

set -euo pipefail
shopt -s nullglob
cd "$(dirname "$0")"

TESTED_VERSION="4.7"

# ------------------------------------------------------------------ 1. nieuwste versie ophalen

before=""
after=""
if command -v git >/dev/null 2>&1 && git rev-parse --git-dir >/dev/null 2>&1; then
  before=$(git rev-parse HEAD)
  echo "Nieuwste versie ophalen..."
  if ! git pull --ff-only --quiet; then
    echo "Let op: ophalen lukte niet (geen internet, of je hebt zelf dingen veranderd die botsen)." >&2
    echo "Ik start de versie die je nu hebt. Kijk met 'git status' wat er aan de hand is." >&2
  fi
  after=$(git rev-parse HEAD)
  if [ "$before" != "$after" ]; then
    echo "Nieuw sinds de vorige keer:"
    git log --format='  - %s' "$before..$after"
  else
    echo "Je hebt al de nieuwste versie."
  fi
else
  echo "Let op: dit is geen git-map (of git ontbreekt), dus ik kan niet ophalen. Ik start wat er is." >&2
fi

# ------------------------------------------------------------------ 2. Godot zoeken

godot_cmd=()

find_godot() {
  if [ -n "${GODOT:-}" ]; then
    godot_cmd=("$GODOT")
    return 0
  fi
  local name
  for name in godot godot4 Godot; do
    if command -v "$name" >/dev/null 2>&1; then
      godot_cmd=("$(command -v "$name")")
      return 0
    fi
  done
  # macOS
  local app
  for app in "/Applications/Godot.app" "$HOME/Applications/Godot.app"; do
    if [ -x "$app/Contents/MacOS/Godot" ]; then
      godot_cmd=("$app/Contents/MacOS/Godot")
      return 0
    fi
  done
  # Flatpak (Linux)
  if command -v flatpak >/dev/null 2>&1 && flatpak info org.godotengine.Godot >/dev/null 2>&1; then
    godot_cmd=(flatpak run org.godotengine.Godot)
    return 0
  fi
  # een losse download in Downloads, je thuismap of de map naast dit project; de nieuwste wint
  local found=()
  local dir
  for dir in "$HOME/Downloads" "$HOME" "$HOME/Applications" ".."; do
    found+=("$dir"/Godot_v4*_linux.x86_64 "$dir"/Godot_v4*/Godot_v4*_linux.x86_64)
    found+=("$dir"/Godot_v4*_win64_console.exe "$dir"/Godot_v4*/Godot_v4*_win64_console.exe)
  done
  local f best=""
  for f in "${found[@]}"; do
    [ -x "$f" ] || [[ "$f" == *.exe ]] || continue
    best=$(printf '%s\n%s\n' "$best" "$f" | sed '/^$/d' | sort -V | tail -n 1)
  done
  if [ -n "$best" ]; then
    godot_cmd=("$best")
    return 0
  fi
  return 1
}

if ! find_godot; then
  echo "Ik kan Godot niet vinden." >&2
  echo "Download Godot $TESTED_VERSION van https://godotengine.org/download en start dan zo:" >&2
  echo "  GODOT=/pad/naar/Godot ./start.sh" >&2
  exit 1
fi
echo "Godot: ${godot_cmd[*]}"

version=$("${godot_cmd[@]}" --version 2>/dev/null | tail -n 1 || true)
case "$version" in
  "$TESTED_VERSION".*) ;;
  "") ;;  # sommige versies printen niets; dan maar proberen
  *) echo "Let op: dit project is getest met Godot $TESTED_VERSION, jij hebt $version. Gaat het mis, pak dan $TESTED_VERSION." >&2 ;;
esac

# ------------------------------------------------------------------ 3. importeren als er iets nieuws is

# Godot moet nieuwe scripts eerst importeren, anders kent hij de klassenamen niet.
if [ ! -d .godot ] || [ "$before" != "$after" ]; then
  echo "Project importeren (eenmalig na nieuwe code, duurt een paar seconden)..."
  if ! "${godot_cmd[@]}" --headless --path . --import >/dev/null 2>&1; then
    echo "Let op: importeren gaf een fout. Ik probeer toch te starten." >&2
  fi
fi

# ------------------------------------------------------------------ 4. starten

echo "Starten..."
exec "${godot_cmd[@]}" --path . "$@"
