import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../models/game_models.dart';
import '../services/map_generator.dart';
import '../services/multiplayer_service.dart';
import '../widgets/hero_sprite_painter.dart';

class _Fighter {
  final String id;
  final String name;
  final HeroProfile hero;
  final PetProfile? pet;
  WeaponDef weapon;
  final bool isPlayer;
  final bool isAlly;
  final bool isRemote;

  Offset pos;
  double angle;
  double hp;
  double maxHp;
  double shield;
  int helmetLvl;
  int vestLvl;
  int bagLvl;
  int kills;
  bool alive;
  bool isParachuting;
  bool isCrouching;
  double walkPhase;
  double fireTimer;
  double muzzleTimer;
  double hitFlash;
  double aiDecisionTimer;
  Offset aiTarget;
  String? emoteText;
  double emoteTimer;

  _Fighter({
    required this.id,
    required this.name,
    required this.hero,
    this.pet,
    required this.weapon,
    this.isPlayer = false,
    this.isAlly = false,
    this.isRemote = false,
    required this.pos,
    this.angle = 0,
    this.hp = 200,
    this.maxHp = 200,
    this.shield = 60,
    this.helmetLvl = 1,
    this.vestLvl = 1,
    this.bagLvl = 2,
    this.alive = true,
    this.isParachuting = false,
    Offset? aiTarget,
  })  : kills = 0,
        isCrouching = false,
        walkPhase = 0,
        fireTimer = 0,
        muzzleTimer = 0,
        hitFlash = 0,
        aiDecisionTimer = 0,
        emoteText = null,
        emoteTimer = 0,
        aiTarget = aiTarget ?? pos;
}

class _Bullet {
  final String ownerId;
  final bool ownerIsAllyOrPlayer;
  Offset pos;
  final Offset vel;
  final double damage;
  final double headshotChance;
  final double headshotMult;
  final Color color;
  double life;
  _Bullet({
    required this.ownerId,
    required this.ownerIsAllyOrPlayer,
    required this.pos,
    required this.vel,
    required this.damage,
    required this.headshotChance,
    required this.headshotMult,
    required this.color,
    required this.life,
  });
}

class _IceWall {
  final Offset pos;
  final double angle;
  double hp = 180;
  double life = 14;
  _IceWall({
    required this.pos,
    required this.angle,
  });
}

class _FloatingText {
  Offset pos;
  final String text;
  final Color color;
  final double size;
  double life = 0.9;
  _FloatingText({
    required this.pos,
    required this.text,
    required this.color,
    this.size = 14,
  });
}

class _KillFeedEntry {
  final String text;
  final Color color;
  double life = 4.5;
  _KillFeedEntry(this.text, this.color);
}

class MatchScreen extends StatefulWidget {
  final UserAccount account;
  final MapDef mapDef;
  final HeroProfile hero;
  final PetProfile pet;
  final WeaponDef primaryWeapon;
  final WeaponDef secondaryWeapon;
  final List<SquadMember> allies;
  final GameModeType mode;
  final HudSettings hudSettings;
  final MultiplayerService multiplayer;
  final String equippedEmoteId;

  const MatchScreen({
    super.key,
    required this.account,
    required this.mapDef,
    required this.hero,
    required this.pet,
    required this.primaryWeapon,
    required this.secondaryWeapon,
    required this.allies,
    required this.mode,
    required this.hudSettings,
    required this.multiplayer,
    this.equippedEmoteId = 'rocky',
  });

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final GeneratedMapData _mapData;
  final Random _rng = Random();

  late _Fighter _player;
  final List<_Fighter> _fighters = [];
  final List<_Bullet> _bullets = [];
  final List<_IceWall> _iceWalls = [];
  final List<_FloatingText> _floats = [];
  final List<_KillFeedEntry> _killFeed = [];

  // Inventory (NEVER spawns empty!)
  int _activeSlot = 0;
  late List<WeaponDef> _slots;
  late List<int> _magAmmo;
  late List<int> _reserveAmmo;
  int _medkits = 2;
  late int _iceWallsLeft;
  double _ep = 100;
  double _reloadProgress = 0;
  bool _isReloading = false;
  double _dashCooldown = 0;
  double _healTimer = 0;

  // Match phase & plane
  bool _inPlane = true;
  Offset _planePos = Offset.zero;
  double _planeAngle = 0;
  double _parachuteTimer = 0;

  // Safe zone
  late Offset _zoneCenter;
  late double _zoneRadius;
  late double _targetZoneRadius;

  // Airdrop
  bool _airdropSpawned = false;
  Offset? _airdropPos;

  // Stats
  int _headshots = 0;
  int _damageDealt = 0;
  int _iceWallsPlaced = 0;
  int _streakCount = 0;
  double _streakTimer = 0;
  String? _bannerText;
  double _bannerTimer = 0;
  double _screenShake = 0;
  double _elapsed = 0;
  double _netSyncTimer = 0;
  Duration _lastTick = Duration.zero;
  bool _finished = false;
  MatchResult? _result;
  int _fps = 60;
  int _fpsFrames = 0;
  double _fpsAccum = 0;

  // Input state
  Offset _joyDir = Offset.zero;
  int? _joyPointer;
  Offset _joyOrigin = Offset.zero;
  bool _firingHeld = false;

  StreamSubscription? _mpSub;

