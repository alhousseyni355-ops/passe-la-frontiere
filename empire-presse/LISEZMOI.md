# Empire Presse

Un jeu de gestion en 3D pour téléphone tenu debout : tu diriges un groupe de presse et de télévision dans une grande ville aux airs de Paris.
Il est fait avec Godot 4.1. Tous les noms, objets 3D, dessins et bruitages sont faits pour ce jeu. La musique de fond vient de la vidéo « Under the Sahel Sky ».

## Ouvrir le jeu dans Godot

1. Installe Godot 4.1 ou une version plus récente (version normale, sans C#).
2. Clique sur « Importer » et choisis le fichier `empire-presse/project.godot`.
3. Appuie sur F5 pour jouer.

Le jeu est testé avec Godot 4.1.4 et Godot 4.4.1.

## Comment on joue

- **Le guide** : au début, le studio est vide. Une main montre où toucher : le bureau, la caméra, puis le journaliste, le caméraman et le reporter. L'horloge attend la fin du guide. Après la dernière étape, Awa dit au revoir et ne revient plus.
- **Construire** : toutes les salles sont ouvertes, avec un premier matériel. Touche une salle : un objet vert transparent montre la place libre. Le reste du matériel se débloque au fur et à mesure. Chaque objet s'améliore 3 fois : Basique, Amélioré, Professionnel, Premium.
- **Recruter** : chaque poste a son métier et son salaire. Un employé apprend en travaillant, tu peux aussi le former.
- **Programmes** : le JT passe à 9h30, midi et 19h, et dure 2 heures. Les débats et les émissions ont leur propre studio. Les quiz aussi : Quiz culture et Quiz en fête.
- **Décor** : chaque salle a son propre tapis et sa propre décoration, différents à chaque niveau, de 1 à 4.
- **Tes chaînes** : au rang « Groupe média », tu ouvres une deuxième chaîne, dans une ville de tours de verre. Celle que tu quittes continue de rapporter.
- **Finances** : l'argent arrive à chaque heure du jeu. Chaque ligne explique d'où il vient et où il part.
- **Statistiques** : missions, réputation, audience.

Une journée du jeu dure 12 minutes. Il n'y a ni pause, ni accélération.
L'équipe arrive à 6h et part à 22h, l'heure des salaires. La nuit, on ne gagne rien et on ne perd rien.

| Heure | La nuit et le matin |
|---|---|
| 15h | Les imprimeurs et les agents d'entretien arrivent. Les imprimeurs se reposent à leur table. |
| 20h à 22h | Les techniciens entretiennent les caméras et les projecteurs. |
| 22h à 0h | Les agents d'entretien nettoient les studios, la salle de pause et l'accueil. |
| 23h à 5h | Les imprimeurs fabriquent le journal. |
| Dès 5h30 | Les chauffeurs chargent leurs camions à l'imprimerie, livrent en ville, reviennent et repartent, toute la journée. |
| 7h | Les imprimeurs rentrent chez eux. |

Un camion emporte 10, 30, 80 ou 200 paquets selon son niveau. Un paquet contient 100 journaux. Il y a deux places de camion au parking.

**Les émissions.** Avant chaque émission, l'équipe quitte la salle de pause, passe au maquillage, puis s'installe. Le public passe par l'accueil et remplit la tribune, face au présentateur.
L'émission commence seulement quand le présentateur et les caméramans sont en place. Ensuite la porte est fermée : plus personne n'entre. Plus de 8 minutes de retard font baisser la réputation : le bouton rouge « Appeler l'équipe » aide. Après 45 minutes, l'émission est annulée.
Pendant le journal, un ministre, un député ou un président (inventés) répond aux questions dans le salon d'interview, puis la météo passe à part, devant sa carte animée. Chacun a sa caméra.

**Les cassettes.** Après l'émission, un agent de la régie va chercher la cassette au studio. La régie la prépare, un monteur la monte, puis un archiviste la range. Les armoires se remplissent une cassette à la fois. Quand elles sont pleines, il en faut une autre.

**Les pannes.** Un technicien prend ses outils et va réparer. Il n'y a pas de bouton « Réparer ».

**La colère.** Si la salle de pause est trop simple, les salles sales et l'équipe fatiguée, la colère monte, puis c'est la grève. On l'arrête avec une prime ou en améliorant les conditions.

Les reporters viennent seulement quand on les envoie sur le terrain (bouton micro vert). Au retour, ils écrivent, puis donnent leur travail aux imprimeurs.
Des clients proposent des marchés : si tu acceptes, tes reporters font la mission et tu es payé à leur retour.
On ne peut pas perdre. Le jeu se sauvegarde tout seul toutes les dix secondes et après chaque décision. Sur le lien web, la partie est aussi gardée en ligne. Pendant ton absence, l'équipe continue 2 heures au maximum.

Les rangs : Petit studio, Studio régional (25 de réputation), Chaîne reconnue (50), Groupe média (75).

## Partie d'essai

Au début de `scripts/donnees.gd`, `ESSAI := true` donne 900 millions, ouvre tous les niveaux et ajoute les boutons « Tout équiper ». Mets `false` pour la vraie version du jeu.

## Changer le jeu

| Je veux changer | Fichier |
|---|---|
| Les prix, salaires, heures, salles, missions, noms | `scripts/donnees.gd` |
| Les règles | `scripts/partie.gd` |
| Les murs, les portes et les cadres | `scripts/batiment.gd` |
| La ville, la circulation, le parking | `scripts/quartier.gd` |
| Les gens dans l'immeuble, la lumière | `scripts/monde.gd` |
| Le public, les invités et l'accueil | `scripts/public.gd`, `scripts/tribunes.gd` |
| Les camions et les chauffeurs | `scripts/garage.gd` |
| Les écrans, les papiers qui défilent, les cassettes | `scripts/ecrans.gd` |
| Les menus | `scripts/interface.gd` |
| L'écran « Heureux de vous revoir ! » | `scripts/retour.gd` |
| La caméra : glisser, zoomer, vue de départ | `scripts/camera_jeu.gd` |
| La sauvegarde en ligne et la musique (navigateur) | `scripts/nuage.gd` et `web/index.html` |
| La musique | `assets/musique/sahel.mp3` |
| Les barres et l'argent au-dessus des têtes | `scripts/etiquettes.gd` |
| Les objets 3D (avec Blender) | `outils/objets.py` |
| Les personnages et leurs gestes | `outils/gens.py` |
| Les immeubles et la ville en 3D (avec Blender) | `outils/ville.py` |
| Les meubles et la décoration de chaque salle | `outils/salles.py`, `outils/nouveaux.py`, `outils/decor.py` |
| L'écran d'ouverture | `outils/ouverture.py`, puis `web/images` et `android/ouverture.png` |
| Les images des écrans | `outils/images.py`, `outils/reportages.py` |

Commence par `donnees.gd` : il suffit de changer les nombres.

## Tests

```
godot --headless --path . res://tests/Test.tscn
godot --headless --path . --fixed-fps 60 res://tests/TestInterface.tscn -- 0
godot --headless --path . res://tests/TestMonde.tscn -- plan
godot --headless --path . --fixed-fps 30 res://tests/TestMonde.tscn -- 1 9.5
```

Le premier joue des parties entières. Le deuxième suit la main du guide et appuie sur les vrais boutons (0 à 3 : taille de l'écran).
Le troisième vérifie les meubles et la circulation. Le dernier vérifie que personne ne traverse un mur ou un meuble (niveau du matériel de 1 à 4, puis heure de départ ; 11 à 14 : dans la deuxième ville).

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
