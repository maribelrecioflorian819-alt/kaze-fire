import 'package:material_ui/material_ui.dart';

enum AuthProviderType { google, local, guest }

enum FriendStatus { online, inMatch, offline }

enum GameModeType { clasificatoria, dueloEscuadra, salaPrivada, entrenamiento }

enum SquadSizeMode { solo, duo, escuadra }

enum ParticleKind { sakura, neon, snow }

enum WeaponCategory { ar, smg, sniper, shotgun, melee }

class HeroProfile {
  final String id;
  final String name;
  final String role;
  final String quote;
  final String skillName;
  final String skillDesc;
  final String avatarAsset;
  final String lobbyAsset;
  final Color primaryColor;
  final Color accentColor;
  final Color hairColor;
  final Color outfitColor;
  final int priceGold;
  final int priceDiamonds;

  const HeroProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.quote,
    required this.skillName,
    required this.skillDesc,
    required this.avatarAsset,
    required this.lobbyAsset,
    required this.primaryColor,
    required this.accentColor,
    required this.hairColor,
    required this.outfitColor,
    this.priceGold = 0,
    this.priceDiamonds = 0,
  });
}

class PetProfile {
  final String id;
  final String name;
  final String passiveTitle;
  final String passiveDesc;
  final Color primaryColor;
  final Color glowColor;
  final int extraIceWalls;
  final double speedBonus;
  final double healBonus;
  final int priceDiamonds;

  const PetProfile({
    required this.id,
    required this.name,
    required this.passiveTitle,
    required this.passiveDesc,
    required this.primaryColor,
    required this.glowColor,
    this.extraIceWalls = 0,
    this.speedBonus = 0,
    this.healBonus = 0,
    this.priceDiamonds = 0,
  });
}

class WeaponDef {
  final String id;
  final String name;
  final String skinName;
  final WeaponCategory category;
  final String rarity;
  final double damage;
  final double headshotMult;
  final double fireInterval; // seconds
  final double range;
  final int magSize;
  final double reloadTime;
  final int pellets;
  final double spread;
  final double bulletSpeed;
  final Color color;
  final Color accentColor;
  final int priceGold;
  final int priceDiamonds;

  const WeaponDef({
    required this.id,
    required this.name,
    required this.skinName,
    required this.category,
    required this.rarity,
    required this.damage,
    required this.headshotMult,
    required this.fireInterval,
    required this.range,
    required this.magSize,
    required this.reloadTime,
    this.pellets = 1,
    this.spread = 0.03,
    this.bulletSpeed = 980,
    required this.color,
    required this.accentColor,
    this.priceGold = 0,
    this.priceDiamonds = 0,
  });
}

class EmoteDef {
  final String id;
  final String name;
  final String emoji;
  final String description;
  final String rarity;
  final Color color;
  final Color accentColor;
  final bool isDance;
  final bool isFree;
  final int priceGold;
  final int priceDiamonds;
  final double durationSec;

  const EmoteDef({
    required this.id,
    required this.name,
    required this.emoji,
    required this.description,
    required this.rarity,
    required this.color,
    required this.accentColor,
    this.isDance = false,
    this.isFree = false,
    this.priceGold = 0,
    this.priceDiamonds = 0,
    this.durationSec = 2.6,
  });

  String get bubbleText => '$emoji $name';
}

class MapDef {
  final String id;
  final String name;
  final String subtitle;
  final String previewAsset;
  final ParticleKind particleKind;
  final Color groundColor;
  final Color groundAltColor;
  final Color roadColor;
  final Color waterColor;
  final Color bridgeColor;
  final Color buildingRoofA;
  final Color buildingRoofB;
  final Color accentGlow;
  final Color zoneColor;
  final double worldSize;
  final List<String> pois;

  const MapDef({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.previewAsset,
    required this.particleKind,
    required this.groundColor,
    required this.groundAltColor,
    required this.roadColor,
    required this.waterColor,
    required this.bridgeColor,
    required this.buildingRoofA,
    required this.buildingRoofB,
    required this.accentGlow,
    required this.zoneColor,
    this.worldSize = 2400,
    required this.pois,
  });
}

class UserAccount {
  final String uid;
  final String displayName;
  final String email;
  final AuthProviderType provider;
  final String? photoUrl;
  final String avatarHeroId;
  final int level;
  final int xp;
  final int gold;
  final int diamonds;
  final int rankPoints;
  final int matchesPlayed;
  final int wins;
  final int kills;
  final int headshots;
  final int booyahPassXp;
  final bool isGoogleVerified;
  final List<String> unlockedHeroIds;
  final List<String> unlockedPetIds;
  final List<String> unlockedWeaponIds;
  final List<String> unlockedEmoteIds;
  final List<String> claimedMissionIds;

