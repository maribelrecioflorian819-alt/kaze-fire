'use strict';

const crypto = require('node:crypto');

/**
 * Servicios de Metajuego, Retención, Comunidad y Telemetría:
 * - Sistema de Honor / Reputación (abandono, trolling, partidas limpias).
 * - Clanes con misiones semanales, emblemas editables, tienda y torneos internos.
 * - Eventos de temporada rotativos (fin de semana).
 * - Medallas de fin de partida y reportes con adjunto de match_id + logs.
 * - Telemetría de rendimiento (FPS, ping, packet loss, embudo de auth).
 */
class TelemetryService {
  constructor() {
    this.events = [];
  }

  record(eventName, payload = {}) {
    this.events.push({
      eventName,
      ...payload,
      ts: Date.now(),
    });
  }

  getAuthFunnel() {
    const counts = {
      auth_register: 0,
      email_verified: 0,
      auth_login: 0,
    };
    for (const e of this.events) {
      if (Object.prototype.hasOwnProperty.call(counts, e.eventName)) {
        counts[e.eventName] += 1;
      }
    }
    const verifyRate = counts.auth_register > 0
      ? Number(((counts.email_verified / counts.auth_register) * 100).toFixed(1))
      : 0;
    return { ...counts, verificationConversionPct: verifyRate };
  }
}

class HonorService {
  static DELTAS = Object.freeze({
    match_clean: +2,
    squad_commended: +3,
    afk_abandon: -15,
    trolling_sabotage: -25,
    confirmed_cheat: -100,
  });

  applyEvent(user, reason) {
    const delta = HonorService.DELTAS[reason] ?? 0;
    const next = Math.max(0, Math.min(100, (user.honorScore ?? 100) + delta));
    user.honorScore = next;
    return {
      userId: user.id,
      reason,
      delta,
      honorScore: next,
      restrictions: next < 60 ? ['ranked', 'battle_royale'] : next < 80 ? ['ranked'] : [],
    };
  }
}

class ClanService {
  constructor() {
    this.clans = new Map();
  }

  createClan({ name, tag, ownerId, emblem = {} }) {
    const id = crypto.randomUUID();
    const clan = {
      id,
      name,
      tag: String(tag).toUpperCase().slice(0, 6),
      ownerId,
      emblem: {
        shape: emblem.shape || 'shield',
        primaryColor: emblem.primaryColor || '#FF3E7F',
        secondaryColor: emblem.secondaryColor || '#FFC857',
        icon: emblem.icon || 'sakura_blade',
      },
      trainingRoomCode: `CLN-${id.slice(0, 4).toUpperCase()}`,
      coins: 0,
      members: new Map([[ownerId, { role: 'leader', weeklyContribution: 0 }]]),
      weeklyMissions: [
        { key: 'clan_kills_200', title: '200 eliminaciones en escuadra', progress: 0, target: 200, rewardCoins: 500 },
        { key: 'clan_wins_10', title: '10 victorias Booyah', progress: 0, target: 10, rewardCoins: 800 },
      ],
      tournaments: [],
    };
    this.clans.set(id, clan);
    return clan;
  }

  addMissionProgress(clanId, missionKey, amount) {
    const clan = this.clans.get(clanId);
    if (!clan) return null;
    const m = clan.weeklyMissions.find((item) => item.key === missionKey);
    if (!m) return null;
    const wasDone = m.progress >= m.target;
    m.progress = Math.min(m.target, m.progress + amount);
    if (!wasDone && m.progress >= m.target) {
      clan.coins += m.rewardCoins;
    }
    return { mission: m, clanCoins: clan.coins };
  }

  scheduleTournament({ clanId, title, startsAt, rules = {} }) {
    const clan = this.clans.get(clanId);
    if (!clan) return null;
    const tournament = {
      id: crypto.randomUUID(),
      title,
      startsAt,
      roomCode: `TRN-${crypto.randomBytes(2).toString('hex').toUpperCase()}`,
      rules: {
        mapId: rules.mapId || 'isla_sakura',
        allowedWeapons: rules.allowedWeapons || 'all',
        reviveStations: rules.reviveStations ?? true,
      },
    };
    clan.tournaments.push(tournament);
    return tournament;
  }
}

class MatchMetaService {
  static SEASONAL_ROTATION = Object.freeze([
    {
      key: 'snipers_only',
      title: 'Solo Francotiradores',
      modifiers: { allowedCategories: ['sniper'], headshotBonus: 1.5 },
    },
    {
      key: 'low_gravity',
      title: 'Baja Gravedad',
      modifiers: { gravityScale: 0.45, jumpBoost: 1.9 },
    },
    {
      key: 'zombies_survival',
      title: 'Zombis / Supervivencia',
      modifiers: { aiWaveEnabled: true, nightMode: true },
    },
  ]);

  static getActiveWeekendEvent(date = new Date()) {
    const weekIndex = Math.floor(date.getTime() / (7 * 86_400_000)) % MatchMetaService.SEASONAL_ROTATION.length;
    return MatchMetaService.SEASONAL_ROTATION[weekIndex];
  }

  /**
   * Calcula las medallas oficiales al final de la partida.
   */
  static computeMatchMedals(participants) {
    if (!participants.length) return [];
    const topBy = (field) => participants.reduce((best, p) => (p[field] > best[field] ? p : best), participants[0]);
    const topDamage = topBy('damageDealt');
    const topHealing = topBy('healingDone');
    const topHeadshots = topBy('headshots');
    const topRevives = topBy('revivesDone');

    return participants.map((p) => {
      const medals = [];
      if (p.uid === topDamage.uid && p.damageDealt > 0) medals.push('top_damage');
      if (p.uid === topHealing.uid && p.healingDone > 0) medals.push('top_healer');
      if (p.uid === topHeadshots.uid && p.headshots > 0) medals.push('top_headshots');
      if (p.uid === topRevives.uid && p.revivesDone > 0) medals.push('squad_savior');
      return { uid: p.uid, medals };
    });
  }
}

class ReportService {
  constructor() {
    this.reports = [];
  }

  submitReport({ matchId, reporterId, reportedId, category, description, serverLogs = [], clipUrl = null }) {
    if (!matchId || !reportedId || !category) {
      return { ok: false, error: 'MISSING_REPORT_FIELDS' };
    }
    const report = {
      id: crypto.randomUUID(),
      matchId,
      reporterId,
      reportedId,
      category,
      description: String(description || '').slice(0, 1000),
      serverLogs,
      clipUrl,
      status: 'open',
      createdAt: Date.now(),
    };
    this.reports.push(report);
    return { ok: true, report };
  }
}

module.exports = {
  TelemetryService,
  HonorService,
  ClanService,
  MatchMetaService,
  ReportService,
};
