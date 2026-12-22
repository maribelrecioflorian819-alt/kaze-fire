// KAZE FIRE v4.0.0 — Servidor WebSocket Multijugador Autoritativo (Wandel Inc)
// Compatible con clientes v3.0.0 y nuevos eventos v4.0.0.
// Ejecutar: npm install && npm start
const { WebSocketServer } = require('ws');
const { AntiCheatValidator } = require('./engine/antiCheat');
const { CombatValidator, SafeZoneController } = require('./engine/combatAndZone');
const { NetworkedVehicle } = require('./engine/vehicleController');
const {
  purchaseFromVendingMachine,
  DynamicEventDirector,
  createQuickPing,
  SmartBotFactory,
  ReconnectionManager,
} = require('./engine/matchSystems');

const PORT = process.env.PORT || 8080;
const wss = new WebSocketServer({ port: PORT });

// rooms: Map<roomCode, RoomState>
const rooms = new Map();
const reconnectManager = new ReconnectionManager({ gracePeriodMs: 90_000 });

function getOrCreateRoom(code) {
  if (!rooms.has(code)) {
    const antiCheat = new AntiCheatValidator();
    rooms.set(code, {
      code,
      matchId: `M-${Date.now().toString(36).toUpperCase()}-${code}`,
      clients: new Map(), // ws -> playerInfo
      vehicles: new Map(),
      antiCheat,
      combat: new CombatValidator(antiCheat),
      safeZone: new SafeZoneController(),
      events: new DynamicEventDirector(),
      reports: [],
    });
  }
  return rooms.get(code);
}