  const UserAccount({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.provider,
    this.photoUrl,
    this.avatarHeroId = 'kairo',
    this.level = 12,
    this.xp = 340,
    this.gold = 4500,
    this.diamonds = 320,
    this.rankPoints = 2480,
    this.matchesPlayed = 0,
    this.wins = 0,
    this.kills = 0,
    this.headshots = 0,
    this.booyahPassXp = 180,
    this.isGoogleVerified = false,
    this.unlockedHeroIds = const ['kairo', 'yuki', 'akira'],
    this.unlockedPetIds = const ['kitsune', 'lobo'],
    this.unlockedWeaponIds = const ['m4a1_dragon', 'mp40_sakura', 'm1887_furia'],
    this.unlockedEmoteIds = const ['rocky', 'gg_flame'],
    this.claimedMissionIds = const [],
  });

  String get rankTitle {
    if (rankPoints >= 3600) return 'MAESTRO';
    if (rankPoints >= 3100) return 'HEROICO';
    if (rankPoints >= 2600) return 'DIAMANTE IV';
    if (rankPoints >= 2100) return 'PLATINO II';
    if (rankPoints >= 1600) return 'ORO I';
    return 'BRONCE III';
  }

  Color get rankColor {
    if (rankPoints >= 3600) return const Color(0xFFFF3E7F);
    if (rankPoints >= 3100) return const Color(0xFFFF5252);
    if (rankPoints >= 2600) return const Color(0xFF38D9FF);
    if (rankPoints >= 2100) return const Color(0xFF4CE5B1);
    if (rankPoints >= 1600) return const Color(0xFFFFC857);
    return const Color(0xFFD09C68);
  }

  String get providerLabel {
    switch (provider) {
      case AuthProviderType.google:
        return isGoogleVerified ? 'Google OAuth' : 'Google';
      case AuthProviderType.local:
        return 'Cuenta Wandel';
      case AuthProviderType.guest:
        return 'Invitado';
    }
  }

