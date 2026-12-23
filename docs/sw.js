// Garde le jeu entier dans le téléphone. Une nouvelle version se charge en fond et sert à l'ouverture suivante.
const NOM = 'empire-presse-2ee6b9a5a209';
const FICHIERS = ['./', 'index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js', 'moteur.txt', 'jeu.txt', 'musique.mp3',
  'fond.jpg', 'heros.webp', 'logo.webp', 'manifest.webmanifest', 'icone-192.png', 'icone-512.png', 'icone-180.png'];
self.addEventListener('install', e => e.waitUntil(caches.open(NOM).then(c => c.addAll(FICHIERS.map(f => new Request(f, { cache: 'no-cache' }))))));
self.addEventListener('activate', e => e.waitUntil(caches.keys()
  .then(l => Promise.all(l.filter(n => n.startsWith('empire-presse-') && n !== NOM).map(n => caches.delete(n)))).then(() => self.clients.claim())));
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(caches.open(NOM).then(c => c.match(e.request.mode === 'navigate' ? './' : e.request, { ignoreSearch: true })).then(r => r || fetch(e.request)));
});
