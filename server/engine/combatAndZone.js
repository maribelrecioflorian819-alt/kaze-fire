'use strict';

const { AntiCheatValidator } = require('./antiCheat');

/**
 * Catálogo autoritativo de armas (el cliente NUNCA decide el daño real ni el alcance).
 */
const WEAPONS = Object.freeze({
  m4a1_dragon: { damage: 28, headshotMult: 2.0, fireInterval: 0.13, range: 640, magSize: 30, recoil: [0.01, 0.02, 0.03, 0.025] },
  mp40_sakura: { damage: 21, headshotMult: 1.8, fireInterval: 0.09, range: 360, magSize: 32, recoil: [0.02, 0.03, 0.04, 0.03] },
  m1887_furia: { damage: 82, headshotMult: 1.6, fireInterval: 0.72, range: 210, magSize: 2, recoil: [0.08, 0.09] },
  awm_escarcha: { damage: 88, headshotMult: 2.35, fireInterval: 0.92, range: 820, magSize: 6, recoil: [0.05] },
  ak47_violeta: { damage: 32, headshotMult: 2.2, fireInterval: 0.17, range: 600, magSize: 30, recoil: [0.02, 0.04, 0.05, 0.04] },
});

const RARITY_DAMAGE_MULT = Object.freeze({
  1: 1.0,  // Común
  2: 1.12, // Rara
  3: 1.24, // Épica
  4: 1.38, // Legendaria / Airdrop
});

/**
 * Simulación autoritativa de combate con lag compensation (rewind de posiciones)
 * y mitigación real por casco/chaleco.
 */
class CombatValidator {
  constructor(antiCheat = new AntiCheatValidator()) {
    this.antiCheat = antiCheat;
    this.historySnapshots = []; // [{ ts, positions: Map<uid, {x,y}> }]
  }

  recordSnapshot(players, ts = Date.now()) {
    const positions = new Map();
    for (const p of players.values()) {
      positions.set(p.uid, { x: p.x, y: p.y });
    }
    this.historySnapshots.push({ ts, positions });
    // Conserva últimos 1.2s para compensación de lag acotada
    const cutoff = ts - 1200;
    while (this.historySnapshots.length > 0 && this.historySnapshots[0].ts < cutoff) {
      this.historySnapshots.shift();
    }
  }

  _getRewoundPosition(uid, clientLatencyMs, fallback) {
    const clampedLag = Math.max(0, Math.min(250, clientLatencyMs || 0));
    const targetTs = Date.now() - clampedLag;
    let best = null;
    for (const snap of this.historySnapshots) {
      if (snap.ts <= targetTs) best = snap;
    }
    return best?.positions.get(uid) || fallback;
  }

  processShot({
    shooter,
    target,
    weaponId,
    weaponRarity = 1,
    isHeadshot = false,
    clientLatencyMs = 0,
    obstacles = [],
    nowMs = Date.now(),
  }) {
    const weapon = WEAPONS[weaponId];
    if (!weapon) return { accepted: false, reason: 'UNKNOWN_WEAPON' };
    if (!shooter.alive || !target.alive) return { accepted: false, reason: 'INVALID_TARGET_STATE' };
    if ((shooter.ammo?.[weaponId] ?? weapon.magSize) <= 0) {
      return { accepted: false, reason: 'EMPTY_MAGAZINE' };
    }

    const rateCheck = this.antiCheat.validateFireRate({
      uid: shooter.uid,
      lastShotMs: shooter.lastShotMs,
      nowMs,
      weaponFireIntervalSec: weapon.fireInterval,
    });
    if (!rateCheck.valid) return { accepted: false, reason: rateCheck.reason };

    const targetPos = this._getRewoundPosition(target.uid, clientLatencyMs, { x: target.x, y: target.y });
    const dist = Math.hypot(targetPos.x - shooter.x, targetPos.y - shooter.y);
    if (dist > weapon.range * 1.08) {
      return { accepted: false, reason: 'OUT_OF_RANGE', dist: Number(dist.toFixed(1)) };
    }

    const losCheck = this.antiCheat.validateLineOfSight({
      uid: shooter.uid,
      from: { x: shooter.x, y: shooter.y },
      to: targetPos,
      obstacles,
    });
    if (!losCheck.valid) return { accepted: false, reason: losCheck.reason, blockedBy: losCheck.blockedBy };

    // Descuento de munición y actualización de cadencia
    shooter.lastShotMs = nowMs;
    if (shooter.ammo && typeof shooter.ammo[weaponId] === 'number') {
      shooter.ammo[weaponId] -= 1;
    }

    // Cálculo de daño real en servidor (con mitigación por casco/chaleco)
    const rarityMult = RARITY_DAMAGE_MULT[weaponRarity] || 1.0;
    const rawDamage = weapon.damage * rarityMult * (isHeadshot ? weapon.headshotMult : 1.0);
    const armorLvl = isHeadshot ? (target.helmetLvl || 0) : (target.vestLvl || 0);
    const mitigation = Math.min(0.55, armorLvl * 0.14);
    const finalDamage = Math.round(rawDamage * (1 - mitigation));

    const prevShield = target.shield || 0;
    const shieldAbsorb = Math.min(prevShield, Math.round(finalDamage * 0.45));
    const hpLoss = finalDamage - shieldAbsorb;

    target.shield = Math.max(0, prevShield - shieldAbsorb);
    target.hp = Math.max(0, target.hp - hpLoss);
    const eliminated = target.hp === 0;
    if (eliminated) {
      target.alive = false;
      shooter.kills = (shooter.kills || 0) + 1;
      shooter.coins = (shooter.coins || 0) + 250; // Recompensa táctica por eliminación
    }

    return {
      accepted: true,
      damage: finalDamage,
      shieldAbsorb,
      hpLoss,
      isHeadshot,
      targetHp: target.hp,
      targetShield: target.shield,
      eliminated,
    };
  }
}

