# Empire Presse

Un jeu de gestion en 3D pour téléphone tenu debout : tu diriges un groupe de presse et de télévision dans une ville africaine.
Il est fait avec Godot 4.1. Tous les noms, objets 3D, dessins et sons sont faits pour ce jeu.

## Ouvrir le jeu dans Godot

1. Installe Godot 4.1 ou une version plus récente (version normale, sans C#).
2. Clique sur « Importer » et choisis le fichier `empire-presse/project.godot`.
3. Appuie sur F5 pour jouer.

Avec Godot 4.1, il n'y a pas d'ombres portées. Avec Godot 4.4, elles apparaissent toutes seules. Le jeu est testé dans ces deux versions.

## Comment on joue

- **Construire** : touche une salle, un objet vert transparent montre la place libre, paie et il se construit. Chaque objet s'améliore 3 fois : Basique, Amélioré, Professionnel, Premium.
- **Ouvrir des salles** : il y a 12 lieux. Au début, seuls l'accueil, la rédaction et le studio sont ouverts.
- **Personnel** : chaque poste a son métier et son salaire. Un employé apprend en travaillant, tu peux aussi le former.
- **Programmes** : le JT passe à 9h30, midi et 19h. Tu choisis le grand sujet du jour et les émissions des autres heures.
- **Finances** : chaque ligne explique d'où vient l'argent et où il part.
- **Statistiques** : missions, réputation, audience.

L'équipe travaille seule : tu choisis les grands sujets, les invités et les sponsors. On ne peut pas perdre.
Une journée dure environ 5 minutes. L'équipe arrive à 6h et part à 22h, l'heure des salaires.
Le jeu se sauvegarde tout seul. Pendant ton absence, l'équipe continue 2 heures au maximum.

Les rangs : Petit studio, Studio régional (25 de réputation), Chaîne reconnue (50), Groupe média (75).

## Changer le jeu

| Je veux changer | Fichier |
|---|---|
| Les prix, salaires, heures, salles, missions, noms | `scripts/donnees.gd` |
| Les règles | `scripts/partie.gd` |
| Les murs, les portes, les tapis et les cadres | `scripts/batiment.gd` |
| La ville, la circulation, le parking | `scripts/quartier.gd` |
| Les gens dans l'immeuble, la lumière | `scripts/monde.gd` |
| Les menus | `scripts/interface.gd` |
| La caméra | `scripts/camera_jeu.gd` |
| Les barres et l'argent au-dessus des têtes | `scripts/etiquettes.gd` |
| Les objets 3D (avec Blender) | `outils/objets.py` |
| Les personnages et leurs gestes | `outils/gens.py` |

Commence par `donnees.gd` : il suffit de changer les nombres.

## Tests

```
godot --headless --path . res://tests/Test.tscn
godot --headless --path . --fixed-fps 60 res://tests/TestInterface.tscn -- 0
godot --headless --path . res://tests/TestMonde.tscn -- plan
godot --headless --path . --fixed-fps 30 res://tests/TestMonde.tscn -- 1
```

Le premier joue des parties entières. Le deuxième appuie sur les vrais boutons (0 à 3 : taille de l'écran).
Le troisième vérifie les meubles et la circulation. Le dernier vérifie que personne ne traverse un mur (1 à 4 : niveau du matériel).

## Fabriquer le jeu

Il faut Godot 4.4.1 et ses modèles d'export.

```
GODOT=/chemin/vers/godot ./web/exporter.sh        # navigateur : build/web
GODOT=/chemin/vers/godot ./android/exporter.sh    # Android : build/EmpirePresse.apk
```

La version navigateur doit être ouverte depuis un site, pas en double-cliquant sur le fichier.
Le fichier Android est signé avec une clé de test publique. Pour le Play Store, il faudra une vraie clé, secrète, rangée hors du projet.
Pour l'App Store, il faudra un Mac et un compte développeur Apple payant.

## Polices

Barlow, Barlow Condensed et Abril Fatface, sous licence SIL Open Font 1.1.
