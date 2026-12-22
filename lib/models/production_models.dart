/// Modelos de dominio v4.0.0 para KAZE FIRE (Wandel Inc).
/// Complementan `game_models.dart` sin romper compatibilidad con v3.0.0.
library;

enum UserRole { player, moderator, creator, admin }

enum GraphicsPreset {
  smooth,       // Suave (gama baja)
  standard,     // Estándar
  ultra,        // Ultra (sombras, partículas y clima completo)
  highFps,      // FPS Altos (prioriza 60/90/120 FPS)
  batterySaver, // Modo ahorro de batería
}

enum QuickPingKind {
  enemy,
  weapon,
  vehicle,
  danger,
  needMedkit,
  regroup,
}

enum MatchMedal {
  topDamage,
  topHealer,
  topHeadshots,
  squadSavior,
}

class GraphicsProfile {
  final GraphicsPreset preset;
  final String label;
  final int targetFps;
  final double renderScale;
  final bool enableShadows;
  final bool enableDynamicWeather;
  final int maxParticles;
  final bool batterySaver;

  const GraphicsProfile({
    required this.preset,
    required this.label,
    required this.targetFps,
    required this.renderScale,
    required this.enableShadows,
    required this.enableDynamicWeather,
    required this.maxParticles,
    this.batterySaver = false,
  });

  static const Map<GraphicsPreset, GraphicsProfile> presets = {
    GraphicsPreset.smooth: GraphicsProfile(
      preset: GraphicsPreset.smooth,
      label: 'Suave',
      targetFps: 30,
      renderScale: 0.75,
      enableShadows: false,
      enableDynamicWeather: false,
      maxParticles: 24,
    ),
    GraphicsPreset.standard: GraphicsProfile(
      preset: GraphicsPreset.standard,
      label: 'Estándar',
      targetFps: 45,
      renderScale: 0.9,
      enableShadows: true,
      enableDynamicWeather: true,
      maxParticles: 60,
    ),
    GraphicsPreset.ultra: GraphicsProfile(
      preset: GraphicsPreset.ultra,
      label: 'Ultra',
      targetFps: 60,
      renderScale: 1.0,
      enableShadows: true,
      enableDynamicWeather: true,
      maxParticles: 160,
    ),
    GraphicsPreset.highFps: GraphicsProfile(
      preset: GraphicsPreset.highFps,
      label: 'FPS Altos',
      targetFps: 90,
      renderScale: 0.85,
      enableShadows: false,
      enableDynamicWeather: true,
      maxParticles: 48,
    ),
    GraphicsPreset.batterySaver: GraphicsProfile(
      preset: GraphicsPreset.batterySaver,
      label: 'Ahorro de batería',
      targetFps: 30,
      renderScale: 0.7,
      enableShadows: false,
      enableDynamicWeather: false,
      maxParticles: 12,
      batterySaver: true,
    ),
  };

  Map<String, dynamic> toJson() => {
        'preset': preset.name,
        'targetFps': targetFps,
        'renderScale': renderScale,
        'enableShadows': enableShadows,
        'enableDynamicWeather': enableDynamicWeather,
        'maxParticles': maxParticles,
        'batterySaver': batterySaver,
      };
}

class HonorStatus {
  final int score;

  const HonorStatus(this.score);

  bool get canPlayRanked => score >= 80;
  bool get canPlayBattleRoyale => score >= 60;

  String get tierLabel {
    if (score >= 95) return 'EJEMPLAR';
    if (score >= 80) return 'BUENO';
    if (score >= 60) return 'ADVERTENCIA';
    return 'RESTRINGIDO';
  }
}

class QuickPing {
  final String uid;
  final QuickPingKind kind;
  final double x;
  final double y;
  final String label;

  const QuickPing({
    required this.uid,
    required this.kind,
    required this.x,
    required this.y,
    this.label = '',
  });

  String get defaultMessage {
    switch (kind) {
      case QuickPingKind.enemy:
        return '¡Enemigo avistado!';
      case QuickPingKind.weapon:
        return 'Arma marcada aquí';
      case QuickPingKind.vehicle:
        return 'Vehículo disponible';
      case QuickPingKind.danger:
        return '¡Peligro! Zona hostil';
      case QuickPingKind.needMedkit:
        return 'Necesito botiquín';
      case QuickPingKind.regroup:
        return '¡Reagrupémonos!';
    }
  }
}

class RolePermissions {
  static bool canCreateSpecialRoom(UserRole role) =>
      role == UserRole.creator || role == UserRole.admin;

  static bool canReviewReports(UserRole role) =>
      role == UserRole.moderator || role == UserRole.admin;

  static bool canUseReplayFreeCam(UserRole role) =>
      role == UserRole.creator || role == UserRole.admin;
}
