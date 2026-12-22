'use strict';

const crypto = require('node:crypto');

/**
 * Sistemas tácticos y de partida para KAZE FIRE v4.0.0:
 * - Máquinas expendedoras (chaleco, munición, mejoras de arma, tarjeta de revivir).
 * - Eventos dinámicos (zona roja de bombardeo, airdrop con radar, caja blindada con llave, dron de escaneo).
 * - Pings 3D / mapa y rueda de comandos rápidos (sin micrófono).
 * - Bots inteligentes para rellenar lobbies o jugadores nuevos.
 * - Reconexión automática a partida en curso sin perder el squad.
 */
const VENDING_ITEMS = Object.freeze({
  vest_lvl3: { cost: 400, label: 'Chaleco Nvl 3', type: 'armor' },
  ammo_pack: { cost: 150, label: 'Paquete de Munición', type: 'ammo' },
  weapon_upgrade: { cost: 600, label: 'Mejora de Arma (+1 Rareza)', type: 'upgrade' },
  revive_card: { cost: 800, label: 'Tarjeta para Revivir Aliado', type: 'revive' },
  vault_key: { cost: 500, label: 'Llave de Caja Blindada', type: 'key' },
});

function purchaseFromVendingMachine(player, itemId) {
  const item = VENDING_ITEMS[itemId];
  if (!item) return { ok: false, reason: 'ITEM_NOT_FOUND' };
  const coins = player.coins || 0;
  if (coins < item.cost) return { ok: false, reason: 'INSUFFICIENT_COINS', required: item.cost, current: coins };
  player.coins = coins - item.cost;

  if (itemId === 'vest_lvl3') player.vestLvl = Math.max(player.vestLvl || 0, 3);
  if (itemId === 'weapon_upgrade') player.weaponRarity = Math.min(4, (player.weaponRarity || 1) + 1);
  if (itemId === 'revive_card') player.reviveCards = (player.reviveCards || 0) + 1;
  if (itemId === 'vault_key') player.vaultKeys = (player.vaultKeys || 0) + 1;

  return { ok: true, itemId, label: item.label, remainingCoins: player.coins };
}

class DynamicEventDirector {
  constructor() {
    this.activeEvents = [];
  }

  spawnEvent(kind, { x = 1200, y = 1200, radius = 160, durationSec = 25 } = {}) {
    const allowed = new Set(['red_zone', 'airdrop_radar', 'locked_vault', 'scan_drone']);
    if (!allowed.has(kind)) throw new Error(`Evento dinámico inválido: ${kind}`);
    const event = {
      id: `EV-${crypto.randomBytes(3).toString('hex').toUpperCase()}`,
      kind,
      x,
      y,
      radius,
      requiresKey: kind === 'locked_vault',
      radarVisible: kind === 'airdrop_radar' || kind === 'scan_drone',
      remainingSec: durationSec,
    };
    this.activeEvents.push(event);
    return event;
  }

  tick(dtSec) {
    for (const ev of this.activeEvents) {
      ev.remainingSec = Math.max(0, ev.remainingSec - dtSec);
    }
    this.activeEvents = this.activeEvents.filter((ev) => ev.remainingSec > 0);
    return [...this.activeEvents];
  }
}

const QUICK_PING_TYPES = Object.freeze(['enemy', 'weapon', 'vehicle', 'danger', 'need_medkit', 'regroup']);

function createQuickPing({ uid, teamId, kind, x, y, label = '' }) {
  if (!QUICK_PING_TYPES.includes(kind)) {
    return { ok: false, reason: 'INVALID_PING_KIND' };
  }
  return {
    ok: true,
    ping: {
      id: crypto.randomUUID(),
      uid,
      teamId,
      kind,
      x,
      y,
      label: String(label).slice(0, 48),
      expiresAt: Date.now() + 12_000,
    },
  };
}

class SmartBotFactory {
  static NAMES = ['KazeBot_01', 'SakuraAI', 'ToraScout', 'NovaGuard', 'FrostUnit', 'VoltRunner'];

  static createBot({ index = 0, x = 1000, y = 1000, skillTier = 'beginner' }) {
    const accuracyByTier = { beginner: 0.25, intermediate: 0.48, tactical: 0.68 };
    return {
      uid: `BOT-${index + 1}`,
      name: SmartBotFactory.NAMES[index % SmartBotFactory.NAMES.length],
      isBot: true,
      skillTier,
      accuracy: accuracyByTier[skillTier] ?? 0.35,
      x,
      y,
      hp: 200,
      shield: 50,
      alive: true,
      goal: 'loot_and_rotate',
    };
  }

  static fillLobby({ existingCount, targetSize = 12, skillTier = 'beginner' }) {
    const missing = Math.max(0, targetSize - existingCount);
    return Array.from({ length: missing }, (_, i) =>
      SmartBotFactory.createBot({
        index: i,
        x: 600 + ((i * 190) % 1200),
        y: 600 + ((i * 230) % 1200),
        skillTier,
      })
    );
  }
}

class ReconnectionManager {
  constructor({ gracePeriodMs = 90_000 } = {}) {
    this.gracePeriodMs = gracePeriodMs;
    this.tokens = new Map(); // token -> { uid, matchId, teamId, expiresAt }
  }

  issueToken({ uid, matchId, teamId, nowMs = Date.now() }) {
    const token = crypto.randomBytes(18).toString('base64url');
    this.tokens.set(token, { uid, matchId, teamId, expiresAt: nowMs + this.gracePeriodMs });
    return token;
  }

  attemptReconnect(token, nowMs = Date.now()) {
    const rec = this.tokens.get(token);
    if (!rec) return { ok: false, reason: 'INVALID_RECONNECT_TOKEN' };
    if (nowMs > rec.expiresAt) {
      this.tokens.delete(token);
      return { ok: false, reason: 'RECONNECT_WINDOW_EXPIRED' };
    }
    this.tokens.delete(token);
    return { ok: true, uid: rec.uid, matchId: rec.matchId, teamId: rec.teamId };
  }
}

module.exports = {
  VENDING_ITEMS,
  purchaseFromVendingMachine,
  DynamicEventDirector,
  QUICK_PING_TYPES,
  createQuickPing,
  SmartBotFactory,
  ReconnectionManager,
};
