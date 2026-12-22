import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/game_models.dart';

/// Draws a full visible anime fighter in top-down/3/4 perspective on the match canvas
/// (and previews), including hero hair, jacket/cloak, helmet level, vest level, backpack,
/// animated running feet, weapon pointing at aim angle, muzzle flash, pet companion,
/// parachute canopy, and crisp overhead nameplate/HP bar.
class HeroSpriteRenderer {
  static void drawCharacter({
    required Canvas canvas,
    required Offset pos,
    required double angle,
    required HeroProfile hero,
    required WeaponDef weapon,
    required String name,
    required double hp,
    required double maxHp,
    required double shield,
    required int helmetLvl,
    required int vestLvl,
    required int bagLvl,
    required double walkPhase,
    required bool isPlayer,
    required bool isAlly,
    required bool isCrouching,
    required bool isParachuting,
    required bool isFiring,
    required double hitFlash,
    required bool inBush,
    String? emoteText,
    double scale = 1.0,
    PetProfile? pet,
    double time = 0,
  }) {
    final alpha = (inBush && !isPlayer && !isAlly) ? 0.28 : (inBush ? 0.65 : 1.0);
    if (alpha < 0.99) {
      canvas.saveLayer(
        Rect.fromCircle(center: pos, radius: 68 * scale),
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    } else {
      canvas.save();
    }

    canvas.translate(pos.dx, pos.dy);

    // Draw companion pet visibly orbiting behind the hero
    if (pet != null && !isParachuting) {
      final petOffset = Offset(
        cos(angle + 2.35) * 34 * scale + sin(time * 4) * 3,
        sin(angle + 2.35) * 34 * scale + cos(time * 5) * 3,
      );
      _drawPet(canvas, petOffset, pet, time, scale);
    }

    // Ground shadow
    final shadowScale = isParachuting ? 0.55 : (isCrouching ? 0.85 : 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, (isParachuting ? 38 : 16) * scale),
        width: 34 * scale * shadowScale,
        height: 16 * scale * shadowScale,
      ),
      Paint()..color = Colors.black.withValues(alpha: isParachuting ? 0.24 : 0.42),
    );

    // Player/Ally neon ground ring for crisp instant visibility!
    if (isPlayer || isAlly) {
      canvas.drawCircle(
        Offset(0, 6 * scale),
        23 * scale,
        Paint()
          ..color = (isPlayer ? const Color(0xFFFFD166) : const Color(0xFF38BDF8))
              .withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (isPlayer ? 2.6 : 2.0) * scale,
      );
    } else {
      canvas.drawCircle(
        Offset(0, 6 * scale),
        20 * scale,
        Paint()
          ..color = const Color(0xFFFF4D5A).withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 * scale,
      );
    }

    // Parachute visual
    if (isParachuting) {
      canvas.save();
      canvas.translate(0, -14 * scale);
      final chordPaint = Paint()
        ..color = Colors.white70
        ..strokeWidth = 1.2 * scale;
      canvas.drawLine(Offset(-24 * scale, -22 * scale), Offset(-7 * scale, 4 * scale), chordPaint);
      canvas.drawLine(Offset(24 * scale, -22 * scale), Offset(7 * scale, 4 * scale), chordPaint);
      canvas.drawLine(Offset(0, -24 * scale), Offset(0, 2 * scale), chordPaint);

      final canopyRect = Rect.fromCenter(
        center: Offset(0, -24 * scale),
        width: 60 * scale,
        height: 28 * scale,
      );
      canvas.drawArc(
        canopyRect,
        pi,
        pi,
        true,
        Paint()..color = hero.primaryColor,
      );
      canvas.drawArc(
        canopyRect.deflate(6 * scale),
        pi,
        pi,
        true,
        Paint()..color = hero.accentColor.withValues(alpha: 0.85),
      );
      canvas.drawArc(
        canopyRect,
        pi,
        pi,
        false,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 * scale,
      );
      canvas.restore();
    }

    // Fighter body scaled slightly down when crouching
    final crouchScale = isCrouching ? 0.88 : 1.0;
    final faceRight = cos(angle) >= 0;
    canvas.save();
    canvas.scale(scale * crouchScale);