function broadcast(roomCode, payload, excludeWs = null) {
  const room = rooms.get(roomCode);
  if (!room) return;
  const raw = JSON.stringify(payload);
  for (const client of room.clients.keys()) {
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

    if (data.type === 'reconnect_match') {
      const check = reconnectManager.attemptReconnect(data.reconnectToken);
      ws.send(JSON.stringify({ type: 'reconnect_result', ...check }));
      return;
    }

    if (data.type === 'join_room') {
      const code = String(data.room || 'GLOBAL').toUpperCase();
      currentRoom = code;
      currentUid = data.uid || 'anon';
      const room = getOrCreateRoom(code);

      room.clients.set(ws, {
        uid: currentUid,
        name: data.name || 'Jugador',
        heroId: data.heroId || 'kairo',
        petId: data.petId || 'kitsune',
        weaponId: data.weaponId || 'm4a1_dragon',
        teamId: data.teamId || 1,
        x: 1200,
        y: 1200,
        hp: 200,
        shield: 100,
        alive: true,
        coins: 400,
        vestLvl: 1,
        helmetLvl: 1,
        weaponRarity: 1,
        ammo: { m4a1_dragon: 30, mp40_sakura: 32, m1887_furia: 2, awm_escarcha: 6, ak47_violeta: 30 },
        lastUpdateMs: Date.now(),
      });

      const players = Array.from(room.clients.values());
      const bots = data.fillWithBots ? SmartBotFactory.fillLobby({ existingCount: players.length, targetSize: 12 }) : [];
      const reconnectToken = reconnectManager.issueToken({
        uid: currentUid,
        matchId: room.matchId,
        teamId: data.teamId || 1,
      });

      ws.send(JSON.stringify({ type: 'session_meta', matchId: room.matchId, reconnectToken, safeZone: room.safeZone.getSnapshot() }));
      broadcast(code, { type: 'room_state', room: code, matchId: room.matchId, players, bots });
      console.log(`[${code}] ${data.name} unido (${players.length} humanos en sala)`);
      return;
    }

    if (!currentRoom) return;
    const room = rooms.get(currentRoom);
    if (!room) return;
    const player = room.clients.get(ws);

    if (data.type === 'player_update' && player) {
      const now = Date.now();
      const dtSec = Math.max(0.01, (now - player.lastUpdateMs) / 1000);
      const nextPos = { x: Number(data.x ?? player.x), y: Number(data.y ?? player.y) };
      const check = room.antiCheat.validateMovement({
        uid: player.uid,
        prevPos: { x: player.x, y: player.y },
        nextPos,
        dtSeconds: dtSec,
        inVehicle: Boolean(data.inVehicle),
      });
      if (!check.valid) {
        ws.send(JSON.stringify({ type: 'movement_correction', pos: check.clampedPos, reason: check.reason }));
        return;
      }
      player.x = nextPos.x;
      player.y = nextPos.y;
      player.lastUpdateMs = now;
      broadcast(currentRoom, data, ws);
      return;
    }

    if (data.type === 'validated_shot' && player) {
      const target = Array.from(room.clients.values()).find((p) => p.uid === data.targetUid);
      if (!target) return;
      const result = room.combat.processShot({
        shooter: player,
        target,
        weaponId: data.weaponId || player.weaponId,
        weaponRarity: player.weaponRarity,
        isHeadshot: Boolean(data.isHeadshot),
        clientLatencyMs: Number(data.pingMs || 0),
        obstacles: data.obstacles || [],
      });
      broadcast(currentRoom, { type: 'shot_result', shooterUid: player.uid, targetUid: target.uid, ...result });
      return;
    }

    if (data.type === 'vending_buy' && player) {
      const result = purchaseFromVendingMachine(player, data.itemId);
      ws.send(JSON.stringify({ type: 'vending_result', ...result }));
      return;
    }

    if (data.type === 'quick_ping' && player) {
      const result = createQuickPing({
        uid: player.uid,
        teamId: player.teamId,
        kind: data.kind,
        x: Number(data.x ?? player.x),
        y: Number(data.y ?? player.y),
        label: data.label || '',
      });
      if (result.ok) broadcast(currentRoom, { type: 'quick_ping', ...result.ping });
      return;
    }

    if (data.type === 'vehicle_input' && player) {
      if (!room.vehicles.has(data.vehicleId)) {
        room.vehicles.set(data.vehicleId, new NetworkedVehicle({ id: data.vehicleId, type: data.vehicleType || 'suv' }));
      }
      const vehicle = room.vehicles.get(data.vehicleId);
      const res = vehicle.applyDriverInput({
        uid: player.uid,
        seq: Number(data.seq || 0),
        throttle: Number(data.throttle || 0),
        steer: Number(data.steer || 0),
        dtSec: Number(data.dtSec || 0.05),
      });
      if (res.ok) broadcast(currentRoom, { type: 'vehicle_state', ...res.snapshot });
      return;
    }

    if (data.type === 'report_player' && player) {
      const entry = {
        matchId: room.matchId,
        reporterUid: player.uid,
        reportedUid: data.reportedUid,
        category: data.category || 'unspecified',
        logs: room.antiCheat.getLogsForPlayer(data.reportedUid),
        ts: Date.now(),
      };
      room.reports.push(entry);
      ws.send(JSON.stringify({ type: 'report_ack', matchId: room.matchId, loggedEvents: entry.logs.length }));
      return;
    }

    if (
      data.type === 'bullet_fired' ||
      data.type === 'ice_wall' ||
      data.type === 'emote' ||
      data.type === 'chat' ||
      data.type === 'start_match'
    ) {
      broadcast(currentRoom, data, data.type === 'chat' ? null : ws);
    }
  });

  ws.on('close', () => {
    if (currentRoom && rooms.has(currentRoom)) {
      const room = rooms.get(currentRoom);
      room.clients.delete(ws);
      broadcast(currentRoom, { type: 'player_left', uid: currentUid });
      if (room.clients.size === 0) rooms.delete(currentRoom);
    }
  });
});

console.log(`KAZE FIRE v4.0.0 Authoritative WebSocket Server (Wandel Inc) escuchando en ws://0.0.0.0:${PORT}`);