  UserAccount copyWith({
    String? uid,
    String? displayName,
    String? email,
    AuthProviderType? provider,
    String? photoUrl,
    String? avatarHeroId,
    int? level,
    int? xp,
    int? gold,
    int? diamonds,
    int? rankPoints,
    int? matchesPlayed,
    int? wins,
    int? kills,
    int? headshots,
    int? booyahPassXp,
    bool? isGoogleVerified,
    List<String>? unlockedHeroIds,
    List<String>? unlockedPetIds,
    List<String>? unlockedWeaponIds,
    List<String>? unlockedEmoteIds,
    List<String>? claimedMissionIds,
  }) {
    return UserAccount(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      provider: provider ?? this.provider,
      photoUrl: photoUrl ?? this.photoUrl,
      avatarHeroId: avatarHeroId ?? this.avatarHeroId,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      gold: gold ?? this.gold,
      diamonds: diamonds ?? this.diamonds,
      rankPoints: rankPoints ?? this.rankPoints,
      matchesPlayed: matchesPlayed ?? this.matchesPlayed,
      wins: wins ?? this.wins,
      kills: kills ?? this.kills,
      headshots: headshots ?? this.headshots,
      booyahPassXp: booyahPassXp ?? this.booyahPassXp,
      isGoogleVerified: isGoogleVerified ?? this.isGoogleVerified,
      unlockedHeroIds: unlockedHeroIds ?? this.unlockedHeroIds,
      unlockedPetIds: unlockedPetIds ?? this.unlockedPetIds,
      unlockedWeaponIds: unlockedWeaponIds ?? this.unlockedWeaponIds,
      unlockedEmoteIds: unlockedEmoteIds ?? this.unlockedEmoteIds,
      claimedMissionIds: claimedMissionIds ?? this.claimedMissionIds,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'provider': provider.name,
        'photoUrl': photoUrl,
        'avatarHeroId': avatarHeroId,
        'level': level,
        'xp': xp,
        'gold': gold,
        'diamonds': diamonds,
        'rankPoints': rankPoints,
        'matchesPlayed': matchesPlayed,
        'wins': wins,
        'kills': kills,
        'headshots': headshots,
        'booyahPassXp': booyahPassXp,
        'isGoogleVerified': isGoogleVerified,
        'unlockedHeroIds': unlockedHeroIds,
        'unlockedPetIds': unlockedPetIds,
        'unlockedWeaponIds': unlockedWeaponIds,
        'unlockedEmoteIds': unlockedEmoteIds,
        'claimedMissionIds': claimedMissionIds,
      };

  factory UserAccount.fromJson(Map<String, dynamic> j) {
    final rawEmotes =
        (j['unlockedEmoteIds'] as List<dynamic>?)?.cast<String>() ??
            const ['rocky', 'gg_flame'];
    final emotes = rawEmotes.contains('rocky')
        ? rawEmotes
        : <String>['rocky', ...rawEmotes];
    return UserAccount(
      uid: j['uid'] as String? ?? 'KF-100001',
      displayName: j['displayName'] as String? ?? 'KAZE_PRO',
      email: j['email'] as String? ?? '',
      provider: AuthProviderType.values.firstWhere(
        (e) => e.name == (j['provider'] as String? ?? 'guest'),
        orElse: () => AuthProviderType.guest,
      ),
      photoUrl: j['photoUrl'] as String?,
      avatarHeroId: j['avatarHeroId'] as String? ?? 'kairo',
      level: j['level'] as int? ?? 12,
      xp: j['xp'] as int? ?? 0,
      gold: j['gold'] as int? ?? 4500,
      diamonds: j['diamonds'] as int? ?? 320,
      rankPoints: j['rankPoints'] as int? ?? 2480,
      matchesPlayed: j['matchesPlayed'] as int? ?? 0,
      wins: j['wins'] as int? ?? 0,
      kills: j['kills'] as int? ?? 0,
      headshots: j['headshots'] as int? ?? 0,
      booyahPassXp: j['booyahPassXp'] as int? ?? 180,
      isGoogleVerified: j['isGoogleVerified'] as bool? ?? false,
      unlockedHeroIds:
          (j['unlockedHeroIds'] as List<dynamic>?)?.cast<String>() ??
              const ['kairo', 'yuki', 'akira'],
      unlockedPetIds:
          (j['unlockedPetIds'] as List<dynamic>?)?.cast<String>() ??
              const ['kitsune', 'lobo'],
      unlockedWeaponIds:
          (j['unlockedWeaponIds'] as List<dynamic>?)?.cast<String>() ??
              const ['m4a1_dragon', 'mp40_sakura', 'm1887_furia'],
      unlockedEmoteIds: emotes,
      claimedMissionIds:
          (j['claimedMissionIds'] as List<dynamic>?)?.cast<String>() ??
              const [],
    );
  }
}

class FriendEntry {
  final String uid;
  final String name;
  final String heroId;
  final String rank;
  final FriendStatus status;
  final bool isVerified;

  const FriendEntry({
    required this.uid,
    required this.name,
    required this.heroId,
    required this.rank,
    required this.status,
    this.isVerified = false,
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'name': name,
        'heroId': heroId,
        'rank': rank,
        'status': status.name,
        'isVerified': isVerified,
      };

  factory FriendEntry.fromJson(Map<String, dynamic> j) => FriendEntry(
        uid: j['uid'] as String,
        name: j['name'] as String,
        heroId: j['heroId'] as String? ?? 'kairo',
        rank: j['rank'] as String? ?? 'DIAMANTE IV',
        status: FriendStatus.values.firstWhere(
          (e) => e.name == (j['status'] as String? ?? 'online'),
          orElse: () => FriendStatus.online,
        ),
        isVerified: j['isVerified'] as bool? ?? false,
      );
}

class FriendRequest {
  final String uid;
  final String name;
  final String heroId;
  final String rank;
  final String message;

  const FriendRequest({
    required this.uid,
    required this.name,
    required this.heroId,
    required this.rank,
    this.message = '¡Armen escuadra!',
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'name': name,
        'heroId': heroId,
        'rank': rank,
        'message': message,
      };

  factory FriendRequest.fromJson(Map<String, dynamic> j) => FriendRequest(
        uid: j['uid'] as String,
        name: j['name'] as String,
        heroId: j['heroId'] as String? ?? 'yuki',
        rank: j['rank'] as String? ?? 'PLATINO II',
        message: j['message'] as String? ?? '¡Armen escuadra!',
      );
}

class SquadMember {
  final String uid;
  final String name;
  final String heroId;
  final String petId;
  final String weaponId;
  final String rank;
  final bool isReady;
  final bool isHost;
  final bool isYou;
  final bool isRemote;

  const SquadMember({
    required this.uid,
    required this.name,
    required this.heroId,
    required this.petId,
    required this.weaponId,
    required this.rank,
    this.isReady = true,
    this.isHost = false,
    this.isYou = false,
    this.isRemote = false,
  });