  @override
  void initState() {
    super.initState();
    _mapData = MapGenerator.generate(widget.mapDef);
    final s = widget.mapDef.worldSize;

    // Guaranteed full starter loadout!
    _slots = [widget.primaryWeapon, widget.secondaryWeapon];
    _magAmmo = [_slots[0].magSize, _slots[1].magSize];
    _reserveAmmo = [150, 120];
    _iceWallsLeft = 3 + widget.pet.extraIceWalls;

    // Plane crosses diagonally near center
    _planePos = Offset(s * 0.16, s * 0.18);
    _planeAngle = atan2(s * 0.66, s * 0.68);

    _zoneCenter = Offset(s * 0.50, s * 0.50);
    _zoneRadius = s * 0.72;
    _targetZoneRadius = s * 0.12;

    // Player fighter
    _player = _Fighter(
      id: widget.account.uid,
      name: widget.account.displayName,
      hero: widget.hero,
      pet: widget.pet,
      weapon: _slots[0],
      isPlayer: true,
      isAlly: true,
      pos: _planePos,
      helmetLvl: 1,
      vestLvl: 1,
      bagLvl: 2,
      shield: 65,
    );
    _fighters.add(_player);

    // Spawn allied squadmates (clearly visible anime characters!)
    for (var i = 0; i < widget.allies.length; i++) {
      final a = widget.allies[i];
      _fighters.add(_Fighter(
        id: a.uid,
        name: a.name,
        hero: GameCatalog.heroById(a.heroId),
        pet: GameCatalog.petById(a.petId),
        weapon: GameCatalog.weaponById(a.weaponId),
        isAlly: true,
        pos: Offset(s * 0.45 + (i - 1) * 56, s * 0.48 + 40),
        helmetLvl: 1,
        vestLvl: 1,
        bagLvl: 2,
      ));
    }

    // Spawn enemy anime bots with visible heroes & weapons!
    final enemyNames = [
      'ShadowKaze', 'ViperRD', 'ShinobiX', 'NeonFury', 'BlazeDO',
      'FrostYuki', 'AetherPro', 'Katana99', 'GhostSakura', 'Solaris',
      'KuroBlade', 'ZeroAim', 'Ryuuji', 'MikaShot',
    ];
    final enemyCount = widget.mode == GameModeType.entrenamiento ? 6 : 12;
    for (var i = 0; i < enemyCount; i++) {
      final h = GameCatalog.heroes[i % GameCatalog.heroes.length];
      final w = GameCatalog.weapons[i % (GameCatalog.weapons.length - 1)];
      final pos = _findSafeSpawn(s);
      _fighters.add(_Fighter(
        id: 'bot_$i',
        name: enemyNames[i % enemyNames.length],
        hero: h,
        weapon: w,
        pos: pos,
        hp: widget.mode == GameModeType.entrenamiento ? 130 : 175,
        maxHp: widget.mode == GameModeType.entrenamiento ? 130 : 175,
        shield: 30,
        helmetLvl: 1 + (i % 2),
        vestLvl: 1 + (i % 2),
        bagLvl: 1 + (i % 2),
      ));
    }

    // Listen to live remote WebSocket player events
    _mpSub = widget.multiplayer.events.listen((event) {
      final type = event['type'] as String? ?? '';
      if (type == 'bullet_fired') {
        final uid = event['uid'] as String? ?? '';
        if (uid == _player.id) return;
        final w = GameCatalog.weaponById(event['weaponId'] as String? ?? 'm4a1_dragon');
        final ang = (event['angle'] as num?)?.toDouble() ?? 0;
        final bx = (event['x'] as num?)?.toDouble() ?? 0;
        final by = (event['y'] as num?)?.toDouble() ?? 0;
        _bullets.add(_Bullet(
          ownerId: uid,
          ownerIsAllyOrPlayer: false,
          pos: Offset(bx, by),
          vel: Offset(cos(ang), sin(ang)) * w.bulletSpeed,
          damage: w.damage,
          headshotChance: 0.14,
          headshotMult: w.headshotMult,
          color: w.accentColor,
          life: w.range / w.bulletSpeed,
        ));
      } else if (type == 'ice_wall') {
        final bx = (event['x'] as num?)?.toDouble() ?? 0;
        final by = (event['y'] as num?)?.toDouble() ?? 0;
        final ang = (event['angle'] as num?)?.toDouble() ?? 0;
        _iceWalls.add(_IceWall(pos: Offset(bx, by), angle: ang));
      }
    });

    _ticker = createTicker(_onTick)..start();
  }

  Offset _findSafeSpawn(double s) {
    for (var k = 0; k < 20; k++) {
      final p = Offset(220 + _rng.nextDouble() * (s - 440),
          220 + _rng.nextDouble() * (s - 440));
      if (_mapData.buildings.any((b) => b.rect.inflate(26).contains(p))) continue;
      if (_mapData.riverSegments.any((r) => r.contains(p))) continue;
      return p;
    }
    return Offset(s * 0.35, s * 0.35);
  }

  void _onTick(Duration elapsed) {
    if (_finished) return;
    final dt = (_lastTick == Duration.zero
            ? 0.016
            : (elapsed - _lastTick).inMicroseconds / 1e6)
        .clamp(0.001, 0.05);
    _lastTick = elapsed;

    _elapsed += dt;
    _fpsFrames++;
    _fpsAccum += dt;
    if (_fpsAccum >= 0.5) {
      _fps = (_fpsFrames / _fpsAccum).round().clamp(1, 120);
      _fpsFrames = 0;
      _fpsAccum = 0;
    }

    _updateMatch(dt);
    setState(() {});
  }