/**
 * Controlador autoritativo de Zona Segura (cierre por fases y daño por tormenta).
 */
class SafeZoneController {
  static PHASES = Object.freeze([
    { radius: 1100, waitSec: 45, shrinkSec: 35, dps: 2 },
    { radius: 720, waitSec: 35, shrinkSec: 30, dps: 5 },
    { radius: 420, waitSec: 25, shrinkSec: 25, dps: 10 },
    { radius: 180, waitSec: 20, shrinkSec: 20, dps: 18 },
    { radius: 40, waitSec: 15, shrinkSec: 20, dps: 30 },
  ]);

  constructor({ centerX = 1200, centerY = 1200, startRadius = 1500 } = {}) {
    this.centerX = centerX;
    this.centerY = centerY;
    this.radius = startRadius;
    this.phaseIndex = 0;
    this.phaseElapsed = 0;
    this.state = 'waiting'; // waiting | shrinking | final
    this.startRadius = startRadius;
  }

  step(dtSec) {
    const phase = SafeZoneController.PHASES[this.phaseIndex];
    if (!phase) {
      this.state = 'final';
      return this.getSnapshot();
    }
    this.phaseElapsed += dtSec;

    if (this.state === 'waiting') {
      if (this.phaseElapsed >= phase.waitSec) {
        this.state = 'shrinking';
        this.phaseElapsed = 0;
        this.startRadius = this.radius;
      }
    } else if (this.state === 'shrinking') {
      const t = Math.min(1, this.phaseElapsed / phase.shrinkSec);
      this.radius = this.startRadius + (phase.radius - this.startRadius) * t;
      if (t >= 1) {
        this.phaseIndex += 1;
        this.phaseElapsed = 0;
        this.state = this.phaseIndex < SafeZoneController.PHASES.length ? 'waiting' : 'final';
      }
    }
    return this.getSnapshot();
  }

  getCurrentDps() {
    const idx = Math.min(this.phaseIndex, SafeZoneController.PHASES.length - 1);
    return SafeZoneController.PHASES[idx].dps;
  }

  applyStormDamage(players, dtSec) {
    const dps = this.getCurrentDps();
    const damaged = [];
    for (const p of players.values()) {
      if (!p.alive) continue;
      const dist = Math.hypot(p.x - this.centerX, p.y - this.centerY);
      if (dist > this.radius) {
        const loss = dps * dtSec;
        p.hp = Math.max(0, p.hp - loss);
        if (p.hp === 0) p.alive = false;
        damaged.push({ uid: p.uid, hp: p.hp, eliminated: !p.alive });
      }
    }
    return damaged;
  }

  getSnapshot() {
    return {
      centerX: this.centerX,
      centerY: this.centerY,
      radius: Number(this.radius.toFixed(1)),
      phase: this.phaseIndex + 1,
      state: this.state,
      dps: this.getCurrentDps(),
    };
  }
}

module.exports = { WEAPONS, CombatValidator, SafeZoneController };