  SquadMember copyWith({
    bool? isReady,
    String? heroId,
    String? petId,
    String? weaponId,
  }) =>
      SquadMember(
        uid: uid,
        name: name,
        heroId: heroId ?? this.heroId,
        petId: petId ?? this.petId,
        weaponId: weaponId ?? this.weaponId,
        rank: rank,
        isReady: isReady ?? this.isReady,
        isHost: isHost,
        isYou: isYou,
        isRemote: isRemote,
      );
}

class LobbyChatMessage {
  final String sender;
  final String text;
  final String channel; // GLOBAL | ESCUADRA | SISTEMA
  final Color color;
  final DateTime time;

  const LobbyChatMessage({
    required this.sender,
    required this.text,
    required this.channel,
    required this.color,
    required this.time,
  });
}

class LobbyMission {
  final String id;
  final String title;
  final String desc;
  final int target;
  final int progress;
  final int rewardGold;
  final int rewardDiamonds;
  final int rewardXp;

  const LobbyMission({
    required this.id,
    required this.title,
    required this.desc,
    required this.target,
    required this.progress,
    this.rewardGold = 0,
    this.rewardDiamonds = 0,
    this.rewardXp = 50,
  });
}

class HudButtonLayout {
  final double xFrac; // 0..1
  final double yFrac; // 0..1
  final double size; // dp
  final double opacity; // 0.3..1.0

  const HudButtonLayout({
    required this.xFrac,
    required this.yFrac,
    required this.size,
    this.opacity = 0.88,
  });

  HudButtonLayout copyWith({
    double? xFrac,
    double? yFrac,
    double? size,
    double? opacity,
  }) =>
      HudButtonLayout(
        xFrac: (xFrac ?? this.xFrac).clamp(0.05, 0.95),
        yFrac: (yFrac ?? this.yFrac).clamp(0.08, 0.92),
        size: (size ?? this.size).clamp(40, 110),
        opacity: (opacity ?? this.opacity).clamp(0.35, 1.0),
      );

  Map<String, dynamic> toJson() => {
        'xFrac': xFrac,
        'yFrac': yFrac,
        'size': size,
        'opacity': opacity,
      };

  factory HudButtonLayout.fromJson(Map<String, dynamic> j) => HudButtonLayout(
        xFrac: (j['xFrac'] as num).toDouble(),
        yFrac: (j['yFrac'] as num).toDouble(),
        size: (j['size'] as num).toDouble(),
        opacity: (j['opacity'] as num?)?.toDouble() ?? 0.88,
      );
}

class HudSettings {
  final Map<String, HudButtonLayout> buttons;
  final bool aimAssist;
  final bool autoLoot;
  final bool soundEffects;
  final bool showFps;
  final double sensitivity;
  final String graphicsQuality; // Alta | Media | Fluida

  const HudSettings({
    required this.buttons,
    this.aimAssist = true,
    this.autoLoot = true,
    this.soundEffects = true,
    this.showFps = true,
    this.sensitivity = 1.0,
    this.graphicsQuality = 'Alta',
  });

  static HudSettings defaults() => const HudSettings(
        buttons: {
          'fire': HudButtonLayout(xFrac: 0.89, yFrac: 0.72, size: 78, opacity: 0.92),
          'ice': HudButtonLayout(xFrac: 0.76, yFrac: 0.82, size: 58, opacity: 0.90),
          'med': HudButtonLayout(xFrac: 0.67, yFrac: 0.85, size: 52, opacity: 0.88),
          'reload': HudButtonLayout(xFrac: 0.80, yFrac: 0.56, size: 48, opacity: 0.88),
          'dash': HudButtonLayout(xFrac: 0.92, yFrac: 0.48, size: 52, opacity: 0.88),
          'crouch': HudButtonLayout(xFrac: 0.78, yFrac: 0.68, size: 46, opacity: 0.85),
        },
      );

  HudSettings copyWith({
    Map<String, HudButtonLayout>? buttons,
    bool? aimAssist,
    bool? autoLoot,
    bool? soundEffects,
    bool? showFps,
    double? sensitivity,
    String? graphicsQuality,
  }) =>
      HudSettings(
        buttons: buttons ?? this.buttons,
        aimAssist: aimAssist ?? this.aimAssist,
        autoLoot: autoLoot ?? this.autoLoot,
        soundEffects: soundEffects ?? this.soundEffects,
        showFps: showFps ?? this.showFps,
        sensitivity: sensitivity ?? this.sensitivity,
        graphicsQuality: graphicsQuality ?? this.graphicsQuality,
      );

