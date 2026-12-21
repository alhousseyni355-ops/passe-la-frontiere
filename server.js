// Serveur du jeu "Passe la frontière".
// 1) Il sert la page du jeu (dossier public/).
// 2) Il lit ton live TikTok (commentaires, cadeaux, likes, abonnements)
//    et envoie chaque événement au jeu par WebSocket (/ws?user=tonpseudo).
//
// Lancer :  npm start          puis ouvrir http://localhost:3000
// Option :  EULER_API_KEY=xxx  (clé gratuite eulerstream.com si TikTok bloque la connexion)

const http = require('http');
const fs = require('fs');
const path = require('path');
const { WebSocketServer } = require('ws');
const { TikTokLiveConnection, WebcastEvent, ControlEvent } = require('tiktok-live-connector');

const PORT = process.env.PORT || 3000;
// Le jeu peut être dans public/index.html, ou directement à côté de server.js (envoi simple sur GitHub).
const PUBLIC = fs.existsSync(path.join(__dirname, 'public', 'index.html')) ? path.join(__dirname, 'public') : __dirname;
const FLAT = PUBLIC === __dirname;
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.png': 'image/png', '.mp3': 'audio/mpeg' };

const server = http.createServer((req, res) => {
  const url = new URL(req.url, 'http://x');
  let file = path.normalize(path.join(PUBLIC, decodeURIComponent(url.pathname)));
  if (!file.startsWith(PUBLIC)) { res.writeHead(403); return res.end(); }
  if (url.pathname.endsWith('/')) file = path.join(file, 'index.html');
  if (FLAT && path.basename(file) !== 'index.html') { res.writeHead(404); return res.end('Introuvable'); }
  fs.readFile(file, (err, data) => {
    if (err) { res.writeHead(404); return res.end('Introuvable'); }
    res.writeHead(200, { 'Content-Type': TYPES[path.extname(file)] || 'application/octet-stream' });
    res.end(data);
  });
});

// Une connexion TikTok par pseudo, partagée par tous les écrans ouverts.
const rooms = new Map(); // pseudo -> { conn, clients:Set, state }
// Après un échec, on attend avant de réessayer : chaque essai compte dans la limite horaire de connexions.
const cooldown = new Map(); // pseudo -> { until, msg }
const minutes = ms => Math.max(1, Math.ceil(ms / 60000));

function userOf(u) {
  return {
    user: (u && (u.uniqueId || u.displayId)) || 'anonyme',
    nick: (u && u.nickname) || (u && (u.uniqueId || u.displayId)) || 'anonyme',
  };
}

function broadcast(room, msg) {
  const s = JSON.stringify(msg);
  for (const c of room.clients) if (c.readyState === 1) c.send(s);
}

function openRoom(name) {
  const options = {};
  const key = String(process.env.EULER_API_KEY || '').trim().replace(/^["'`]+|["'`]+$/g, '').replace(/\s+/g, '');
  if (key) options.apiKey = key;
  const conn = new TikTokLiveConnection(name, options);
  const room = { conn, clients: new Set(), state: 'connexion' };
  rooms.set(name, room);

  const status = (state, msg) => { room.state = state; broadcast(room, { type: 'status', state, msg }); console.log(`[${name}] ${state} ${msg || ''}`); };

  conn.on(WebcastEvent.CHAT, d => broadcast(room, { type: 'chat', ...userOf(d.user), text: String(d.comment || '').slice(0, 80) }));
  conn.on(WebcastEvent.GIFT, d => {
    const g = d.giftDetails || d.gift || {};
    const streakable = (g.giftType ?? g.type) === 1;
    if (streakable && !d.repeatEnd) return; // on attend la fin de la série (combo)
    const repeat = d.repeatCount || 1;
    broadcast(room, { type: 'gift', ...userOf(d.user), gift: g.giftName || g.name || 'cadeau', diamonds: (g.diamondCount || 1) * repeat, repeat });
  });
  conn.on(WebcastEvent.LIKE, d => broadcast(room, { type: 'like', ...userOf(d.user), count: d.likeCount || d.count || 1, total: Number(d.totalLikeCount || d.total || 0) }));
  conn.on(WebcastEvent.FOLLOW, d => broadcast(room, { type: 'follow', ...userOf(d.user) }));
  conn.on(WebcastEvent.STREAM_END, () => status('fini', 'Le live est terminé'));
  conn.on(ControlEvent.DISCONNECTED, () => status('deconnecte', 'Déconnecté de TikTok'));
  conn.on(ControlEvent.ERROR, e => console.error(`[${name}]`, e && (e.message || e.info || e)));

  status('connexion', `Connexion au live de @${name}…`);
  conn.connect()
    .then(s => status('connecte', `Connecté au live de @${name}`))
    .catch(e => {
      const m = String((e && e.message) || e);
      const offline = /offline|not.*live|UserOffline/i.test(m), limited = /rate.?limit|too many/i.test(m);
      const wait = offline ? 30e3 : limited ? 20 * 60e3 : 2 * 60e3;
      const msg = offline ? `@${name} n'est pas en live. Lance ton live d'abord.`
        : limited ? `Trop d'essais de connexion cette heure (limite du service qui lit TikTok). Ajoute une clé EULER_API_KEY sur Render pour l'enlever.`
        : `Connexion impossible : ${m.slice(0, 160)}`;
      cooldown.set(name, { until: Date.now() + wait, msg });
      room.state = 'erreur'; broadcast(room, { type: 'status', state: 'erreur', msg, retryIn: wait / 1000 }); console.log(`[${name}] erreur ${m}`);
      rooms.delete(name);
    });
  return room;
}

const wss = new WebSocketServer({ server, path: '/ws' });
wss.on('connection', (ws, req) => {
  const name = (new URL(req.url, 'http://x').searchParams.get('user') || '').replace(/^@/, '').trim().toLowerCase();
  if (!/^[\w.]{2,30}$/.test(name)) { ws.send(JSON.stringify({ type: 'status', state: 'erreur', msg: 'Pseudo TikTok invalide' })); return ws.close(); }
  const cd = cooldown.get(name);
  if (!rooms.get(name) && cd && cd.until > Date.now()) {
    const left = cd.until - Date.now();
    ws.send(JSON.stringify({ type: 'status', state: 'erreur', msg: `${cd.msg} Nouvel essai dans ${left < 60e3 ? Math.ceil(left / 1000) + ' s' : minutes(left) + ' min'}.`, retryIn: Math.ceil(left / 1000) + 1 }));
    return ws.close();
  }
  const room = rooms.get(name) || openRoom(name);
  room.clients.add(ws);
  ws.send(JSON.stringify({ type: 'status', state: room.state, msg: room.state === 'connecte' ? `Connecté au live de @${name}` : `Connexion au live de @${name}…` }));
  ws.on('close', () => {
    room.clients.delete(ws);
    if (!room.clients.size) setTimeout(() => {
      if (!room.clients.size && rooms.get(name) === room) { try { room.conn.disconnect(); } catch {} rooms.delete(name); }
    }, 30000);
  });
});

server.listen(PORT, () => {
  console.log(`Jeu prêt : http://localhost:${PORT}`);
  const k = String(process.env.EULER_API_KEY || '').trim();
  console.log(k ? `Clé Euler trouvée : ${k.length} caractères, commence par ${k.slice(0, 4)}…` : 'Pas de clé EULER_API_KEY');
});
