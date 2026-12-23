# Empire Presse

Un jeu de gestion en 3D : tu diriges un groupe de presse privée, avec un journal télévisé et un journal papier.
Il est fait avec Godot 4.1. Tous les noms, dessins et sons sont inventés pour ce jeu.

## Ouvrir le jeu dans Godot

1. Installe Godot 4.1 ou une version plus récente (version normale, sans C#).
2. Clique sur « Importer » et choisis le fichier `empire-presse/project.godot`.
3. Appuie sur F5 pour jouer.

Avec Godot 4.1, il n'y a pas d'ombres portées. Avec Godot 4.4, elles apparaissent toutes seules. Le jeu est testé dans ces deux versions.

## Une journée

| Heure | Ce qui se passe |
|---|---|
| 7h | L'équipe arrive |
| 8h à 20h | L'accueil reçoit le public, chaque visiteur paie |
| 9h30, midi, 19h | Le journal télévisé passe à l'antenne |
| 21h | Le journal papier part à l'imprimerie |
| 22h | La descente : tout le monde rentre, les salaires sont payés |
| 6h | Le journal papier est vendu |

Le but : 100 de réputation. Tu perds si tu restes trop endetté deux soirs de suite.

## Les menus

- **Sujets** : envoie un journaliste sur le terrain, fais la réunion du jour.
- **Éditions** : remplis chaque JT et le journal papier, vérifie les reportages.
- **Pub** : signe des contrats, puis place-les dans un JT.
- **Équipe** : journalistes, pauses, primes, recrutement.
- **Gestion** : gains et salaires de chaque service, employés, travaux.
- **Bilan** : comptes et concurrence.

Glisse pour te déplacer, pince ou tourne la molette pour zoomer, touche une salle pour y entrer.
Au clavier : Espace pour la pause, 1, 2 et 3 pour la vitesse, Échap pour fermer un menu.

## Changer le jeu

| Je veux changer | Fichier |
|---|---|
| Les prix, salaires, heures, sujets, noms | `scripts/donnees.gd` |
| Les règles | `scripts/partie.gd` |
| Le plan des salles et les meubles | `scripts/decor.gd` |
| Les gens, la rue, la lumière | `scripts/monde.gd` |
| L'allure et les gestes des personnages | `scripts/personnage.gd` |
| Les menus | `scripts/interface.gd` |
| La caméra | `scripts/camera_jeu.gd` |
| Les barres et l'argent au-dessus des têtes | `scripts/etiquettes.gd` |

Commence par `donnees.gd` : il suffit de changer les nombres.

## Tests

```
godot --headless --path . res://tests/Test.tscn
godot --headless --path . --fixed-fps 60 res://tests/TestInterface.tscn
godot --headless --path . --fixed-fps 30 res://tests/TestMonde.tscn
```

Le premier joue des parties entières, le deuxième appuie sur les vrais boutons, le troisième vérifie que personne ne traverse un mur.

## Version pour navigateur

Il faut Godot 4.4.1 et ses modèles d'export :

```
GODOT=/chemin/vers/godot ./web/exporter.sh
```

Le résultat est dans `build/web`. Il faut l'ouvrir depuis un site, pas en double-cliquant sur le fichier.

## Polices

Barlow, Barlow Condensed et Abril Fatface, sous licence SIL Open Font 1.1.
