# Passe la frontière : jeu pour live TikTok

Chaque commentaire de ton live fait entrer un personnage dans la file du poste frontière.
Le gendarme (toi) **accepte** ou **refuse** son passage.

- **Commentaire** : le spectateur entre dans la file, avec son pseudo et son message dans une bulle.
- **Petit cadeau** : coupe-file (il passe deuxième).
- **Cadeau de 100 pièces ou plus** : VIP. Il passe tout de suite, avec des confettis.
- **Likes** : compteur à l'écran, confettis tous les 1 000 likes.
- **Boutons** Accepter / Refuser, ou les touches **A** / **R** du clavier.
- **Voix** : quand un spectateur arrive devant le gendarme, seul son message est lu à voix haute (pas son pseudo). Puis le gendarme répond : une phrase de passage s'il accepte, ou directement la raison du refus (affichée aussi à l'écran).
- **Motifs de refus** : le gendarme choisit un motif lié au message (poulets, papiers oubliés, cousin du gendarme, mariage…), sinon un motif au hasard dans ta liste. Tu peux modifier la liste dans les réglages.
- **Gendarme automatique** : il décide seul après la lecture du message (5 secondes si la voix est coupée) (s'il est poli, avec « stp », « svp » ou « merci », il a plus de chances de passer).

## Fichiers

- `public/index.html` : le jeu (3D)
- `server.js` : lit ton live TikTok et envoie les événements au jeu
- `package.json` : les dépendances

---

## Option 1 : sur un ordinateur (le plus simple)

1. Installe **Node.js** (version LTS) depuis nodejs.org.
2. Ouvre un terminal dans ce dossier et tape :
   ```
   npm install
   npm start
   ```
3. Lance ton live TikTok (avec **TikTok LIVE Studio**, ou depuis ton téléphone).
4. Ouvre `http://localhost:3000` dans ton navigateur, clique sur la roue des réglages, écris ton pseudo TikTok, puis clique sur **Connecter**.
5. Dans **TikTok LIVE Studio**, ajoute une source **Fenêtre** ou **Capture d'écran** sur la fenêtre du navigateur, en format vertical.

Raccourci : `http://localhost:3000/?user=tonpseudo` se connecte tout seul.

## Option 2 : seulement avec ton téléphone

Le téléphone ne peut pas faire tourner le serveur, donc on le met **en ligne** (gratuit) :

1. Mets ce dossier sur **GitHub** (sans `node_modules`).
2. Crée un compte sur **render.com** et choisis **New → Web Service**, puis ton dépôt GitHub.
   - Build command : `npm install`
   - Start command : `npm start`
   - Plan : Free
3. Render te donne une adresse, par exemple `https://passe-la-frontiere.onrender.com`.
4. Sur ton téléphone, ouvre `https://passe-la-frontiere.onrender.com/?user=tonpseudo` dans Chrome ou Safari, en plein écran.
5. Dans TikTok : **LIVE → Jeux mobiles / Partage d'écran**, et lance le live.
6. Reviens sur la page du jeu : tes spectateurs commentent, et tu touches **Accepter** ou **Refuser**.

À savoir :
- Le partage d'écran en live n'est pas ouvert à tous les comptes. Vérifie que l'option apparaît dans ton appli TikTok.
- Le plan gratuit de Render met le serveur en veille quand personne ne l'utilise. Ouvre la page une minute avant ton live.
- Si la connexion à TikTok échoue depuis Render, crée une clé gratuite sur **eulerstream.com**. Ajoute-la dans Render (Environment) sous le nom `EULER_API_KEY`.

## La voix dans ton live

- Au début, touche **Activer la voix** : les navigateurs bloquent le son tant qu'on n'a pas touché la page.
- La voix vient de ton téléphone ou de ton ordinateur (voix française du système). Sur Android, la voix Google est la meilleure. Tu peux installer d'autres voix françaises dans les réglages du téléphone (Synthèse vocale).
- **Sur téléphone** : le partage d'écran TikTok doit capter le **son de l'appareil**. Vérifie-le avant le live, et monte le volume média.
- **Sur ordinateur** : dans TikTok LIVE Studio, ajoute une source **Audio du bureau** (ou audio de la fenêtre du navigateur).
- Pour couper la voix : décoche **Lire les messages et les décisions à voix haute** dans les réglages.

## Tester sans live

Ouvre la page avec `?demo=1` (ou coche **Mode démo** dans les réglages) : de faux spectateurs arrivent tout seuls.

## Limites

La lecture du live passe par la librairie **tiktok-live-connector**, qui n'est pas officielle.
Elle marche bien, mais une mise à jour de TikTok peut la casser. Dans ce cas, fais `npm update`.