  Map<String, dynamic> toJson() => {
        'buttons': buttons.map((k, v) => MapEntry(k, v.toJson())),
        'aimAssist': aimAssist,
        'autoLoot': autoLoot,
        'soundEffects': soundEffects,
        'showFps': showFps,
        'sensitivity': sensitivity,
        'graphicsQuality': graphicsQuality,
      };

  factory HudSettings.fromJson(Map<String, dynamic> j) {
    final base = defaults().buttons;
    final raw = j['buttons'] as Map<String, dynamic>?;
    final merged = Map<String, HudButtonLayout>.from(base);
    if (raw != null) {
      raw.forEach((k, v) {
        if (v is Map<String, dynamic>) {
          merged[k] = HudButtonLayout.fromJson(v);
        }
      });
    }
    return HudSettings(
      buttons: merged,
      aimAssist: j['aimAssist'] as bool? ?? true,
      autoLoot: j['autoLoot'] as bool? ?? true,
      soundEffects: j['soundEffects'] as bool? ?? true,
      showFps: j['showFps'] as bool? ?? true,
      sensitivity: (j['sensitivity'] as num?)?.toDouble() ?? 1.0,
      graphicsQuality: j['graphicsQuality'] as String? ?? 'Alta',
    );
  }
}

class MatchResult {
  final bool isVictory;
  final int placement;
  final int totalPlayers;
  final int kills;
  final int headshots;
  final int damageDealt;
  final int iceWallsPlaced;
  final int survivalSeconds;
  final int rewardGold;
  final int rewardXp;
  final int rankDelta;
  final String mapName;
  final String modeName;

  const MatchResult({
    required this.isVictory,
    required this.placement,
    required this.totalPlayers,
    required this.kills,
    required this.headshots,
    required this.damageDealt,
    required this.iceWallsPlaced,
    required this.survivalSeconds,
    required this.rewardGold,
    required this.rewardXp,
    required this.rankDelta,
    required this.mapName,
    required this.modeName,
  });
}

class GameCatalog {
  static const String appVersion = '3.0.0';
  static const String studioName = 'WANDEL INC';

  static const List<HeroProfile> heroes = [
    HeroProfile(
      id: 'kairo',
      name: 'KAIRO',
      role: 'Asalto Carmesí',
      quote: '"¡El fuego del viento nunca retrocede!"',
      skillName: 'Furia Carmesí',
      skillDesc: '+15% velocidad al eliminar y recarga más rápida.',
      avatarAsset: 'assets/images/avatar_kairo.jpg',
      lobbyAsset: 'assets/images/lobby_kairo.jpg',
      primaryColor: Color(0xFFFF4057),
      accentColor: Color(0xFFFFB74D),
      hairColor: Color(0xFF2B181A),
      outfitColor: Color(0xFF1F222B),
    ),
    HeroProfile(
      id: 'yuki',
      name: 'YUKI',
      role: 'Francotiradora Glacial',
      quote: '"Escarcha cero... un disparo, un Booyah."',
      skillName: 'Escarcha Cero',
      skillDesc: '+12% precisión en headshots y escudo extra al curar.',
      avatarAsset: 'assets/images/avatar_yuki.jpg',
      lobbyAsset: 'assets/images/lobby_yuki.jpg',
      primaryColor: Color(0xFF38D9FF),
      accentColor: Color(0xFFE0F7FA),
      hairColor: Color(0xFFEAEEF5),
      outfitColor: Color(0xFFD5E3EC),
    ),
    HeroProfile(
      id: 'akira',
      name: 'AKIRA',
      role: 'Sombra Katana',
      quote: '"El viento sakura siempre avisa antes de cortar."',
      skillName: 'Paso Fantasma',
      skillDesc: 'Dash más veloz y sigilo mejorado dentro de arbustos.',
      avatarAsset: 'assets/images/avatar_akira.jpg',
      lobbyAsset: 'assets/images/lobby_akira.jpg',
      primaryColor: Color(0xFFA855F7),
      accentColor: Color(0xFFE879F9),
      hairColor: Color(0xFF1C1C30),
      outfitColor: Color(0xFF251A3A),
    ),
    HeroProfile(
      id: 'sora',
      name: 'SORA',
      role: 'Shinobi Esmeralda',
      quote: '"Desde la altura, cada sombra es mía."',
      skillName: 'Ojo de Jade',
      skillDesc: 'Mayor alcance de radar y +10% daño a larga distancia.',
      avatarAsset: 'assets/images/lobby_sora.jpg',
      lobbyAsset: 'assets/images/lobby_sora.jpg',
      primaryColor: Color(0xFF10B981),
      accentColor: Color(0xFFFBBF24),
      hairColor: Color(0xFF103234),
      outfitColor: Color(0xFF0E4D3E),
      priceGold: 2200,
      priceDiamonds: 150,
    ),
  ];