    // Animated legs & boots
    final stride = sin(walkPhase) * 6.0;
    final legPaint = Paint()..color = const Color(0xFF1A1E29);
    final bootPaint = Paint()..color = hero.primaryColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-6, 13 + stride * 0.6), width: 7.5, height: 12),
        const Radius.circular(3.5),
      ),
      legPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(6, 13 - stride * 0.6), width: 7.5, height: 12),
        const Radius.circular(3.5),
      ),
      legPaint,
    );
    // Boots accent
    canvas.drawCircle(Offset(-6, 17 + stride * 0.6), 3.6, bootPaint);
    canvas.drawCircle(Offset(6, 17 - stride * 0.6), 3.6, bootPaint);

    // Backpack (visible on back side opposite aim)
    if (bagLvl > 0) {
      final bagColor = bagLvl >= 3
          ? const Color(0xFFF59E0B)
          : bagLvl == 2
              ? const Color(0xFF64748B)
              : const Color(0xFF4B5563);
      final bagX = faceRight ? -12.5 : 12.5;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(bagX, 2), width: 8 + bagLvl * 1.4, height: 14),
          const Radius.circular(3),
        ),
        Paint()..color = bagColor,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(bagX, 2), width: 8 + bagLvl * 1.4, height: 14),
          const Radius.circular(3),
        ),
        Paint()
          ..color = hero.accentColor.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }

    // Akira's fluttering purple cape or Sora's emerald scarf
    if (hero.id == 'akira' || hero.id == 'sora') {
      final sway = sin(time * 7 + walkPhase) * 3.0;
      final dir = faceRight ? -1.0 : 1.0;
      final capePath = Path()
        ..moveTo(dir * 6, -4)
        ..lineTo(dir * 20, 6 + sway)
        ..lineTo(dir * 16, 15 + sway)
        ..lineTo(dir * 4, 8)
        ..close();
      canvas.drawPath(
        capePath,
        Paint()..color = hero.id == 'akira' ? const Color(0xFF4C1D95) : const Color(0xFF10B981),
      );
    }

    // Akira katana on back
    if (hero.id == 'akira') {
      final kPaint = Paint()
        ..color = const Color(0xFFE879F9)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(faceRight ? -14 : 14, -14),
        Offset(faceRight ? 8 : -8, 12),
        kPaint,
      );
    }

    // Torso / Jacket
    final torsoColor = hitFlash > 0.1
        ? Colors.white
        : hero.outfitColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 2), width: 20, height: 18),
        const Radius.circular(6),
      ),
      Paint()..color = torsoColor,
    );
    // Jacket collar/stripes in hero primary color
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 2), width: 20, height: 18),
        const Radius.circular(6),
      ),
      Paint()
        ..color = hero.primaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Armored Vest (Chaleco Nvl 1-4)
    if (vestLvl > 0) {
      final vestColor = vestLvl >= 4
          ? const Color(0xFFFFD166)
          : vestLvl == 3
              ? const Color(0xFF38BDF8)
              : vestLvl == 2
                  ? const Color(0xFF94A3B8)
                  : const Color(0xFF475569);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0, 2), width: 13, height: 12),
          const Radius.circular(3),
        ),
        Paint()..color = vestColor.withValues(alpha: 0.9),
      );
      canvas.drawLine(
        const Offset(-5, 2),
        const Offset(5, 2),
        Paint()
          ..color = Colors.black38
          ..strokeWidth = 1.4,
      );
    }

    // Anime Head
    const headCenter = Offset(0, -10.5);
    canvas.drawCircle(
      headCenter,
      10.5,
      Paint()..color = hitFlash > 0.1 ? Colors.white : const Color(0xFFFCD5B8),
    );
    canvas.drawCircle(
      headCenter,
      10.5,
      Paint()
        ..color = Colors.black26
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Expressive anime eyes looking slightly toward aim
    final eyeDx = (cos(angle) * 2.2);
    final eyePaint = Paint()..color = const Color(0xFF1E1B24);
    canvas.drawCircle(Offset(-3.2 + eyeDx, -9.8), 1.6, eyePaint);
    canvas.drawCircle(Offset(3.2 + eyeDx, -9.8), 1.6, eyePaint);
    canvas.drawCircle(Offset(-2.8 + eyeDx, -10.3), 0.6, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(3.6 + eyeDx, -10.3), 0.6, Paint()..color = Colors.white);

    // Distinct Anime Hair Silhouette per hero
    final hairPaint = Paint()..color = hero.hairColor;
    final hairPath = Path()
      ..moveTo(-11, -10)
      ..quadraticBezierTo(-12, -23, 0, -23.5)
      ..quadraticBezierTo(12, -23, 11, -10)
      ..lineTo(7, -14)
      ..lineTo(2, -11.5)
      ..lineTo(-2, -14.5)
      ..lineTo(-7, -11.5)
      ..close();
    canvas.drawPath(hairPath, hairPaint);

    // Hero signature spikes/accessories
    if (hero.id == 'kairo') {
      // Spiky crimson highlights
      canvas.drawPath(
        Path()
          ..moveTo(-5, -21)
          ..lineTo(-9, -27)
          ..lineTo(-1, -22)
          ..lineTo(3, -28)
          ..lineTo(6, -21)
          ..close(),
        hairPaint,
      );
    } else if (hero.id == 'yuki') {
      // Long silver hair sides + cyan goggles
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(-10, -4), width: 6, height: 14),
        hairPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(10, -4), width: 6, height: 14),
        hairPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0, -16), width: 16, height: 5.5),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF38D9FF),
      );
    } else if (hero.id == 'sora') {
      // Golden shinobi headband
      canvas.drawRect(
        const Rect.fromLTWH(-10, -16.5, 20, 4),
        Paint()..color = const Color(0xFFFBBF24),
      );
      canvas.drawCircle(const Offset(0, -14.5), 2, Paint()..color = const Color(0xFF10B981));
    }

    // Helmet Upgrade badge/rim (Casco Nvl 2-4)
    if (helmetLvl >= 2) {
      final hColor = helmetLvl >= 4
          ? const Color(0xFFFFD166)
          : helmetLvl == 3
              ? const Color(0xFF38D9FF)
              : const Color(0xFFCBD5E1);
      canvas.drawArc(
        Rect.fromCircle(center: headCenter, radius: 11.8),
        pi * 1.05,
        pi * 0.9,
        false,
        Paint()
          ..color = hColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
    }

    // Weapon held in hands & rotated toward exact aim angle!
    canvas.save();
    canvas.translate(0, 1);
    canvas.rotate(angle);
    final kick = isFiring ? -3.5 : 0.0;

    if (weapon.category == WeaponCategory.melee) {
      // Katana slash blade
      canvas.drawLine(
        Offset(10 + kick, 4),
        Offset(34 + kick, -6),
        Paint()
          ..color = weapon.accentColor
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(Offset(10 + kick, 4), 3.6, Paint()..color = const Color(0xFFFCD5B8));
    } else {
      final len = weapon.category == WeaponCategory.sniper
          ? 34.0
          : weapon.category == WeaponCategory.shotgun
              ? 24.0
              : 27.0;
      // Gun stock & receiver
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(4 + kick, -3.2, len, 6.4),
          const Radius.circular(2.2),
        ),
        Paint()..color = weapon.color,
      );
      // Glowing accent rail
      canvas.drawLine(
        Offset(10 + kick, 0),
        Offset(len + 1 + kick, 0),
        Paint()
          ..color = weapon.accentColor
          ..strokeWidth = 1.8,
      );
      // Barrel tip
      canvas.drawRect(
        Rect.fromLTWH(len + 2 + kick, -1.6, 5, 3.2),
        Paint()..color = const Color(0xFF1F2937),
      );
      // Hands gripping weapon
      canvas.drawCircle(Offset(9 + kick, 3.2), 3.1, Paint()..color = const Color(0xFFFCD5B8));
      canvas.drawCircle(Offset(17 + kick, -2.5), 2.8, Paint()..color = const Color(0xFFFCD5B8));

      // Muzzle flash cone when firing!
      if (isFiring) {
        final flashPath = Path()
          ..moveTo(len + 7, 0)
          ..lineTo(len + 21, -7)
          ..lineTo(len + 16, 0)
          ..lineTo(len + 21, 7)
          ..close();
        canvas.drawPath(flashPath, Paint()..color = const Color(0xFFFFF59D));
        canvas.drawCircle(
          Offset(len + 10, 0),
          7,
          Paint()..color = weapon.accentColor.withValues(alpha: 0.7),
        );
      }
    }
    canvas.restore(); // weapon rotate
    canvas.restore(); // fighter scale

    // Overhead Nameplate + HP & Shield bar
    if (!isParachuting) {
      final barY = -36.0 * scale;
      final barW = 46.0 * scale;
      final barH = 5.0 * scale;
      final hpFrac = (hp / maxHp).clamp(0.0, 1.0);
      final shFrac = (shield / 100.0).clamp(0.0, 1.0);

      // Bar background
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(0, barY), width: barW, height: barH + 2),
          const Radius.circular(3),
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.65),
      );
      // HP fill
      final hpColor = isPlayer
          ? const Color(0xFF22C55E)
          : isAlly
              ? const Color(0xFF38BDF8)
              : const Color(0xFFFF4D5A);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-barW / 2 + 1, barY - barH / 2, (barW - 2) * hpFrac, barH),
          const Radius.circular(2),
        ),
        Paint()..color = hpColor,
      );
      // Shield thin bar above
      if (shFrac > 0.02) {
        canvas.drawRect(
          Rect.fromLTWH(-barW / 2 + 1, barY - barH / 2 - 2.6, (barW - 2) * shFrac, 2.0),
          Paint()..color = const Color(0xFF38D9FF),
        );
      }

      // Name text
      final tp = TextPainter(
        text: TextSpan(
          text: name,
          style: TextStyle(
            color: isPlayer
                ? const Color(0xFFFFE066)
                : isAlly
                    ? const Color(0xFFBAE6FD)
                    : Colors.white,
            fontSize: 9.5 * scale,
            fontWeight: FontWeight.w900,
            shadows: const [Shadow(color: Colors.black, blurRadius: 3)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, barY - 15 * scale));
    }

    // Emote bubble
    if (emoteText != null && emoteText.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: emoteText,
          style: TextStyle(fontSize: 16 * scale),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final rect = Rect.fromCenter(
        center: Offset(0, -58 * scale),
        width: tp.width + 12 * scale,
        height: tp.height + 6 * scale,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(10)),
        Paint()..color = Colors.white.withValues(alpha: 0.92),
      );
      tp.paint(canvas, Offset(rect.left + 6 * scale, rect.top + 3 * scale));
    }

    canvas.restore();
  }

  static void _drawPet(
    Canvas canvas,
    Offset pos,
    PetProfile pet,
    double time,
    double scale,
  ) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.scale(scale);
    // Glow aura
    canvas.drawCircle(
      Offset.zero,
      11,
      Paint()..color = pet.glowColor.withValues(alpha: 0.25 + 0.1 * sin(time * 6)),
    );
    if (pet.id == 'dron') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 13, height: 9),
          const Radius.circular(4),
        ),
        Paint()..color = pet.primaryColor,
      );
      canvas.drawCircle(const Offset(0, 0), 2.5, Paint()..color = pet.glowColor);
    } else {
      // Kitsune / Lobo cute ears & glowing body
      canvas.drawCircle(Offset.zero, 7.2, Paint()..color = pet.primaryColor);
      final earPath = Path()
        ..moveTo(-5, -4)
        ..lineTo(-7, -11)
        ..lineTo(-1, -6)
        ..moveTo(5, -4)
        ..lineTo(7, -11)
        ..lineTo(1, -6);
      canvas.drawPath(earPath, Paint()..color = pet.primaryColor);
      canvas.drawCircle(const Offset(-2.4, -1), 1.3, Paint()..color = Colors.white);
      canvas.drawCircle(const Offset(2.4, -1), 1.3, Paint()..color = Colors.white);
      // Animated tail
      canvas.drawCircle(
        Offset(-7, 3 + sin(time * 8) * 2),
        3.2,
        Paint()..color = pet.glowColor,
      );
    }
    canvas.restore();
  }
}