  void _updateMatch(double dt) {
    final s = widget.mapDef.worldSize;

    // Timers
    if (_screenShake > 0) _screenShake = (_screenShake - dt * 18).clamp(0, 12);
    if (_bannerTimer > 0) {
      _bannerTimer -= dt;
      if (_bannerTimer <= 0) _bannerText = null;
    }
    if (_streakTimer > 0) {
      _streakTimer -= dt;
      if (_streakTimer <= 0) _streakCount = 0;
    }
    if (_dashCooldown > 0) _dashCooldown = (_dashCooldown - dt).clamp(0, 10);
    if (_healTimer > 0) _healTimer -= dt;

    // Free Fire style EP -> HP passive regeneration!
    if (!_inPlane && _player.alive && _player.hp < _player.maxHp && _ep > 0) {
      final conv = min(_ep, dt * 3.5);
      _ep -= conv;
      _player.hp = (_player.hp + conv).clamp(0, _player.maxHp);
    }

    // Safe zone shrinks steadily
    if (!_inPlane && _zoneRadius > _targetZoneRadius) {
      _zoneRadius = (_zoneRadius - dt * 11.5).clamp(_targetZoneRadius, s);
    }

    // Spawn Airdrop mid-match!
    if (!_airdropSpawned && _elapsed > 22) {
      _airdropSpawned = true;
      _airdropPos = Offset(s * 0.48 + (_rng.nextDouble() - 0.5) * 260,
          s * 0.48 + (_rng.nextDouble() - 0.5) * 260);
      _mapData.loot.add(MapLootItem(
        id: 'airdrop_1',
        pos: _airdropPos!,
        kind: 'airdrop',
        level: 4,
        weaponId: 'awm_glacial',
      ));
      _showBanner('¡AIRDROP NVL 4 CAYÓ!', const Color(0xFFFFD166));
      _killFeed.insert(
        0,
        _KillFeedEntry('AIRDROP cayó cerca del centro!', const Color(0xFFFFD166)),
      );
    }

    // Plane drop phase
    if (_inPlane) {
      final speed = 155.0;
      _planePos += Offset(cos(_planeAngle), sin(_planeAngle)) * speed * dt;
      _player.pos = _planePos;
      if (_planePos.dx > s * 0.84 || _planePos.dy > s * 0.84) {
        _jumpFromPlane();
      }
      return;
    }

    // Parachute phase
    if (_player.isParachuting) {
      _parachuteTimer -= dt;
      _player.pos = _moveWithCollision(_player.pos, _joyDir * 175 * dt);
      if (_parachuteTimer <= 0) {
        _player.isParachuting = false;
        _showBanner('¡EQUIPADO! ${_slots[0].name} + ${_slots[1].name}', const Color(0xFF34D399));
      }
    } else {
      // Player movement
      final petSpeed = 1.0 + widget.pet.speedBonus;
      final moveSpeed = (_player.isCrouching ? 128 : 212) * petSpeed;
      final moveVec = _joyDir * moveSpeed * dt;
      if (moveVec.distance > 0.2) {
        _player.pos = _moveWithCollision(_player.pos, moveVec);
        _player.walkPhase += dt * 13;
        if (!_firingHeld) {
          _player.angle = atan2(moveVec.dy, moveVec.dx);
        }
      }

      // Auto-loot nearby items
      if (widget.hudSettings.autoLoot) {
        _tryPickupLoot();
      }

      // Aim Assist onto nearest visible enemy
      if (widget.hudSettings.aimAssist) {
        final target = _findNearestEnemy(_player.pos, _player.weapon.range + 90);
        if (target != null && (_firingHeld || _joyDir.distance < 0.15)) {
          _player.angle = atan2(target.pos.dy - _player.pos.dy, target.pos.dx - _player.pos.dx);
        }
      }

      // Reload progress
      if (_isReloading) {
        _reloadProgress += dt / _player.weapon.reloadTime;
        if (_reloadProgress >= 1.0) {
          _completeReload();
        }
      }

      // Firing
      if (_player.fireTimer > 0) _player.fireTimer -= dt;
      if (_player.muzzleTimer > 0) _player.muzzleTimer -= dt;
      if (_firingHeld && !_isReloading && _player.fireTimer <= 0) {
        _firePlayerWeapon();
      }

      // Safe zone damage
      if ((_player.pos - _zoneCenter).distance > _zoneRadius) {
        _damageFighter(_player, 5.5 * dt, null, isZone: true);
      }
    }

    if (_player.hitFlash > 0) _player.hitFlash -= dt * 4;
    if (_player.emoteTimer > 0) {
      _player.emoteTimer -= dt;
      if (_player.emoteTimer <= 0) _player.emoteText = null;
    }

    // Sync remote WebSocket players into _fighters list
    _syncRemotePlayers();

    // Update AI allies & enemies
    for (final f in _fighters) {
      if (f.isPlayer || f.isRemote || !f.alive) continue;
      _updateAiFighter(f, dt);
    }

    // Update bullets
    for (var i = _bullets.length - 1; i >= 0; i--) {
      final b = _bullets[i];
      b.pos += b.vel * dt;
      b.life -= dt;

      var hit = b.life <= 0;
      if (!hit && _mapData.buildings.any((bd) => bd.rect.contains(b.pos))) {
        hit = true;
      }
      if (!hit) {
        for (final w in _iceWalls) {
          if ((b.pos - w.pos).distance < 26) {
            w.hp -= b.damage;
            hit = true;
            break;
          }
        }
      }
      if (!hit) {
        for (final c in _mapData.crates) {
          if (!c.broken && (b.pos - c.pos).distance < 18) {
            c.hp -= b.damage;
            if (c.hp <= 0) {
              c.broken = true;
              _mapData.loot.add(MapLootItem(
                id: 'drop_${c.id}',
                pos: c.pos,
                kind: _rng.nextBool() ? 'ice' : 'med',
              ));
            }
            hit = true;
            break;
          }
        }
      }
      if (!hit) {
        for (final f in _fighters) {
          if (!f.alive || f.isParachuting || f.id == b.ownerId) continue;
          if (b.ownerIsAllyOrPlayer && f.isAlly) continue;
          if ((b.pos - f.pos).distance < 22) {
            final isHs = _rng.nextDouble() < b.headshotChance;
            final rawDmg = b.damage * (isHs ? b.headshotMult : 1.0);
            final shooter = _fighters.where((x) => x.id == b.ownerId).firstOrNull;
            _damageFighter(f, rawDmg, shooter, isHeadshot: isHs);
            hit = true;
            break;
          }
        }
      }
      if (hit) _bullets.removeAt(i);
    }

    // Update ice walls
    _iceWalls.removeWhere((w) {
      w.life -= dt;
      return w.life <= 0 || w.hp <= 0;
    });

    // Update floating damage text
    _floats.removeWhere((ft) {
      ft.life -= dt;
      ft.pos += Offset(0, -34 * dt);
      return ft.life <= 0;
    });

    // Update kill feed
    _killFeed.removeWhere((k) {
      k.life -= dt;
      return k.life <= 0;
    });

    // Broadcast own state over WebSocket (~15 Hz)
    _netSyncTimer += dt;
    if (widget.multiplayer.isConnected && _netSyncTimer > 0.065) {
      _netSyncTimer = 0;
      widget.multiplayer.send({
        'type': 'player_update',
        'uid': _player.id,
        'name': _player.name,
        'heroId': _player.hero.id,
        'petId': _player.pet?.id ?? 'kitsune',
        'weaponId': _player.weapon.id,
        'x': _player.pos.dx,
        'y': _player.pos.dy,
        'angle': _player.angle,
        'hp': _player.hp,
        'shield': _player.shield,
        'alive': _player.alive,
        'isParachuting': _player.isParachuting,
        'helmetLvl': _player.helmetLvl,
        'vestLvl': _player.vestLvl,
        'kills': _player.kills,
      });
    }

    // Check victory / defeat
    final enemiesAlive = _fighters.where((f) => !f.isAlly && f.alive).length;
    if (!_player.alive) {
      _finishMatch(isVictory: false, placement: enemiesAlive + 2);
    } else if (enemiesAlive == 0 && widget.mode != GameModeType.entrenamiento) {
      _finishMatch(isVictory: true, placement: 1);
    }
  }

  void _syncRemotePlayers() {
    for (final rp in widget.multiplayer.remotePlayers.values) {
      if (rp.uid == _player.id) continue;
      final existing = _fighters.where((f) => f.id == rp.uid).firstOrNull;
      if (existing == null) {
        _fighters.add(_Fighter(
          id: rp.uid,
          name: rp.name,
          hero: GameCatalog.heroById(rp.heroId),
          pet: GameCatalog.petById(rp.petId),
          weapon: GameCatalog.weaponById(rp.weaponId),
          isRemote: true,
          pos: Offset(rp.x, rp.y),
          angle: rp.angle,
          hp: rp.hp,
          shield: rp.shield,
          alive: rp.alive,
          isParachuting: rp.isParachuting,
          helmetLvl: rp.helmetLvl,
          vestLvl: rp.vestLvl,
        ));
      } else {
        existing.pos = Offset.lerp(existing.pos, Offset(rp.x, rp.y), 0.35)!;
        existing.angle = rp.angle;
        existing.hp = rp.hp;
        existing.shield = rp.shield;
        existing.alive = rp.alive;
        existing.isParachuting = rp.isParachuting;
        existing.helmetLvl = rp.helmetLvl;
        existing.vestLvl = rp.vestLvl;
        existing.weapon = GameCatalog.weaponById(rp.weaponId);
      }
    }
  }

  void _updateAiFighter(_Fighter f, double dt) {
    if (f.fireTimer > 0) f.fireTimer -= dt;
    if (f.muzzleTimer > 0) f.muzzleTimer -= dt;
    if (f.hitFlash > 0) f.hitFlash -= dt * 4;

    f.aiDecisionTimer -= dt;
    if (f.aiDecisionTimer <= 0) {
      f.aiDecisionTimer = 0.9 + _rng.nextDouble() * 1.4;
      if ((f.pos - _zoneCenter).distance > _zoneRadius * 0.85) {
        f.aiTarget = _zoneCenter +
            Offset((_rng.nextDouble() - 0.5) * 180, (_rng.nextDouble() - 0.5) * 180);
      } else if (f.isAlly) {
        f.aiTarget = _player.pos +
            Offset((_rng.nextDouble() - 0.5) * 180, (_rng.nextDouble() - 0.5) * 180);
      } else {
        f.aiTarget = f.pos +
            Offset((_rng.nextDouble() - 0.5) * 280, (_rng.nextDouble() - 0.5) * 280);
      }
    }

    // Find target
    _Fighter? target;
    double bestDist = 360;
    for (final other in _fighters) {
      if (!other.alive || other.isParachuting || other.id == f.id) continue;
      if (f.isAlly == other.isAlly) continue;
      final d = (other.pos - f.pos).distance;
      if (d < bestDist) {
        bestDist = d;
        target = other;
      }
    }

    final toMove = f.aiTarget - f.pos;
    if (toMove.distance > 18) {
      final dir = toMove / toMove.distance;
      f.pos = _moveWithCollision(f.pos, dir * (f.isAlly ? 150 : 122) * dt);
      f.walkPhase += dt * 10;
      if (target == null) f.angle = atan2(dir.dy, dir.dx);
    }

    if (target != null) {
      final ang = atan2(target.pos.dy - f.pos.dy, target.pos.dx - f.pos.dx);
      f.angle = ang;
      if (f.fireTimer <= 0 && bestDist < f.weapon.range * 0.85) {
        f.fireTimer = f.weapon.fireInterval * (f.isAlly ? 1.5 : 2.35);
        f.muzzleTimer = 0.08;
        final spread = (_rng.nextDouble() - 0.5) * 0.2;
        _bullets.add(_Bullet(
          ownerId: f.id,
          ownerIsAllyOrPlayer: f.isAlly,
          pos: f.pos + Offset(cos(ang), sin(ang)) * 22,
          vel: Offset(cos(ang + spread), sin(ang + spread)) * f.weapon.bulletSpeed * 0.82,
          damage: f.weapon.damage * (f.isAlly ? 0.55 : 0.35),
          headshotChance: 0.08,
          headshotMult: 1.5,
          color: f.weapon.accentColor,
          life: 0.65,
        ));
      }
    }

    // Outside zone damage
    if ((f.pos - _zoneCenter).distance > _zoneRadius) {
      _damageFighter(f, 5.0 * dt, null, isZone: true);
    }
  }

