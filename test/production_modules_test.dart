import 'package:flutter_test/flutter_test.dart';
import 'package:kaze_fire/models/game_models.dart';
import 'package:kaze_fire/models/production_models.dart';
import 'package:kaze_fire/services/production_auth_client.dart';

void main() {
  test('ProductionAuthClient valida correo y fortaleza de contraseña', () {
    expect(ProductionAuthClient.isValidEmail('jugador@wandel.inc'), isTrue);
    expect(ProductionAuthClient.isValidEmail('invalido'), isFalse);
    expect(ProductionAuthClient.passwordIssues('12345'), isNotEmpty);
    expect(ProductionAuthClient.passwordIssues('KazeFire!2026'), isEmpty);
  });

  test('HonorStatus y RolePermissions aplican reglas correctamente', () {
    expect(const HonorStatus(100).canPlayRanked, isTrue);
    expect(const HonorStatus(75).canPlayRanked, isFalse);
    expect(const HonorStatus(75).canPlayBattleRoyale, isTrue);
    expect(const HonorStatus(50).canPlayBattleRoyale, isFalse);

    expect(RolePermissions.canCreateSpecialRoom(UserRole.player), isFalse);
    expect(RolePermissions.canCreateSpecialRoom(UserRole.creator), isTrue);
    expect(RolePermissions.canReviewReports(UserRole.moderator), isTrue);
    expect(RolePermissions.canUseReplayFreeCam(UserRole.creator), isTrue);
  });

  test('GraphicsProfile contiene todos los presets requeridos', () {
    expect(GraphicsProfile.presets.containsKey(GraphicsPreset.smooth), isTrue);
    expect(GraphicsProfile.presets.containsKey(GraphicsPreset.standard), isTrue);
    expect(GraphicsProfile.presets.containsKey(GraphicsPreset.ultra), isTrue);
    expect(GraphicsProfile.presets.containsKey(GraphicsPreset.highFps), isTrue);
    expect(
      GraphicsProfile.presets[GraphicsPreset.batterySaver]!.batterySaver,
      isTrue,
    );
  });

  test('El baile gratis Rocky existe y siempre viene desbloqueado', () {
    final rocky = GameCatalog.emoteById('rocky');
    expect(rocky.name, 'Rocky');
    expect(rocky.isFree, isTrue);
    expect(rocky.isDance, isTrue);

    final oldAccount = UserAccount.fromJson({
      'uid': 'KF-123456',
      'displayName': 'TEST',
      'unlockedEmoteIds': ['sakura_flow'],
    });
    expect(oldAccount.unlockedEmoteIds.contains('rocky'), isTrue);
  });
}