  static const List<PetProfile> pets = [
    PetProfile(
      id: 'kitsune',
      name: 'KITSUNE FUEGO',
      passiveTitle: 'Pared Ígnea',
      passiveDesc: 'Comienzas cada partida con +2 Paredes de Hielo adicionales.',
      primaryColor: Color(0xFFFF6B35),
      glowColor: Color(0xFFFFD166),
      extraIceWalls: 2,
    ),
    PetProfile(
      id: 'lobo',
      name: 'LOBO GLACIAL',
      passiveTitle: 'Instinto Ártico',
      passiveDesc: '+8% velocidad de movimiento fuera de combate.',
      primaryColor: Color(0xFF38BDF8),
      glowColor: Color(0xFFE0F2FE),
      speedBonus: 0.08,
    ),
    PetProfile(
      id: 'dron',
      name: 'DRON VOLT',
      passiveTitle: 'Pulso Vital',
      passiveDesc: 'Los botiquines curan +25 HP adicionales y más rápido.',
      primaryColor: Color(0xFFA855F7),
      glowColor: Color(0xFFF0ABFC),
      healBonus: 25,
      priceDiamonds: 120,
    ),
  ];

  static const List<WeaponDef> weapons = [
    WeaponDef(
      id: 'm4a1_dragon',
      name: 'M4A1',
      skinName: 'Dragón Carmesí',
      category: WeaponCategory.ar,
      rarity: 'MÍTICA',
      damage: 25,
      headshotMult: 2.1,
      fireInterval: 0.13,
      range: 560,
      magSize: 30,
      reloadTime: 1.4,
      spread: 0.035,
      bulletSpeed: 1050,
      color: Color(0xFFFF4D4F),
      accentColor: Color(0xFFFFC53D),
    ),
    WeaponDef(
      id: 'mp40_sakura',
      name: 'MP40',
      skinName: 'Sakura Cobra',
      category: WeaponCategory.smg,
      rarity: 'ÉPICA',
      damage: 19,
      headshotMult: 1.9,
      fireInterval: 0.085,
      range: 360,
      magSize: 28,
      reloadTime: 1.15,
      spread: 0.065,
      bulletSpeed: 920,
      color: Color(0xFFFF75A0),
      accentColor: Color(0xFFFFE0EC),
    ),
    WeaponDef(
      id: 'm1887_furia',
      name: 'M1887',
      skinName: 'Furia Dorada',
      category: WeaponCategory.shotgun,
      rarity: 'ÉPICA',
      damage: 18,
      headshotMult: 1.65,
      fireInterval: 0.58,
      range: 240,
      magSize: 4,
      reloadTime: 1.5,
      pellets: 5,
      spread: 0.16,
      bulletSpeed: 880,
      color: Color(0xFFF59E0B),
      accentColor: Color(0xFFFEF08A),
    ),
    WeaponDef(
      id: 'awm_glacial',
      name: 'AWM',
      skinName: 'Escarcha Cero',
      category: WeaponCategory.sniper,
      rarity: 'LEGENDARIA',
      damage: 88,
      headshotMult: 2.35,
      fireInterval: 0.92,
      range: 820,
      magSize: 6,
      reloadTime: 1.85,
      spread: 0.006,
      bulletSpeed: 1380,
      color: Color(0xFF38D9FF),
      accentColor: Color(0xFFE0F7FA),
      priceGold: 1800,
    ),
    WeaponDef(
      id: 'ak47_violeta',
      name: 'AK-47',
      skinName: 'Sombra Volt',
      category: WeaponCategory.ar,
      rarity: 'MÍTICA',
      damage: 32,
      headshotMult: 2.2,
      fireInterval: 0.17,
      range: 600,
      magSize: 30,
      reloadTime: 1.55,
      spread: 0.05,
      bulletSpeed: 1080,
      color: Color(0xFFA855F7),
      accentColor: Color(0xFFE879F9),
      priceGold: 2400,
      priceDiamonds: 140,
    ),
    WeaponDef(
      id: 'katana_volt',
      name: 'KATANA',
      skinName: 'Hoja Sakura',
      category: WeaponCategory.melee,
      rarity: 'ESPECIAL',
      damage: 70,
      headshotMult: 1.5,
      fireInterval: 0.34,
      range: 95,
      magSize: 99,
      reloadTime: 0.2,
      spread: 0.2,
      bulletSpeed: 760,
      color: Color(0xFF10B981),
      accentColor: Color(0xFF6EE7B7),
      priceGold: 1500,
    ),
  ];