  void _jumpFromPlane() {
    if (!_inPlane) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _inPlane = false;
      _player.isParachuting = true;
      _parachuteTimer = 2.0;
    });
  }

  void _firePlayerWeapon() {
    if (_magAmmo[_activeSlot] <= 0) {
      _startReload();
      return;
    }
    final w = _player.weapon;
    _magAmmo[_activeSlot]--;
    _player.fireTimer = w.fireInterval;
    _player.muzzleTimer = 0.09;
    _screenShake = (_screenShake + 1.8).clamp(0, 6);
    HapticFeedback.lightImpact();

    for (var p = 0; p < w.pellets; p++) {
      final spread = (_rng.nextDouble() - 0.5) * w.spread;
      final ang = _player.angle + spread;
      final spawn = _player.pos + Offset(cos(ang), sin(ang)) * 24;
      _bullets.add(_Bullet(
        ownerId: _player.id,
        ownerIsAllyOrPlayer: true,
        pos: spawn,
        vel: Offset(cos(ang), sin(ang)) * w.bulletSpeed,
        damage: w.damage,
        headshotChance: widget.hero.id == 'yuki' ? 0.28 : 0.18,
        headshotMult: w.headshotMult,
        color: w.accentColor,
        life: w.range / w.bulletSpeed,
      ));
    }

    if (widget.multiplayer.isConnected) {
      widget.multiplayer.send({
        'type': 'bullet_fired',
        'uid': _player.id,
        'weaponId': w.id,
        'x': _player.pos.dx,
        'y': _player.pos.dy,
        'angle': _player.angle,
      });
    }

    if (_magAmmo[_activeSlot] == 0) {
      _startReload();
    }
  }

  void _startReload() {
    if (_isReloading || _reserveAmmo[_activeSlot] <= 0) return;
    if (_magAmmo[_activeSlot] >= _player.weapon.magSize) return;
    setState(() {
      _isReloading = true;
      _reloadProgress = 0;
    });
  }

  void _completeReload() {
    final need = _player.weapon.magSize - _magAmmo[_activeSlot];
    final take = min(need, _reserveAmmo[_activeSlot]);
    _magAmmo[_activeSlot] += take;
    _reserveAmmo[_activeSlot] -= take;
    _isReloading = false;
    _reloadProgress = 0;
  }

  void _switchWeapon(int slot) {
    if (_activeSlot == slot) return;
    HapticFeedback.selectionClick();
    setState(() {
      _activeSlot = slot;
      _player.weapon = _slots[slot];
      _isReloading = false;
      _reloadProgress = 0;
    });
  }

  void _placeIceWall() {
    if (_iceWallsLeft <= 0 || _inPlane || _player.isParachuting) return;
    _iceWallsLeft--;
    _iceWallsPlaced++;
    final pos = _player.pos + Offset(cos(_player.angle), sin(_player.angle)) * 56;
    _iceWalls.add(_IceWall(pos: pos, angle: _player.angle));
    _floats.add(_FloatingText(
      pos: pos + const Offset(0, -18),
      text: 'PARED DE HIELO!',
      color: const Color(0xFF38BDF8),
      size: 12,
    ));
    HapticFeedback.mediumImpact();
    if (widget.multiplayer.isConnected) {
      widget.multiplayer.send({
        'type': 'ice_wall',
        'x': pos.dx,
        'y': pos.dy,
        'angle': _player.angle,
      });
    }
  }

  void _useMedkit() {
    if (_medkits <= 0 || _player.hp >= _player.maxHp || _healTimer > 0) return;
    _medkits--;
    _healTimer = 1.1;
    final healAmt = 75.0 + widget.pet.healBonus;
    _player.hp = (_player.hp + healAmt).clamp(0, _player.maxHp);
    if (widget.hero.id == 'yuki') {
      _player.shield = (_player.shield + 35).clamp(0, 100);
    }
    _floats.add(_FloatingText(
      pos: _player.pos + const Offset(0, -34),
      text: '+${healAmt.round()} HP',
      color: const Color(0xFF22C55E),
      size: 13,
    ));
  }

  void _dash() {
    if (_dashCooldown > 0 || _inPlane || _player.isParachuting) return;
    _dashCooldown = widget.hero.id == 'akira' ? 1.8 : 2.8;
    final dir = _joyDir.distance > 0.1
        ? _joyDir / _joyDir.distance
        : Offset(cos(_player.angle), sin(_player.angle));
    _player.pos = _moveWithCollision(_player.pos, dir * 82);
    _floats.add(_FloatingText(
      pos: _player.pos + const Offset(0, -30),
      text: 'DASH!',
      color: const Color(0xFFA855F7),
      size: 12,
    ));
    HapticFeedback.lightImpact();
  }

  void _tryPickupLoot() {
    for (final item in _mapData.loot) {
      if (item.picked) continue;
      if ((item.pos - _player.pos).distance > 38) continue;
      item.picked = true;
      String msg = '';
      Color col = const Color(0xFFFFD166);
      switch (item.kind) {
        case 'med':
          _medkits++;
          msg = '+1 BOTIQUÍN';
          col = const Color(0xFF22C55E);
          break;
        case 'ice':
          _iceWallsLeft++;
          msg = '+1 PARED';
          col = const Color(0xFF38BDF8);
          break;
        case 'vest':
          if (item.level > _player.vestLvl) {
            _player.vestLvl = item.level;
            _player.shield = 100;
            msg = 'CHALECO NVL ${item.level}';
          } else {
            _player.shield = (_player.shield + 30).clamp(0, 100);
            msg = '+ESCUDO';
          }
          break;
        case 'helmet':
          if (item.level > _player.helmetLvl) {
            _player.helmetLvl = item.level;
            msg = 'CASCO NVL ${item.level}';
          }
          break;
        case 'bag':
          if (item.level > _player.bagLvl) {
            _player.bagLvl = item.level;
            _reserveAmmo[0] += 60;
            _reserveAmmo[1] += 60;
            msg = 'MOCHILA NVL ${item.level}';
          }
          break;
        case 'weapon':
          _reserveAmmo[_activeSlot] += 60;
          msg = '+60 MUNICIÓN';
          break;
        case 'airdrop':
          _player.helmetLvl = 4;
          _player.vestLvl = 4;
          _player.bagLvl = 3;
          _player.shield = 100;
          _medkits += 2;
          _iceWallsLeft += 3;
          final awm = GameCatalog.weaponById('awm_glacial');
          _slots[1] = awm;
          _magAmmo[1] = awm.magSize;
          _reserveAmmo[1] += 30;
          msg = '¡AIRDROP NVL 4!';
          col = const Color(0xFFFFD166);
          break;
      }
      if (msg.isNotEmpty) {
        _floats.add(_FloatingText(
          pos: _player.pos + const Offset(0, -32),
          text: msg,
          color: col,
          size: 12,
        ));
      }
    }
  }

  void _damageFighter(
    _Fighter target,
    double rawDmg,
    _Fighter? attacker, {
    bool isHeadshot = false,
    bool isZone = false,
  }) {
    if (!target.alive) return;
    final armorMitigation = isZone ? 0.0 : (target.vestLvl * 0.08 + target.helmetLvl * 0.04).clamp(0, 0.45);
    var dmg = rawDmg * (1 - armorMitigation);

    if (!isZone && target.shield > 0) {
      final absorbed = min(target.shield, dmg * 0.5);
      target.shield -= absorbed;
      dmg -= absorbed;
    }

    target.hp -= dmg;
    target.hitFlash = 1.0;

    if (!isZone) {
      _floats.add(_FloatingText(
        pos: target.pos + Offset((_rng.nextDouble() - 0.5) * 18, -32),
        text: '${dmg.round()}${isHeadshot ? '!' : ''}',
        color: isHeadshot ? const Color(0xFFFFD166) : Colors.white,
        size: isHeadshot ? 17 : 12.5,
      ));
    }

    if (attacker != null && attacker.isPlayer) {
      _damageDealt += dmg.round();
      if (isHeadshot) _headshots++;
    }

    if (target.hp <= 0) {
      target.hp = 0;
      target.alive = false;
      final killerName = attacker?.name ?? 'Tormenta';
      _killFeed.insert(
        0,
        _KillFeedEntry(
          '$killerName eliminó a ${target.name}${isHeadshot ? ' (HEADSHOT)' : ''}',
          (attacker?.isPlayer ?? false)
              ? const Color(0xFFFFD166)
              : const Color(0xFFFF7AA2),
        ),
      );
      if (attacker != null) {
        attacker.kills++;
        if (attacker.isPlayer) {
          _streakCount++;
          _streakTimer = 5.0;
          HapticFeedback.heavyImpact();
          if (_streakCount == 2) {
            _showBanner('¡DOBLE KILL!', const Color(0xFFFFB703));
          } else if (_streakCount == 3) {
            _showBanner('¡TRIPLE KILL!', const Color(0xFFFF4D5A));
          } else if (_streakCount >= 4) {
            _showBanner('¡RAMPAGE x$_streakCount!', const Color(0xFFA855F7));
          } else if (isHeadshot) {
            _showBanner('¡HEADSHOT!', const Color(0xFFFFD166));
          }
          if (widget.hero.id == 'kairo') {
            _player.hp = (_player.hp + 20).clamp(0, _player.maxHp);
          }
        }
      }
      // In training mode respawn bots automatically so practice never stops!
      if (widget.mode == GameModeType.entrenamiento && !target.isAlly) {
        Future.delayed(const Duration(seconds: 2), () {
          if (!mounted || _finished) return;
          target.alive = true;
          target.hp = target.maxHp;
          target.pos = _findSafeSpawn(widget.mapDef.worldSize);
        });
      }
    }
  }

  void _showBanner(String text, Color color) {
    _bannerText = text;
    _bannerTimer = 2.0;
  }

  _Fighter? _findNearestEnemy(Offset from, double maxRange) {
    _Fighter? best;
    double bestDist = maxRange;
    for (final f in _fighters) {
      if (!f.alive || f.isAlly || f.isParachuting) continue;
      final d = (f.pos - from).distance;
      if (d < bestDist) {
        bestDist = d;
        best = f;
      }
    }
    return best;
  }

  Offset _moveWithCollision(Offset pos, Offset delta) {
    final s = widget.mapDef.worldSize;
    var next = Offset(
      (pos.dx + delta.dx).clamp(32.0, s - 32.0),
      (pos.dy + delta.dy).clamp(32.0, s - 32.0),
    );
    for (final b in _mapData.buildings) {
      if (b.rect.inflate(16).contains(next)) {
        // Slide along walls cleanly
        final tryX = Offset(next.dx, pos.dy);
        final tryY = Offset(pos.dx, next.dy);
        if (!b.rect.inflate(16).contains(tryX)) {
          next = tryX;
        } else if (!b.rect.inflate(16).contains(tryY)) {
          next = tryY;
        } else {
          next = pos;
        }
      }
    }
    return next;
  }

  void _finishMatch({required bool isVictory, required int placement}) {
    if (_finished) return;
    _finished = true;
    _ticker.stop();
    final total = _fighters.length;
    final rewardGold = (isVictory ? 900 : 220) + _player.kills * 85 + _headshots * 40;
    final rewardXp = (isVictory ? 280 : 90) + _player.kills * 30;
    final rankDelta = isVictory ? 42 + _player.kills * 3 : (placement <= 4 ? 14 : -8);

    setState(() {
      _result = MatchResult(
        isVictory: isVictory,
        placement: placement,
        totalPlayers: total,
        kills: _player.kills,
        headshots: _headshots,
        damageDealt: _damageDealt,
        iceWallsPlaced: _iceWallsPlaced,
        survivalSeconds: _elapsed.round(),
        rewardGold: rewardGold,
        rewardXp: rewardXp,
        rankDelta: rankDelta,
        mapName: widget.mapDef.name,
        modeName: GameCatalog.modeLabel(widget.mode),
      );
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _mpSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aliveCount = _fighters.where((f) => f.alive).length;
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final vw = constraints.maxWidth;
          final vh = constraints.maxHeight;
          final camX = _player.pos.dx - vw / 2 + (_rng.nextDouble() - 0.5) * _screenShake;
          final camY = _player.pos.dy - vh / 2 + (_rng.nextDouble() - 0.5) * _screenShake;

          return Stack(
            children: [
              // World Battle Canvas with visible anime characters!
              Positioned.fill(
                child: Listener(
                  onPointerDown: (e) {
                    if (e.position.dx < vw * 0.48 && _joyPointer == null) {
                      _joyPointer = e.pointer;
                      _joyOrigin = e.position;
                    }
                  },
                  onPointerMove: (e) {
                    if (e.pointer == _joyPointer) {
                      final delta = e.position - _joyOrigin;
                      final dist = delta.distance;
                      const maxR = 48.0;
                      _joyDir = dist > maxR ? delta / dist : delta / maxR;
                    }
                  },
                  onPointerUp: (e) {
                    if (e.pointer == _joyPointer) {
                      _joyPointer = null;
                      _joyDir = Offset.zero;
                    }
                  },
                  child: CustomPaint(
                    painter: _MatchWorldPainter(
                      mapData: _mapData,
                      camOffset: Offset(camX, camY),
                      fighters: _fighters,
                      bullets: _bullets,
                      iceWalls: _iceWalls,
                      floats: _floats,
                      zoneCenter: _zoneCenter,
                      zoneRadius: _zoneRadius,
                      inPlane: _inPlane,
                      planePos: _planePos,
                      planeAngle: _planeAngle,
                      airdropPos: _airdropPos,
                      time: _elapsed,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),

              // Plane Jump Overlay
              if (_inPlane)
                Positioned(
                  bottom: 34,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD166),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: _jumpFromPlane,
                      icon: const Icon(Icons.paragliding, size: 22),
                      label: Text(
                        '¡SALTAR EN ${widget.mapDef.name}!',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.5),
                      ),
                    ),
                  ),
                ),

              // Top Match HUD
              Positioned(
                top: 10,
                left: 12,
                right: 12,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Minimap radar
                    Container(
                      width: 108,
                      height: 108,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: widget.mapDef.accentGlow, width: 1.6),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: CustomPaint(
                        painter: _MinimapPainter(
                          mapData: _mapData,
                          fighters: _fighters,
                          zoneCenter: _zoneCenter,
                          zoneRadius: _zoneRadius,
                          airdropPos: _airdropPos,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Kill Feed
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _killFeed
                            .take(3)
                            .map((k) => Container(
                                  margin: const EdgeInsets.only(bottom: 3),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    k.text,
                                    style: TextStyle(
                                      color: k.color,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                    // Alive / Kills / FPS badges
                    Row(
                      children: [
                        _hudChip('VIVOS', '$aliveCount', const Color(0xFF22C55E)),
                        const SizedBox(width: 6),
                        _hudChip('BAJAS', '${_player.kills}', const Color(0xFFFF4D5A)),
                        if (widget.hudSettings.showFps) ...[
                          const SizedBox(width: 6),
                          _hudChip('FPS', '$_fps', const Color(0xFF38BDF8)),
                        ],
                        const SizedBox(width: 6),
                        IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.exit_to_app, color: Colors.white, size: 18),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Center Killstreak Banner
              if (_bannerText != null)
                Positioned(
                  top: 76,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFFFD166), width: 1.8),
                      ),
                      child: Text(
                        _bannerText!,
                        style: const TextStyle(
                          color: Color(0xFFFFD166),
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ),
                  ),
                ),

              // Bottom-center HP / Armor / Weapon Slots
              if (!_inPlane && !_finished)
                Positioned(
                  bottom: 10,
                  left: vw * 0.25,
                  right: vw * 0.28,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Equipped armor pills
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _gearBadge('CASCO', _player.helmetLvl),
                          const SizedBox(width: 6),
                          _gearBadge('CHALECO', _player.vestLvl),
                          const SizedBox(width: 6),
                          _gearBadge('MOCHILA', _player.bagLvl),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Shield & HP bars
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: (_player.shield / 100).clamp(0, 1),
                                minHeight: 4,
                                backgroundColor: Colors.white12,
                                color: const Color(0xFF38BDF8),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: LinearProgressIndicator(
                                      value: (_player.hp / _player.maxHp).clamp(0, 1),
                                      minHeight: 8,
                                      backgroundColor: Colors.white12,
                                      color: _player.hp > 70
                                          ? const Color(0xFF22C55E)
                                          : const Color(0xFFFF4D5A),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${_player.hp.round()}/${_player.maxHp.round()}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'EP ${_ep.round()}',
                                  style: const TextStyle(
                                    color: Color(0xFFFFD166),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      // Primary / Secondary weapon switcher
                      Row(
                        children: List.generate(2, (i) {
                          final w = _slots[i];
                          final active = _activeSlot == i;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => _switchWeapon(i),
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                decoration: BoxDecoration(
                                  color: active
                                      ? w.color.withValues(alpha: 0.35)
                                      : Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: active ? const Color(0xFFFFD166) : Colors.white24,
                                    width: active ? 2 : 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      w.name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      _isReloading && active
                                          ? 'REC...'
                                          : '${_magAmmo[i]}/${_reserveAmmo[i]}',
                                      style: const TextStyle(
                                        color: Color(0xFFFFE082),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),

              // Virtual Joystick visual indicator (bottom-left)
              if (!_inPlane && !_finished)
                Positioned(
                  left: 34,
                  bottom: 28,
                  child: IgnorePointer(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.09),
                        border: Border.all(color: Colors.white24, width: 2),
                      ),
                      child: Center(
                        child: Transform.translate(
                          offset: _joyDir * 28,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFFFD166).withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // Custom HUD Action Buttons (respecting HUD Editor layout!)
              if (!_inPlane && !_finished) ...[
                _buildHudButton('fire', vw, vh, Icons.gps_fixed, 'FIRE',
                    const Color(0xFFFF4D5A),
                    onDown: () => _firingHeld = true,
                    onUp: () => _firingHeld = false),
                _buildHudButton('ice', vw, vh, Icons.shield, '$_iceWallsLeft',
                    const Color(0xFF38BDF8),
                    onTap: _placeIceWall),
                _buildHudButton('med', vw, vh, Icons.medical_services, '$_medkits',
                    const Color(0xFF22C55E),
                    onTap: _useMedkit),
                _buildHudButton('reload', vw, vh, Icons.refresh, 'REC',
                    const Color(0xFFFFB703),
                    onTap: _startReload),
                _buildHudButton('dash', vw, vh, Icons.flash_on,
                    _dashCooldown > 0 ? _dashCooldown.ceil().toString() : 'DASH',
                    const Color(0xFFA855F7),
                    onTap: _dash),
                _buildHudButton('crouch', vw, vh, Icons.accessibility_new,
                    _player.isCrouching ? 'BAJO' : 'ALTO',
                    const Color(0xFF94A3B8),
                    onTap: () => setState(() => _player.isCrouching = !_player.isCrouching)),
                // Quick emote button (tap = equipped emote / Rocky dance, long-press = selector)
                Positioned(
                  right: 12,
                  top: 62,
                  child: GestureDetector(
                    onTap: () {
                      final emote = GameCatalog.emoteById(widget.equippedEmoteId);
                      setState(() {
                        _player.emoteText = emote.bubbleText;
                        _player.emoteTimer = emote.durationSec;
                      });
                      _floats.add(_FloatingText(
                        pos: _player.pos + const Offset(0, -34),
                        text: emote.isDance ? '♪ ${emote.name}!' : emote.bubbleText,
                        color: emote.color,
                        size: 13,
                      ));
                      widget.multiplayer.send({
                        'type': 'emote',
                        'uid': widget.account.uid,
                        'emoteId': emote.id,
                        'text': emote.bubbleText,
                      });
                    },
                    onLongPress: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: const Color(0xFF0E1322),
                        builder: (ctx) {
                          final unlocked = GameCatalog.emotes
                              .where((e) =>
                                  e.isFree ||
                                  widget.account.unlockedEmoteIds.contains(e.id))
                              .toList();
                          return Padding(
                            padding: const EdgeInsets.all(14),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: unlocked.map((e) {
                                return ActionChip(
                                  backgroundColor: e.color.withValues(alpha: 0.2),
                                  side: BorderSide(color: e.color),
                                  label: Text(
                                    '${e.emoji} ${e.name}${e.isFree ? ' (GRATIS)' : ''}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    setState(() {
                                      _player.emoteText = e.bubbleText;
                                      _player.emoteTimer = e.durationSec;
                                    });
                                    widget.multiplayer.send({
                                      'type': 'emote',
                                      'uid': widget.account.uid,
                                      'emoteId': e.id,
                                      'text': e.bubbleText,
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                          );
                        },
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFFFB703).withValues(alpha: 0.8),
                        ),
                      ),
                      child: Text(
                        GameCatalog.emoteById(widget.equippedEmoteId).emoji,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                  ),
                ),
              ],

              // Results Screen (BOOYAH! / ELIMINADO)
              if (_result != null) _buildResultsOverlay(_result!),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHudButton(
    String key,
    double vw,
    double vh,
    IconData icon,
    String label,
    Color color, {
    VoidCallback? onTap,
    VoidCallback? onDown,
    VoidCallback? onUp,
  }) {
    final layout = widget.hudSettings.buttons[key]!;
    return Positioned(
      left: layout.xFrac * vw - layout.size / 2,
      top: layout.yFrac * vh - layout.size / 2,
      child: Opacity(
        opacity: layout.opacity,
        child: GestureDetector(
          onTap: onTap,
          onTapDown: (_) => onDown?.call(),
          onTapUp: (_) => onUp?.call(),
          onTapCancel: () => onUp?.call(),
          child: Container(
            width: layout.size,
            height: layout.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.34),
              border: Border.all(color: color, width: 2.2),
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 10)],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: layout.size * 0.36),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: (layout.size * 0.16).clamp(8, 12),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hudChip(String label, String value, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.7)),
        ),
        child: Row(
          children: [
            Text(label, style: const TextStyle(color: Colors.white60, fontSize: 9.5, fontWeight: FontWeight.w700)),
            const SizedBox(width: 5),
            Text(value, style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.w900)),
          ],
        ),
      );

  Widget _gearBadge(String label, int lvl) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: lvl >= 4
                ? const Color(0xFFFFD166)
                : lvl >= 2
                    ? const Color(0xFF38BDF8)
                    : Colors.white24,
          ),
        ),
        child: Text(
          '$label N$lvl',
          style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900),
        ),
      );

  Widget _buildResultsOverlay(MatchResult r) {
    return Container(
      color: Colors.black.withValues(alpha: 0.8),
      child: Center(
        child: Container(
          width: 520,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1322),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: r.isVictory ? const Color(0xFFFFD166) : const Color(0xFFFF4D5A),
              width: 2.5,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  widget.hero.lobbyAsset,
                  width: 150,
                  height: 195,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.isVictory ? '¡BOOYAH!' : '#${r.placement} ELIMINADO',
                      style: TextStyle(
                        color: r.isVictory ? const Color(0xFFFFD166) : const Color(0xFFFF4D5A),
                        fontWeight: FontWeight.w900,
                        fontSize: 28,
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      '${r.mapName} • ${r.modeName} • ${r.survivalSeconds}s',
                      style: const TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        _resStat('BAJAS', '${r.kills}'),
                        _resStat('HEADSHOTS', '${r.headshots}'),
                        _resStat('DAÑO', '${r.damageDealt}'),
                        _resStat('PAREDES', '${r.iceWallsPlaced}'),
                        _resStat('ORO', '+${r.rewardGold}'),
                        _resStat('RANGO', '${r.rankDelta >= 0 ? '+' : ''}${r.rankDelta} RP'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD166),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        onPressed: () => Navigator.of(context).pop(r),
                        child: const Text(
                          'VOLVER AL LOBBY',
                          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resStat(String label, String value) => SizedBox(
        width: 90,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
            Text(label, style: const TextStyle(color: Colors.white54, fontSize: 9.5)),
          ],
        ),
      );
}

class _MatchWorldPainter extends CustomPainter {
  final GeneratedMapData mapData;
  final Offset camOffset;
  final List<_Fighter> fighters;
  final List<_Bullet> bullets;
  final List<_IceWall> iceWalls;
  final List<_FloatingText> floats;
  final Offset zoneCenter;
  final double zoneRadius;
  final bool inPlane;
  final Offset planePos;
  final double planeAngle;
  final Offset? airdropPos;
  final double time;

  _MatchWorldPainter({
    required this.mapData,
    required this.camOffset,
    required this.fighters,
    required this.bullets,
    required this.iceWalls,
    required this.floats,
    required this.zoneCenter,
    required this.zoneRadius,
    required this.inPlane,
    required this.planePos,
    required this.planeAngle,
    required this.airdropPos,
    required this.time,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final def = mapData.def;
    final s = def.worldSize;

    // Ground base
    canvas.drawRect(Offset.zero & size, Paint()..color = def.groundColor);

    canvas.save();
    canvas.translate(-camOffset.dx, -camOffset.dy);

    // Subtle terrain checker tiles for rich sense of speed & movement
    final tilePaint = Paint()..color = def.groundAltColor;
    for (double x = 0; x < s; x += 240) {
      for (double y = 0; y < s; y += 240) {
        if (((x ~/ 240) + (y ~/ 240)).isEven) {
          canvas.drawRect(Rect.fromLTWH(x, y, 240, 240), tilePaint);
        }
      }
    }

    // Water river
    final waterPaint = Paint()..color = def.waterColor;
    for (final r in mapData.riverSegments) {
      canvas.drawRect(r, waterPaint);
      // Shimmer waves
      final wavePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..strokeWidth = 2;
      for (double y = r.top + (time * 30) % 48; y < r.bottom; y += 48) {
        canvas.drawLine(Offset(r.left + 12, y), Offset(r.right - 12, y), wavePaint);
      }
    }

    // Roads
    final roadPaint = Paint()..color = def.roadColor;
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 2.5;
    for (final r in mapData.roads) {
      canvas.drawRect(r, roadPaint);
      if (r.width > r.height) {
        for (double x = r.left; x < r.right; x += 48) {
          canvas.drawLine(Offset(x, r.center.dy), Offset(x + 22, r.center.dy), dashPaint);
        }
      } else {
        for (double y = r.top; y < r.bottom; y += 48) {
          canvas.drawLine(Offset(r.center.dx, y), Offset(r.center.dx, y + 22), dashPaint);
        }
      }
    }

    // Bridges
    for (final b in mapData.bridges) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(b, const Radius.circular(6)),
        Paint()..color = def.bridgeColor,
      );
      canvas.drawRect(
        b,
        Paint()
          ..color = def.accentGlow.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    // Stealth bushes under fighters
    for (final t in mapData.trees.where((x) => x.isBush)) {
      canvas.drawCircle(t.pos, t.radius, Paint()..color = t.color.withValues(alpha: 0.72));
    }

    // Ground Loot items (glowing icons!)
    for (final item in mapData.loot) {
      if (item.picked) continue;
      final isDrop = item.kind == 'airdrop';
      final pulse = 1 + sin(time * 5) * 0.14;
      final color = isDrop
          ? const Color(0xFFFFD166)
          : item.kind == 'med'
              ? const Color(0xFF22C55E)
              : item.kind == 'ice'
                  ? const Color(0xFF38BDF8)
                  : item.kind == 'weapon'
                      ? const Color(0xFFFF4D5A)
                      : const Color(0xFFA855F7);
      canvas.drawCircle(
        item.pos,
        (isDrop ? 24 : 13) * pulse,
        Paint()..color = color.withValues(alpha: 0.25),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: item.pos, width: isDrop ? 28 : 14, height: isDrop ? 28 : 14),
          const Radius.circular(4),
        ),
        Paint()..color = color,
      );
      if (isDrop) {
        // Smoke flare pillar
        canvas.drawLine(
          item.pos,
          item.pos + Offset(sin(time * 3) * 14, -75),
          Paint()
            ..color = const Color(0xFFFF6B35).withValues(alpha: 0.45)
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // Destructible Crates
    for (final c in mapData.crates) {
      if (c.broken) continue;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c.pos, width: 26, height: 26),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFF8D5524),
      );
      canvas.drawLine(
        c.pos + const Offset(-10, -10),
        c.pos + const Offset(10, 10),
        Paint()
          ..color = const Color(0xFF5C3317)
          ..strokeWidth = 2,
      );
    }

    // Buildings with soft drop shadows
    for (final b in mapData.buildings) {
      canvas.drawRect(
        b.rect.shift(const Offset(10, 12)),
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(b.rect, const Radius.circular(6)),
        Paint()..color = b.roofColor,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(b.rect.deflate(6), const Radius.circular(4)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.14)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      if (b.isTorii) {
        canvas.drawRect(
          b.rect,
          Paint()
            ..color = const Color(0xFFFF4D5A)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4,
        );
      }
    }

    // Ice walls
    for (final w in iceWalls) {
      canvas.save();
      canvas.translate(w.pos.dx, w.pos.dy);
      canvas.rotate(w.angle + pi / 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 64, height: 14),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.85),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 64, height: 14),
          const Radius.circular(6),
        ),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.restore();
    }

    // POI Labels directly on ground
    for (final p in mapData.poiLabels) {
      final tp = TextPainter(
        text: TextSpan(
          text: p.$2,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.35),
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p.$1 - Offset(tp.width / 2, tp.height / 2));
    }

    // VISIBLE ANIME CHARACTERS (sorted by Y for clean depth!)
    final sorted = fighters.where((f) => f.alive).toList()
      ..sort((a, b) => a.pos.dy.compareTo(b.pos.dy));
    for (final f in sorted) {
      if (inPlane && f.isPlayer) continue;
      final inBush = mapData.trees
          .any((t) => t.isBush && (t.pos - f.pos).distance < t.radius);
      HeroSpriteRenderer.drawCharacter(
        canvas: canvas,
        pos: f.pos,
        angle: f.angle,
        hero: f.hero,
        weapon: f.weapon,
        name: f.isPlayer ? 'TÚ (${f.hero.name})' : f.name,
        hp: f.hp,
        maxHp: f.maxHp,
        shield: f.shield,
        helmetLvl: f.helmetLvl,
        vestLvl: f.vestLvl,
        bagLvl: f.bagLvl,
        walkPhase: f.walkPhase,
        isPlayer: f.isPlayer,
        isAlly: f.isAlly,
        isCrouching: f.isCrouching,
        isParachuting: f.isParachuting,
        isFiring: f.muzzleTimer > 0,
        hitFlash: f.hitFlash,
        inBush: inBush,
        emoteText: f.emoteText,
        pet: f.pet,
        scale: f.isPlayer ? 1.18 : 1.05,
        time: time,
      );
    }

    // Bullet tracers
    for (final b in bullets) {
      final tail = b.pos - b.vel * 0.028;
      canvas.drawLine(
        tail,
        b.pos,
        Paint()
          ..color = b.color
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
    }

    // Tree canopies slightly overhead for depth
    for (final t in mapData.trees.where((x) => !x.isBush)) {
      canvas.drawCircle(
        t.pos + const Offset(5, 6),
        t.radius,
        Paint()..color = Colors.black.withValues(alpha: 0.24),
      );
      canvas.drawCircle(
        t.pos,
        t.radius,
        Paint()..color = t.color.withValues(alpha: 0.82),
      );
      canvas.drawCircle(
        t.pos + Offset(-t.radius * 0.22, -t.radius * 0.22),
        t.radius * 0.45,
        Paint()..color = Colors.white.withValues(alpha: 0.18),
      );
    }

    // Plane over island
    if (inPlane) {
      canvas.save();
      canvas.translate(planePos.dx, planePos.dy);
      canvas.rotate(planeAngle);
      // Wings
      canvas.drawRect(
        const Rect.fromLTWH(-18, -68, 36, 136),
        Paint()..color = const Color(0xFF475569),
      );
      // Fuselage
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-52, -14, 104, 28),
          const Radius.circular(14),
        ),
        Paint()..color = const Color(0xFFCBD5E1),
      );
      // Stripe
      canvas.drawRect(
        const Rect.fromLTWH(-38, -4, 76, 8),
        Paint()..color = const Color(0xFFFF3B5C),
      );
      canvas.restore();
    }

    // Electric Safe Zone Ring
    final zonePath = Path()
      ..addRect(Rect.fromLTWH(-400, -400, s + 800, s + 800))
      ..addOval(Rect.fromCircle(center: zoneCenter, radius: zoneRadius))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      zonePath,
      Paint()..color = def.zoneColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      zoneCenter,
      zoneRadius,
      Paint()
        ..color = def.zoneColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5,
    );

    // Floating damage & loot texts
    for (final ft in floats) {
      final tp = TextPainter(
        text: TextSpan(
          text: ft.text,
          style: TextStyle(
            color: ft.color.withValues(alpha: ft.life.clamp(0.0, 1.0)),
            fontSize: ft.size,
            fontWeight: FontWeight.w900,
            shadows: const [Shadow(color: Colors.black, blurRadius: 4)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, ft.pos - Offset(tp.width / 2, 0));
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MatchWorldPainter oldDelegate) => true;
}

class _MinimapPainter extends CustomPainter {
  final GeneratedMapData mapData;
  final List<_Fighter> fighters;
  final Offset zoneCenter;
  final double zoneRadius;
  final Offset? airdropPos;

  _MinimapPainter({
    required this.mapData,
    required this.fighters,
    required this.zoneCenter,
    required this.zoneRadius,
    this.airdropPos,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / mapData.def.worldSize;
    canvas.drawRect(Offset.zero & size, Paint()..color = mapData.def.groundColor.withValues(alpha: 0.85));

    for (final r in mapData.riverSegments) {
      canvas.drawRect(
        Rect.fromLTWH(r.left * scale, r.top * scale, r.width * scale, r.height * scale),
        Paint()..color = mapData.def.waterColor,
      );
    }
    for (final r in mapData.roads) {
      canvas.drawRect(
        Rect.fromLTWH(r.left * scale, r.top * scale, r.width * scale, r.height * scale),
        Paint()..color = mapData.def.roadColor,
      );
    }
    for (final b in mapData.buildings) {
      canvas.drawRect(
        Rect.fromLTWH(
          b.rect.left * scale,
          b.rect.top * scale,
          b.rect.width * scale,
          b.rect.height * scale,
        ),
        Paint()..color = Colors.white54,
      );
    }

    // Zone circle
    canvas.drawCircle(
      zoneCenter * scale,
      zoneRadius * scale,
      Paint()
        ..color = mapData.def.zoneColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    if (airdropPos != null) {
      canvas.drawCircle(
        airdropPos! * scale,
        3.5,
        Paint()..color = const Color(0xFFFFD166),
      );
    }

    for (final f in fighters) {
      if (!f.alive) continue;
      final col = f.isPlayer
          ? const Color(0xFFFFD166)
          : f.isAlly
              ? const Color(0xFF38BDF8)
              : const Color(0xFFFF4D5A);
      canvas.drawCircle(
        f.pos * scale,
        f.isPlayer ? 3.8 : 2.3,
        Paint()..color = col,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MinimapPainter oldDelegate) => true;
}
