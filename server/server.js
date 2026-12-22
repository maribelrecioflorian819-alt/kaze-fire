// KAZE FIRE v3.0.0 — Servidor WebSocket Multijugador (Wandel Inc)
// Ejecutar: npm install && npm start
const { WebSocketServer } = require('ws');

const PORT = process.env.PORT || 8080;
const wss = new WebSocketServer({ port: PORT });

// rooms: Map<roomCode, Map<ws, playerInfo>>
const rooms = new Map();

function broadcast(roomCode, payload, excludeWs = null) {
  const room = rooms.get(roomCode);
  if (!room) return;
  const raw = JSON.stringify(payload);
  for (const client of room.keys()) {
    if (client !== excludeWs && client.readyState === 1) {
      client.send(raw);
    }
  }
}

wss.on('connection', (ws) => {
  let currentRoom = null;
  let currentUid = null;

  ws.on('message', (msg) => {
    let data;
    try {
      data = JSON.parse(msg.toString());
    } catch {
      return;
    }

    if (data.type === 'ping') {
      ws.send(JSON.stringify({ type: 'pong', ts: data.ts }));
      return;
    }

    if (data.type === 'join_room') {
      const code = String(data.room || 'GLOBAL').toUpperCase();
      currentRoom = code;
      currentUid = data.uid || 'anon';
      if (!rooms.has(code)) rooms.set(code, new Map());
      const room = rooms.get(code);
      room.set(ws, {
        uid: currentUid,
        name: data.name || 'Jugador',
        heroId: data.heroId || 'kairo',
        petId: data.petId || 'kitsune',
        weaponId: data.weaponId || 'm4a1_dragon',
      });

      const players = Array.from(room.values());
      broadcast(code, { type: 'room_state', room: code, players });
      console.log(`[${code}] ${data.name} unido (${players.length} en sala)`);
      return;
    }

    if (!currentRoom) return;

    if (
      data.type === 'player_update' ||
      data.type === 'bullet_fired' ||
      data.type === 'ice_wall' ||
      data.type === 'chat' ||
      data.type === 'start_match'
    ) {
      broadcast(currentRoom, data, data.type === 'chat' ? null : ws);
    }
  });

  ws.on('close', () => {
    if (currentRoom && rooms.has(currentRoom)) {
      const room = rooms.get(currentRoom);
      room.delete(ws);
      broadcast(currentRoom, { type: 'player_left', uid: currentUid });
      if (room.size === 0) rooms.delete(currentRoom);
    }
  });
});

console.log(`KAZE FIRE v3.0.0 WebSocket Server (Wandel Inc) escuchando en ws://0.0.0.0:${PORT}`);