  static const List<MapDef> maps = [
    MapDef(
      id: 'isla_sakura',
      name: 'ISLA SAKURA',
      subtitle: 'Torii, Dojo Kaze y Bahía Turquesa',
      previewAsset: 'assets/images/map_sakura_preview.jpg',
      particleKind: ParticleKind.sakura,
      groundColor: Color(0xFF476942),
      groundAltColor: Color(0xFF3E5E3A),
      roadColor: Color(0xFF8C7E6A),
      waterColor: Color(0xFF1E7E9C),
      bridgeColor: Color(0xFF7B4F32),
      buildingRoofA: Color(0xFF9C3A3C),
      buildingRoofB: Color(0xFF4D4249),
      accentGlow: Color(0xFFFF7AA2),
      zoneColor: Color(0xFFFF4F8B),
      pois: ['DOJO KAZE', 'TORII ALTO', 'BAHÍA SAKURA', 'MIRADOR', 'VILLA SUR'],
    ),
    MapDef(
      id: 'distrito_neon',
      name: 'DISTRITO NEON',
      subtitle: 'Azoteas cyberpunk, rieles y luces led',
      previewAsset: 'assets/images/map_neon_preview.jpg',
      particleKind: ParticleKind.neon,
      groundColor: Color(0xFF1F2638),
      groundAltColor: Color(0xFF192030),
      roadColor: Color(0xFF2B3246),
      waterColor: Color(0xFF0E3C66),
      bridgeColor: Color(0xFF3C4C73),
      buildingRoofA: Color(0xFF2E3452),
      buildingRoofB: Color(0xFF3A254F),
      accentGlow: Color(0xFF00E5FF),
      zoneColor: Color(0xFFD946EF),
      pois: ['PLAZA NEON', 'HELIPUERTO A', 'PUENTE CYBER', 'ARENA HOLO', 'TORRE WANDEL'],
    ),
    MapDef(
      id: 'cumbre_glacial',
      name: 'CUMBRE GLACIAL',
      subtitle: 'Fortaleza helada, aurora y río cristal',
      previewAsset: 'assets/images/map_glacial_preview.jpg',
      particleKind: ParticleKind.snow,
      groundColor: Color(0xFFCDE3F0),
      groundAltColor: Color(0xFFBBD6E8),
      roadColor: Color(0xFF8BA4B8),
      waterColor: Color(0xFF4FA8CE),
      bridgeColor: Color(0xFF6B5344),
      buildingRoofA: Color(0xFF355070),
      buildingRoofB: Color(0xFF4F6D8F),
      accentGlow: Color(0xFF38BDF8),
      zoneColor: Color(0xFF0EA5E9),
      pois: ['PAGODA HIELO', 'FORTALEZA', 'PUENTE CRISTAL', 'BOSQUE FRÍO', 'VALLE AURORA'],
    ),
  ];

  static const List<FriendEntry> defaultFriends = [
    FriendEntry(
      uid: 'KF-772104',
      name: 'ZoroRD',
      heroId: 'akira',
      rank: 'HEROICO',
      status: FriendStatus.online,
      isVerified: true,
    ),
    FriendEntry(
      uid: 'KF-518290',
      name: 'SakuraX',
      heroId: 'yuki',
      rank: 'DIAMANTE IV',
      status: FriendStatus.online,
      isVerified: true,
    ),
    FriendEntry(
      uid: 'KF-904322',
      name: 'NovaKaze',
      heroId: 'kairo',
      rank: 'PLATINO II',
      status: FriendStatus.inMatch,
    ),
    FriendEntry(
      uid: 'KF-330918',
      name: 'SoraShadow',
      heroId: 'sora',
      rank: 'DIAMANTE IV',
      status: FriendStatus.offline,
    ),
  ];

  static const List<FriendRequest> defaultRequests = [
    FriendRequest(
      uid: 'KF-662019',
      name: 'WandelPro',
      heroId: 'kairo',
      rank: 'HEROICO',
      message: '¡Armen escuadra que subimos a Maestro!',
    ),
    FriendRequest(
      uid: 'KF-812445',
      name: 'LunaFrost',
      heroId: 'yuki',
      rank: 'DIAMANTE IV',
      message: 'Buena partida en Isla Sakura 🔥',
    ),
  ];

