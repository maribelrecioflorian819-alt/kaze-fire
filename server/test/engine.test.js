'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { AntiCheatValidator } = require('../engine/antiCheat');
const { CombatValidator, SafeZoneController } = require('../engine/combatAndZone');
const { NetworkedVehicle } = require('../engine/vehicleController');
const {
  purchaseFromVendingMachine,
  DynamicEventDirector,
  createQuickPing,
  SmartBotFactory,
  ReconnectionManager,
} = require('../engine/matchSystems');

test('Anti-cheat detecta speedhack/teletransporte y disparo sin línea de visión', () => {
  const ac = new AntiCheatValidator();
  const moveBad = ac.validateMovement({
    uid: 'p1',
    prevPos: { x: 100, y: 100 },
    nextPos: { x: 800, y: 100 },
    dtSeconds: 0.5,
  });
  assert.equal(moveBad.valid, false);
  assert.equal(moveBad.reason, 'TELEPORT_SUSPECT');

  const losBad = ac.validateLineOfSight({
    uid: 'p1',
    from: { x: 0, y: 50 },
    to: { x: 200, y: 50 },
    obstacles: [{ id: 'ice_wall_1', x: 90, y: 0, w: 20, h: 120 }],
  });
  assert.equal(losBad.valid, false);
  assert.equal(losBad.reason, 'LOS_BLOCKED_SHOT');
  assert.ok(ac.getLogsForPlayer('p1').length >= 2);
});

test('CombatValidator aplica lag compensation, cadencia y mitigación por armadura', () => {
  const combat = new CombatValidator();
  const shooter = { uid: 's1', x: 100, y: 100, alive: true, lastShotMs: 0, ammo: { m4a1_dragon: 30 }, coins: 0, kills: 0 };
  const target = { uid: 't1', x: 300, y: 100, alive: true, hp: 200, shield: 100, vestLvl: 2, helmetLvl: 2 };
  const players = new Map([['s1', shooter], ['t1', target]]);
  combat.recordSnapshot(players);

  const shot1 = combat.processShot({
    shooter,
    target,
    weaponId: 'm4a1_dragon',
    weaponRarity: 3,
    isHeadshot: true,
    nowMs: 1000,
  });
  assert.equal(shot1.accepted, true);
  assert.ok(shot1.damage > 0);
  assert.equal(shooter.ammo.m4a1_dragon, 29);

  // Disparo demasiado rápido rechazado por cadencia
  const rapid = combat.processShot({
    shooter,
    target,
    weaponId: 'm4a1_dragon',
    nowMs: 1040,
  });
  assert.equal(rapid.accepted, false);
  assert.equal(rapid.reason, 'RAPID_FIRE_SUSPECT');
});

test('SafeZoneController cierra radio y aplica daño fuera de zona', () => {
  const zone = new SafeZoneController({ centerX: 1200, centerY: 1200, startRadius: 1500 });
  zone.step(46); // entra en fase shrinking
  const snap = zone.step(17.5);
  assert.equal(snap.state, 'shrinking');
  assert.ok(snap.radius < 1500);

  const pOutside = { uid: 'p1', x: 3000, y: 1200, hp: 100, alive: true };
  const dmg = zone.applyStormDamage(new Map([['p1', pOutside]]), 5);
  assert.equal(dmg.length, 1);
  assert.ok(pOutside.hp < 100);
});

test('NetworkedVehicle gestiona asientos, combustible, reconciliación y colisión', () => {
  const suv = new NetworkedVehicle({ id: 'v1', type: 'suv', x: 500, y: 500 });
  assert.equal(suv.enterSeat('p1').isDriver, true);
  const res = suv.applyDriverInput({ uid: 'p1', seq: 1, throttle: 1, steer: 0.2, dtSec: 0.1 });
  assert.equal(res.ok, true);
  assert.ok(res.snapshot.fuel < 100);
  assert.equal(suv.applyDriverInput({ uid: 'p1', seq: 1, throttle: 1 }).reason, 'OLD_INPUT_SEQ');

  const hit = suv.applyCollision(450);
  assert.ok(hit.damage > 0);
});

test('Economía táctica, eventos dinámicos, pings, bots y reconexión', () => {
  const player = { uid: 'p1', coins: 1500, vestLvl: 1, weaponRarity: 1, reviveCards: 0 };
  const buy = purchaseFromVendingMachine(player, 'revive_card');
  assert.equal(buy.ok, true);
  assert.equal(player.reviveCards, 1);
  assert.equal(player.coins, 700);

  const dir = new DynamicEventDirector();
  const ev = dir.spawnEvent('locked_vault', { x: 900, y: 900, durationSec: 10 });
  assert.equal(ev.requiresKey, true);
  assert.equal(dir.tick(11).length, 0);

  const ping = createQuickPing({ uid: 'p1', teamId: 1, kind: 'need_medkit', x: 10, y: 20 });
  assert.equal(ping.ok, true);

  const bots = SmartBotFactory.fillLobby({ existingCount: 3, targetSize: 12 });
  assert.equal(bots.length, 9);

  const recon = new ReconnectionManager({ gracePeriodMs: 60_000 });
  const tok = recon.issueToken({ uid: 'p1', matchId: 'M-1', teamId: 2, nowMs: 1000 });
  assert.equal(recon.attemptReconnect(tok, 30_000).ok, true);
  assert.equal(recon.attemptReconnect(tok, 31_000).ok, false);
});
