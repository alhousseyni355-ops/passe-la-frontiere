# Empire Presse

Un jeu de gestion en 3D pour téléphone tenu debout : tu diriges un groupe de presse et de télévision dans une grande ville aux airs de Paris.
Il est fait avec Godot 4.1. Tous les noms, objets 3D, dessins et bruitages sont faits pour ce jeu. La musique de fond vient de la vidéo « Under the Sahel Sky ».

## Ouvrir le jeu dans Godot

1. Installe Godot 4.1 ou une version plus récente (version normale, sans C#).
2. Clique sur « Importer » et choisis le fichier `empire-presse/project.godot`.
3. Appuie sur F5 pour jouer.

Avec Godot 4.1, il n'y a pas d'ombres portées. Avec Godot 4.4, elles apparaissent toutes seules. Le jeu est testé dans ces deux versions.

## Comment on joue

- **Le guide** : au début, le studio est vide. Une main montre où toucher : le bureau, la caméra, puis le journaliste, le caméraman et le reporter. L'horloge attend la fin du guide. Après la dernière étape, Awa dit au revoir et ne revient plus.
- **Construire** : toutes les salles sont ouvertes, avec un premier matériel. Touche une salle : un objet vert transparent montre la place libre. Le reste du matériel se débloque au fur et à mesure. Chaque objet s'améliore 3 fois : Basique, Amélioré, Professionnel, Premium.
- **Recruter** : chaque poste a son métier et son salaire. Un employé apprend en travaillant, tu peux aussi le former.
- **Programmes** : le JT passe à 9h30, midi et 19h, et dure 2 heures. Les débats et les émissions ont leur propre studio. Les quiz aussi : Quiz culture et Quiz en fête.
- **Décor** : chaque salle a sa place pour un tapis, un tableau, une télévision, une table ou un canapé, du niveau 1 au niveau 4.
- **Finances** : l'argent arrive à chaque heure du jeu. Chaque ligne explique d'où il vient et où il part.
- **Statistiques** : missions, réputation, audience.

Une minute du jeu dure une vraie seconde. Il n'y a ni pause, ni accélération.
L'équipe arrive à 6h et part à 22h, l'heure des salaires. La nuit, tout est à zéro : on ne gagne rien et on ne perd rien.

| Heure | La nuit et le matin |
|---|---|
| 15h | Les imprimeurs et les agents d'entretien arrivent. Les imprimeurs se reposent à leur table. |
| 20h à 22h | Les techniciens réparent les caméras et les projecteurs. |
| 22h à 0h | Les agents d'entretien nettoient les studios, la salle de pause et l'accueil. |
| 23h à 5h | Les imprimeurs fabriquent le journal. |
| 5h30 | Les camions chargent, puis partent vendre en ville. Ils reviennent vers 7h20. |
| 7h | Les imprimeurs rentrent chez eux. |

Un camion emporte 10, 30, 80 ou 200 paquets selon son niveau. Un paquet contient 100 journaux. Il y a deux places de camion au parking.

Les journalistes (en veste) et les caméramans (en gilet orange) prennent le petit déjeuner en salle de pause. Ils y retournent après chaque journal.
Les reporters viennent seulement quand on les envoie sur le terrain (bouton micro vert). Au retour, ils écrivent, puis donnent leur travail aux imprimeurs.
Des clients proposent des marchés : si tu acceptes, tes reporters font la mission et tu es payé à leur retour.
On ne peut pas perdre. Le jeu se sauvegarde tout seul toutes les dix secondes et après chaque décision. Sur le lien web, la partie est aussi gardée en ligne. Pendant ton absence, l'équipe continue 2 heures au maximum.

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
| La caméra : glisser, zoomer, vue de départ | `scripts/camera_jeu.gd` |
| La sauvegarde en ligne et la musique (navigateur) | `scripts/nuage.gd` et `web/index.html` |
| La musique | `assets/musique/sahel.mp3` |
| Les barres et l'argent au-dessus des têtes | `scripts/etiquettes.gd` |
| Les objets 3D (avec Blender) | `outils/objets.py` |
| Les personnages et leurs gestes | `outils/gens.py` |
| Les immeubles et la ville en 3D (avec Blender) | `outils/ville.py` |
| Les tapis, tableaux, télévisions, tables, camions et le plateau de quiz | `outils/decor.py` |
| L'écran d'ouverture | `outils/ouverture.py`, puis `web/images` et `android/ouverture.png` |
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

`./web/site.sh` range ensuite le jeu dans le dossier `docs/` du dépôt, pour GitHub Pages. Ce site se pose sur l'écran d'accueil d'un téléphone :
le jeu s'ouvre alors en plein écran, avec son icône, et marche sans internet. La partie est gardée dans le téléphone.

La version navigateur doit être ouverte depuis un site, pas en double-cliquant sur le fichier.
Le fichier Android est signé avec une clé de test publique. Pour le Play Store, il faudra une vraie clé, secrète, rangée hors du projet.
Pour l'App Store, il faudra un Mac et un compte développeur Apple payant.

## Polices

Nunito, Lilita One et Barlow Condensed, sous licence SIL Open Font 1.1.