  static const List<FriendEntry> communityDirectory = [
    FriendEntry(
      uid: 'KF-401288',
      name: 'KazeLover_DO',
      heroId: 'yuki',
      rank: 'HEROICO',
      status: FriendStatus.online,
      isVerified: true,
    ),
    FriendEntry(
      uid: 'KF-209331',
      name: 'ToraBlade',
      heroId: 'akira',
      rank: 'MAESTRO',
      status: FriendStatus.online,
      isVerified: true,
    ),
    FriendEntry(
      uid: 'KF-551009',
      name: 'HieloMax',
      heroId: 'sora',
      rank: 'PLATINO II',
      status: FriendStatus.online,
    ),
    FriendEntry(
      uid: 'KF-880712',
      name: 'FireWing_RD',
      heroId: 'kairo',
      rank: 'ORO I',
      status: FriendStatus.inMatch,
    ),
  ];

  static const List<EmoteDef> emotes = [
    EmoteDef(
      id: 'rocky',
      name: 'Rocky',
      emoji: '🕺',
      description: 'Baile gratis de campeón con ritmo eléctrico y giro final.',
      rarity: 'GRATIS',
      color: Color(0xFFFFB703),
      accentColor: Color(0xFFFF3B5C),
      isDance: true,
      isFree: true,
      durationSec: 3.2,
    ),
    EmoteDef(
      id: 'gg_flame',
      name: 'GG Fuego',
      emoji: '🔥',
      description: 'Saludo clásico de respeto al terminar un duelo.',
      rarity: 'GRATIS',
      color: Color(0xFFFF6B35),
      accentColor: Color(0xFFFFD166),
      isFree: true,
      durationSec: 2.2,
    ),
    EmoteDef(
      id: 'sakura_flow',
      name: 'Flujo Sakura',
      emoji: '🌸',
      description: 'Danza elegante rodeada de pétalos de cerezo.',
      rarity: 'ÉPICO',
      color: Color(0xFFFF7AA2),
      accentColor: Color(0xFFFFD6E4),
      isDance: true,
      priceGold: 800,
      durationSec: 3.0,
    ),
    EmoteDef(
      id: 'booyah_crown',
      name: 'Corona Booyah',
      emoji: '👑',
      description: 'Celebra la victoria levantando la corona dorada.',
      rarity: 'LEGENDARIO',
      color: Color(0xFFFFD166),
      accentColor: Color(0xFFFFF3B0),
      priceGold: 1200,
      durationSec: 2.8,
    ),
    EmoteDef(
      id: 'kaze_flex',
      name: 'Flex Kaze',
      emoji: '😎',
      description: 'Pose con actitud antes de entrar a la zona segura.',
      rarity: 'ÉPICO',
      color: Color(0xFF38BDF8),
      accentColor: Color(0xFFE0F7FA),
      priceDiamonds: 90,
      durationSec: 2.5,
    ),
    EmoteDef(
      id: 'volt_step',
      name: 'Paso Volt',
      emoji: '⚡',
      description: 'Baile neon ultrarrápido con chispas eléctricas.',
      rarity: 'MÍTICO',
      color: Color(0xFFA855F7),
      accentColor: Color(0xFFE879F9),
      isDance: true,
      priceDiamonds: 140,
      durationSec: 3.2,
    ),
  ];

  static HeroProfile heroById(String id) =>
      heroes.firstWhere((h) => h.id == id, orElse: () => heroes.first);

  static PetProfile petById(String id) =>
      pets.firstWhere((p) => p.id == id, orElse: () => pets.first);

  static WeaponDef weaponById(String id) =>
      weapons.firstWhere((w) => w.id == id, orElse: () => weapons.first);

  static EmoteDef emoteById(String id) =>
      emotes.firstWhere((e) => e.id == id, orElse: () => emotes.first);

  static MapDef mapById(String id) =>
      maps.firstWhere((m) => m.id == id, orElse: () => maps.first);

  static String modeLabel(GameModeType mode) {
    switch (mode) {
      case GameModeType.clasificatoria:
        return 'CLASIFICATORIA';
      case GameModeType.dueloEscuadra:
        return 'DUELO ESCUADRA';
      case GameModeType.salaPrivada:
        return 'SALA PRIVADA';
      case GameModeType.entrenamiento:
        return 'ENTRENAMIENTO';
    }
  }
}
