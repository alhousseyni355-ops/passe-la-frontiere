#!/bin/bash
# Fabrique le site du jeu, à poser sur l'écran d'accueil du téléphone : dossier docs/ du dépôt (GitHub Pages).
# À lancer après web/exporter.sh.
set -e
cd "$(dirname "$0")/.."
D=../docs; rm -rf "$D"; mkdir -p "$D"; touch "$D/.nojekyll"
cp build/web/* "$D/"; cp web/appli/icone-*.png web/appli/manifest.webmanifest "$D/"
python3 - "$D/index.html" <<'FIN'
import re, sys
f = sys.argv[1]; s = open(f, encoding="utf-8").read(); tete = open("web/appli/entete.html", encoding="utf-8").read()
assert s.count("<!--APPLI-->\n") == 1 and s.count("user-scalable=no") == 1
s = re.sub(r'<meta name="claude:search"[^>]*>\n', "", s)
s = s.replace("<!--APPLI-->\n", tete).replace("user-scalable=no", "user-scalable=no,viewport-fit=cover")
open(f, "w", encoding="utf-8").write(s)
FIN
V=$(cat "$D"/* | sha256sum | cut -c1-12)
sed "s/__VERSION__/$V/" web/appli/sw.js > "$D/sw.js"
du -sh "$D"; echo "version $V"
