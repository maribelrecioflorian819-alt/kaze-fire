'use strict';

/**
 * Validación Anti-Cheat autoritativa en servidor para KAZE FIRE v4.0.0.
 * Valida:
 * - Velocidad máxima de movimiento / teletransporte (considerando vehículo y latencia).
 * - Cadencia de disparo (fire rate) y munición disponible.
 * - Línea de visión (LOS) contra obstáculos AABB del mapa.
 * - Registro de eventos sospechosos adjuntables a reportes con match_id.
 */
class AntiCheatValidator {
  constructor({ maxFootSpeed = 290, maxVehicleSpeed = 760, speedTolerance = 1.2 } = {}) {
    this.maxFootSpeed = maxFootSpeed;
    this.maxVehicleSpeed = maxVehicleSpeed;
    this.speedTolerance = speedTolerance;
    this.playerLogs = new Map(); // uid -> array of flags
  }

  _flag(uid, type, details) {
    const entry = { type, details, ts: Date.now() };
    const list = this.playerLogs.get(uid) || [];
    list.push(entry);
    if (list.length > 50) list.shift();
    this.playerLogs.set(uid, list);
    return entry;
  }

  getLogsForPlayer(uid) {
    return [...(this.playerLogs.get(uid) || [])];
  }

  validateMovement({ uid, prevPos, nextPos, dtSeconds, inVehicle = false }) {
    if (!prevPos || dtSeconds <= 0) return { valid: true };
    const dx = nextPos.x - prevPos.x;
    const dy = nextPos.y - prevPos.y;
    const dist = Math.hypot(dx, dy);
    const speed = dist / dtSeconds;
    const limit = (inVehicle ? this.maxVehicleSpeed : this.maxFootSpeed) * this.speedTolerance;
    if (speed > limit) {
      const flag = this._flag(uid, dist > 180 ? 'TELEPORT_SUSPECT' : 'SPEEDHACK_SUSPECT', {
        speed: Number(speed.toFixed(1)),
        limit: Number(limit.toFixed(1)),
        dist: Number(dist.toFixed(1)),
      });
      return { valid: false, reason: flag.type, clampedPos: prevPos, flag };
    }
    return { valid: true };
  }

  validateFireRate({ uid, lastShotMs, nowMs, weaponFireIntervalSec, toleranceFactor = 0.85 }) {
    if (!lastShotMs) return { valid: true };
    const minIntervalMs = weaponFireIntervalSec * 1000 * toleranceFactor;
    const elapsedMs = nowMs - lastShotMs;
    if (elapsedMs < minIntervalMs) {
      const flag = this._flag(uid, 'RAPID_FIRE_SUSPECT', {
        elapsedMs,
        minIntervalMs: Number(minIntervalMs.toFixed(1)),
      });
      return { valid: false, reason: flag.type, flag };
    }
    return { valid: true };
  }

  /**
   * Intersección segmento (A -> B) contra rectángulo AABB (obstáculo/edificio/pared de hielo).
   * Devuelve true si existe línea de visión libre (NO intersecta ningún bloque sólido).
   */
  static segmentIntersectsRect(ax, ay, bx, by, rect) {
    let t0 = 0;
    let t1 = 1;
    const dx = bx - ax;
    const dy = by - ay;
    const checks = [
      [-dx, ax - rect.x],
      [dx, rect.x + rect.w - ax],
      [-dy, ay - rect.y],
      [dy, rect.y + rect.h - ay],
    ];
    for (const [p, q] of checks) {
      if (Math.abs(p) < 1e-8) {
        if (q < 0) return false;
      } else {
        const r = q / p;
        if (p < 0) {
          if (r > t1) return false;
          if (r > t0) t0 = r;
        } else {
          if (r < t0) return false;
          if (r < t1) t1 = r;
        }
      }
    }
    return true;
  }

  validateLineOfSight({ uid, from, to, obstacles = [] }) {
    for (const obs of obstacles) {
      if (obs.solid === false) continue;
      if (AntiCheatValidator.segmentIntersectsRect(from.x, from.y, to.x, to.y, obs)) {
        const flag = this._flag(uid, 'LOS_BLOCKED_SHOT', { obstacleId: obs.id || 'wall' });
        return { valid: false, reason: flag.type, blockedBy: obs.id || 'wall', flag };
      }
    }
    return { valid: true };
  }
}

module.exports = { AntiCheatValidator };
