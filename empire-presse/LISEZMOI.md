# Empire Presse

Un jeu de gestion en 3D pour téléphone tenu debout : tu diriges un groupe de presse et de télévision dans une grande ville aux airs de Paris.
Il est fait avec Godot 4.1. Tous les noms, objets 3D, dessins et sons sont faits pour ce jeu.

## Ouvrir le jeu dans Godot

1. Installe Godot 4.1 ou une version plus récente (version normale, sans C#).
2. Clique sur « Importer » et choisis le fichier `empire-presse/project.godot`.
3. Appuie sur F5 pour jouer.

Avec Godot 4.1, il n'y a pas d'ombres portées. Avec Godot 4.4, elles apparaissent toutes seules. Le jeu est testé dans ces deux versions.

## Comment on joue

- **Le guide** : au début, le studio est vide. Une main montre où toucher : le bureau, la caméra, puis le journaliste, le caméraman et le reporter. L'horloge attend la fin du guide.
- **Construire** : toutes les salles sont ouvertes, avec un premier matériel. Touche une salle : un objet vert transparent montre la place libre. Le reste du matériel se débloque au fur et à mesure. Chaque objet s'améliore 3 fois : Basique, Amélioré, Professionnel, Premium.
- **Recruter** : chaque poste a son métier et son salaire. Un employé apprend en travaillant, tu peux aussi le former.
- **Programmes** : le JT passe à 9h30, midi et 19h, et dure 2 heures. Les débats et les émissions ont leur propre studio.
- **Finances** : l'argent arrive à chaque heure du jeu. Chaque ligne explique d'où il vient et où il part.
- **Statistiques** : missions, réputation, audience.

Une minute du jeu dure une vraie seconde. Il n'y a ni pause, ni accélération.
L'équipe arrive à 6h et part à 22h, l'heure des salaires. La nuit, tout est à zéro : on ne gagne rien et on ne perd rien.
Les journalistes (en veste) et les caméramans (en gilet orange) prennent le petit déjeuner en salle de pause. Ils y retournent après chaque journal.
Les reporters viennent seulement quand on les envoie sur le terrain (bouton micro vert). Au retour, ils écrivent, puis donnent leur travail aux imprimeurs.
Des clients proposent des marchés : si tu acceptes, tes reporters font la mission et tu es payé à leur retour.
On ne peut pas perdre. Le jeu se sauvegarde tout seul. Pendant ton absence, l'équipe continue 2 heures au maximum.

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
| Les immeubles et la ville en 3D (avec Blender) | `outils/ville.py` |
| Les images des écrans du studio | `outils/reportages.py` |

Commence par `donnees.gd` : il suffit de changer les nombres.

## Tests

```
godot --headless --path . res://tests/Test.tscn
godot --headless --path . --fixed-fps 60 res://tests/TestInterface.tscn -- 0
godot --headless --path . res://tests/TestMonde.tscn -- plan
godot --headless --path . --fixed-fps 30 res://tests/TestMonde.tscn -- 1 9.5
```

Le premier joue des parties entières. Le deuxième suit la main du guide et appuie sur les vrais boutons (0 à 3 : taille de l'écran).
Le troisième vérifie les meubles et la circulation. Le dernier vérifie que personne ne traverse un mur ou un meuble (niveau du matériel de 1 à 4, puis heure de départ).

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
