'use strict';

/**
 * Controlador autoritativo de Vehículos y Movilidad sincronizada en red.
 * Soporta: todoterreno (suv), moto (bike), lancha (boat) y helicóptero/dron (heli).
 * Incluye: combustible, daño por colisión, múltiples asientos y reconciliación por seq.
 */
const VEHICLE_SPECS = Object.freeze({
  suv:  { maxSpeed: 540, accel: 380, maxHp: 600, maxFuel: 100, fuelBurnPerSec: 1.8, seats: 4, surface: 'land' },
  bike: { maxSpeed: 680, accel: 520, maxHp: 320, maxFuel: 80,  fuelBurnPerSec: 1.4, seats: 2, surface: 'land' },
  boat: { maxSpeed: 460, accel: 310, maxHp: 480, maxFuel: 90,  fuelBurnPerSec: 2.0, seats: 4, surface: 'water' },
  heli: { maxSpeed: 620, accel: 360, maxHp: 520, maxFuel: 120, fuelBurnPerSec: 3.1, seats: 4, surface: 'air' },
});

class NetworkedVehicle {
  constructor({ id, type, x = 1200, y = 1200, angle = 0 }) {
    const spec = VEHICLE_SPECS[type];
    if (!spec) throw new Error(`Tipo de vehículo desconocido: ${type}`);
    this.id = id;
    this.type = type;
    this.spec = spec;
    this.x = x;
    this.y = y;
    this.vx = 0;
    this.vy = 0;
    this.angle = angle;
    this.hp = spec.maxHp;
    this.fuel = spec.maxFuel;
    this.destroyed = false;
    this.seats = new Array(spec.seats).fill(null); // seat 0 = conductor
    this.lastAckSeq = 0;
  }

  enterSeat(uid, preferredSeat = null) {
    if (this.destroyed) return { ok: false, reason: 'VEHICLE_DESTROYED' };
    if (this.seats.includes(uid)) return { ok: false, reason: 'ALREADY_SEATED' };
    const idx =
      preferredSeat !== null && this.seats[preferredSeat] === null
        ? preferredSeat
        : this.seats.findIndex((s) => s === null);
    if (idx === -1) return { ok: false, reason: 'VEHICLE_FULL' };
    this.seats[idx] = uid;
    return { ok: true, seatIndex: idx, isDriver: idx === 0 };
  }

  exitSeat(uid) {
    const idx = this.seats.indexOf(uid);
    if (idx === -1) return { ok: false };
    this.seats[idx] = null;
    if (idx === 0) {
      this.vx *= 0.2;
      this.vy *= 0.2;
    }
    return { ok: true, seatIndex: idx };
  }

  /**
   * Aplica input del conductor (con número de secuencia para reconciliación cliente-servidor).
   */
  applyDriverInput({ uid, seq, throttle = 0, steer = 0, dtSec = 0.05 }) {
    if (this.destroyed) return { ok: false, reason: 'VEHICLE_DESTROYED' };
    if (this.seats[0] !== uid) return { ok: false, reason: 'NOT_DRIVER' };
    if (seq <= this.lastAckSeq) return { ok: false, reason: 'OLD_INPUT_SEQ' };

    const safeDt = Math.max(0.01, Math.min(0.15, dtSec));
    const safeThrottle = Math.max(-1, Math.min(1, throttle));
    const safeSteer = Math.max(-1, Math.min(1, steer));

    if (this.fuel > 0 && safeThrottle !== 0) {
      this.angle += safeSteer * 2.4 * safeDt;
      const thrust = safeThrottle * this.spec.accel * safeDt;
      this.vx += Math.cos(this.angle) * thrust;
      this.vy += Math.sin(this.angle) * thrust;
      this.fuel = Math.max(0, this.fuel - this.spec.fuelBurnPerSec * Math.abs(safeThrottle) * safeDt);
    } else {
      // Rozamiento natural
      this.vx *= 0.9;
      this.vy *= 0.9;
    }

    const speed = Math.hypot(this.vx, this.vy);
    if (speed > this.spec.maxSpeed) {
      const scale = this.spec.maxSpeed / speed;
      this.vx *= scale;
      this.vy *= scale;
    }

    this.x += this.vx * safeDt;
    this.y += this.vy * safeDt;
    this.lastAckSeq = seq;
    return { ok: true, snapshot: this.toSnapshot() };
  }

  applyCollision(impactSpeed) {
    if (this.destroyed || impactSpeed < 180) return { damage: 0, destroyed: this.destroyed };
    const damage = Math.round((impactSpeed - 150) * 0.45);
    this.hp = Math.max(0, this.hp - damage);
    if (this.hp === 0) {
      this.destroyed = true;
      this.vx = 0;
      this.vy = 0;
    }
    return { damage, destroyed: this.destroyed, hp: this.hp };
  }

  toSnapshot() {
    return {
      id: this.id,
      type: this.type,
      x: Number(this.x.toFixed(1)),
      y: Number(this.y.toFixed(1)),
      vx: Number(this.vx.toFixed(1)),
      vy: Number(this.vy.toFixed(1)),
      angle: Number(this.angle.toFixed(3)),
      hp: this.hp,
      fuel: Number(this.fuel.toFixed(1)),
      destroyed: this.destroyed,
      seats: [...this.seats],
      lastAckSeq: this.lastAckSeq,
    };
  }
}

module.exports = { VEHICLE_SPECS, NetworkedVehicle };
