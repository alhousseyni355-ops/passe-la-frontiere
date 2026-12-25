#!/bin/bash
# Fabrique la version web du jeu dans le dossier build/web.
# Il faut Godot 4.3 ou plus récent, avec les modèles d'export web installés.
#   GODOT=/chemin/vers/godot ./web/exporter.sh
set -e
cd "$(dirname "$0")/.."
G="${GODOT:-godot}"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
# On travaille sur une copie pour laisser le projet au format Godot 4.1
mkdir "$T/src" "$T/out"; cp -r project.godot export_presets.cfg icon.svg scenes scripts assets "$T/src/"
rm -rf "$T/src/assets/musique"          # sur le web, la page joue la musique elle-même
"$G" --headless --path "$T/src" --export-release Web "$T/out/index.html" < /dev/null
rm -rf build/web; mkdir -p build/web; touch build/.gdignore
# Le moteur (compressé) et le jeu sont écrits en texte (base64) : certains hébergeurs refusent les fichiers .wasm et .pck
gzip -9nc "$T/out/index.wasm" | base64 -w0 > build/web/moteur.txt
base64 -w0 "$T/out/index.pck" > build/web/jeu.txt
cp "$T/out/index.js" "$T"/out/index.audio*.js build/web/
test "$(grep -o 'window\.innerHeight' build/web/index.js | wc -l)" = 1          # le moteur demande la hauteur à la page (EPH, dans index.html)
sed -i 's/window\.innerHeight/window.EPH()/' build/web/index.js
cp web/images/* build/web/; cp assets/musique/sahel.mp3 build/web/musique.mp3
sed -e "s/__MOTEUR__/$(stat -c %s build/web/moteur.txt)/" -e "s/__JEU__/$(stat -c %s "$T/out/index.pck")/" web/index.html > build/web/index.html
ls -la build/web
