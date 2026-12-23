#!/bin/bash
# Fabrique le fichier Android du jeu : build/EmpirePresse.apk
# Il faut Godot 4.4, ses modèles d'export Android, Java 17 ou plus, apksigner et zipalign (réglés dans l'éditeur de Godot).
#   GODOT=/chemin/vers/godot ./android/exporter.sh
# La clé « essai » est une clé de test publique, comme la clé « debug » d'Android :
# pour le Play Store, il faudra une vraie clé, secrète, rangée hors du projet.
set -e
cd "$(dirname "$0")/.."
G="${GODOT:-godot}"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
cp -r project.godot export_presets.cfg icon.svg scenes scripts assets "$T/"     # copie : le projet reste au format Godot 4.1
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="${CLE:-$PWD/android/essai.keystore}" GODOT_ANDROID_KEYSTORE_RELEASE_USER="${CLE_NOM:-androiddebugkey}" GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${CLE_MOT_DE_PASSE:-android}"
mkdir -p build; touch build/.gdignore
"$G" --headless --path "$T" --import < /dev/null > /dev/null 2>&1 || true
"$G" --headless --path "$T" --export-release Android "$T/jeu.apk" < /dev/null
mv "$T/jeu.apk" build/EmpirePresse.apk
ls -la build/EmpirePresse.apk
