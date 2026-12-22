import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/game_models.dart';
import '../services/storage_service.dart';
import 'social_panels.dart';

class HeroesDialog extends StatelessWidget {
  final UserAccount account;
  final String equippedHeroId;
  final ValueChanged<String> onEquip;
  final ValueChanged<HeroProfile> onBuy;

  const HeroesDialog({
    super.key,
    required this.account,
    required this.equippedHeroId,
    required this.onEquip,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return ModalFrame(
      title: 'HÉROES ANIME (4 PERSONAJES)',
      icon: Icons.person_search_rounded,
      accent: const Color(0xFFFF4D5A),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.72,
        ),
        itemCount: GameCatalog.heroes.length,
        itemBuilder: (_, i) {
          final h = GameCatalog.heroes[i];
          final unlocked = account.unlockedHeroIds.contains(h.id);
          final equipped = equippedHeroId == h.id;
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: equipped ? const Color(0xFFFFD166) : h.primaryColor.withValues(alpha: 0.5),
                width: equipped ? 2.4 : 1.2,
              ),
              color: Colors.white.withValues(alpha: 0.04),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(h.lobbyAsset, fit: BoxFit.cover),
                      Positioned(
                        left: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            h.name,
                            style: TextStyle(
                              color: h.primaryColor,
                              fontWeight: FontWeight.w900,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    children: [
                      Text(
                        h.skillName,
                        style: const TextStyle(
                          color: Color(0xFFFFD166),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        h.skillDesc,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white60, fontSize: 8.8),
                      ),
                      const SizedBox(height: 5),
                      SizedBox(
                        width: double.infinity,
                        height: 26,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: equipped
                                ? const Color(0xFF22C55E)
                                : unlocked
                                    ? h.primaryColor
                                    : const Color(0xFFFFB703),
                            foregroundColor: equipped || !unlocked ? Colors.black : Colors.white,
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: equipped
                              ? null
                              : unlocked
                                  ? () {
                                      onEquip(h.id);
                                      Navigator.pop(context);
                                    }
                                  : () => onBuy(h),
                          child: Text(
                            equipped
                                ? 'EQUIPADO'
                                : unlocked
                                    ? 'EQUIPAR'
                                    : '${h.priceGold} ORO',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class ArmoryDialog extends StatelessWidget {
  final UserAccount account;
  final String primaryWeaponId;
  final String secondaryWeaponId;
  final ValueChanged<String> onEquipPrimary;
  final ValueChanged<String> onEquipSecondary;
  final ValueChanged<WeaponDef> onBuy;

  const ArmoryDialog({
    super.key,
    required this.account,
    required this.primaryWeaponId,
    required this.secondaryWeaponId,
    required this.onEquipPrimary,
    required this.onEquipSecondary,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return ModalFrame(
      title: 'ARMERÍA & SKINS MÍTICAS',
      icon: Icons.gps_fixed_rounded,
      accent: const Color(0xFFFFB703),
      maxWidth: 720,
      maxHeight: 380,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 68,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/images/weapon_banner.jpg', fit: BoxFit.cover),
                  Container(color: Colors.black.withValues(alpha: 0.42)),
                  const Positioned(
                    left: 14,
                    bottom: 10,
                    child: Text(
                      '¡APARECES EQUIPADO EN PARTIDA CON TU ARMA 1 Y ARMA 2!',
                      style: TextStyle(
                        color: Color(0xFFFFE082),
                        fontWeight: FontWeight.w900,
                        fontSize: 11.5,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.65,
              ),
              itemCount: GameCatalog.weapons.length,
              itemBuilder: (_, i) {
                final w = GameCatalog.weapons[i];
                final unlocked = account.unlockedWeaponIds.contains(w.id);
                final isP = primaryWeaponId == w.id;
                final isS = secondaryWeaponId == w.id;
                return Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isP
                          ? const Color(0xFFFFD166)
                          : isS
                              ? const Color(0xFF38BDF8)
                              : w.color.withValues(alpha: 0.45),
                      width: (isP || isS) ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(color: w.color, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${w.name} • ${w.skinName}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            w.rarity,
                            style: TextStyle(
                              color: w.accentColor,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      _statBar('DAÑO', (w.damage * w.pellets) / 100, w.color),
                      const SizedBox(height: 2),
                      _statBar('CADENCIA', (0.95 - w.fireInterval).clamp(0.1, 1.0), const Color(0xFF38BDF8)),
                      const Spacer(),
                      if (unlocked)
                        Row(
                          children: [
                            Expanded(
                              child: _miniBtn(
                                isP ? 'ARMA 1 ✓' : 'ARMA 1',
                                isP ? const Color(0xFFFFD166) : Colors.white12,
                                isP ? Colors.black : Colors.white,
                                () => onEquipPrimary(w.id),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: _miniBtn(
                                isS ? 'ARMA 2 ✓' : 'ARMA 2',
                                isS ? const Color(0xFF38BDF8) : Colors.white12,
                                isS ? Colors.black : Colors.white,
                                () => onEquipSecondary(w.id),
                              ),
                            ),
                          ],
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          height: 24,
                          child: _miniBtn(
                            'COMPRAR (${w.priceGold} ORO)',
                            const Color(0xFFFFB703),
                            Colors.black,
                            () => onBuy(w),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBar(String label, double frac, Color color) => Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(label, style: const TextStyle(color: Colors.white54, fontSize: 8.5)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: frac.clamp(0.05, 1.0),
                minHeight: 4.5,
                backgroundColor: Colors.white12,
                color: color,
              ),
            ),
          ),
        ],
      );

  Widget _miniBtn(String text, Color bg, Color fg, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            text,
            style: TextStyle(color: fg, fontSize: 9, fontWeight: FontWeight.w900),
          ),
        ),
      );
}

class PetsDialog extends StatelessWidget {
  final UserAccount account;
  final String equippedPetId;
  final ValueChanged<String> onEquip;
  final ValueChanged<PetProfile> onBuy;

  const PetsDialog({
    super.key,
    required this.account,
    required this.equippedPetId,
    required this.onEquip,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return ModalFrame(
      title: 'MASCOTAS ANIME (VISIBLES EN PARTIDA)',
      icon: Icons.pets_rounded,
      accent: const Color(0xFFA855F7),
      maxHeight: 280,
      child: Row(
        children: GameCatalog.pets.map((p) {
          final unlocked = account.unlockedPetIds.contains(p.id);
          final equipped = equippedPetId == p.id;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: equipped ? const Color(0xFFFFD166) : p.primaryColor.withValues(alpha: 0.55),
                  width: equipped ? 2.2 : 1.2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [p.glowColor, p.primaryColor]),
                      boxShadow: [
                        BoxShadow(color: p.primaryColor.withValues(alpha: 0.5), blurRadius: 14),
                      ],
                    ),
                    child: Icon(
                      p.id == 'dron' ? Icons.smart_toy : Icons.pets,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    p.name,
                    style: TextStyle(color: p.glowColor, fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                  Text(
                    p.passiveTitle,
                    style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    p.passiveDesc,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white60, fontSize: 9.5),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: equipped
                            ? const Color(0xFF22C55E)
                            : unlocked
                                ? p.primaryColor
                                : const Color(0xFF38BDF8),
                        foregroundColor: equipped || !unlocked ? Colors.black : Colors.white,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: equipped
                          ? null
                          : unlocked
                              ? () {
                                  onEquip(p.id);
                                  Navigator.pop(context);
                                }
                              : () => onBuy(p),
                      child: Text(
                        equipped
                            ? 'EQUIPADA'
                            : unlocked
                                ? 'EQUIPAR'
                                : '${p.priceDiamonds} 💎',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class MapSelectorDialog extends StatelessWidget {
  final String selectedMapId;
  final ValueChanged<String> onSelect;

  const MapSelectorDialog({
    super.key,
    required this.selectedMapId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return ModalFrame(
      title: 'SELECCIONA TU MAPA',
      icon: Icons.map_rounded,
      accent: const Color(0xFFFF7AA2),
      maxHeight: 295,
      child: Row(
        children: GameCatalog.maps.map((m) {
          final active = selectedMapId == m.id;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                onSelect(m.id);
                Navigator.pop(context);
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: active ? const Color(0xFFFFD166) : Colors.white24,
                    width: active ? 2.8 : 1.2,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(m.previewAsset, fit: BoxFit.cover),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.85),
                          ],
                        ),
                      ),
                    ),
                    if (active)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD166),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'ACTIVO',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w900,
                              fontSize: 9.5,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.name,
                            style: TextStyle(
                              color: m.accentGlow,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            m.subtitle,
                            style: const TextStyle(color: Colors.white70, fontSize: 10),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            m.pois.take(3).join(' • '),
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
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
        }).toList(),
      ),
    );
  }
}

class RouletteDialog extends StatefulWidget {
  final UserAccount account;
  final void Function(int goldDelta, int diamondDelta, String label) onReward;

  const RouletteDialog({
    super.key,
    required this.account,
    required this.onReward,
  });

  @override
  State<RouletteDialog> createState() => _RouletteDialogState();
}

class _RouletteDialogState extends State<RouletteDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinCtrl;
  bool _freeAvailable = false;
  bool _spinning = false;
  double _currentAngle = 0;
  double _targetAngle = 0;
  String _lastWin = '';

  static const _prizes = [
    ('500 ORO', 500, 0, Color(0xFFF59E0B)),
    ('30 💎', 0, 30, Color(0xFF38BDF8)),
    ('1000 ORO', 1000, 0, Color(0xFFFF6B35)),
    ('60 💎', 0, 60, Color(0xFFA855F7)),
    ('350 ORO', 350, 0, Color(0xFF10B981)),
    ('120 💎', 0, 120, Color(0xFFFF3B5C)),
    ('1500 ORO', 1500, 0, Color(0xFFFFD166)),
    ('20 💎', 0, 20, Color(0xFF06B6D4)),
  ];

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..addListener(() {
        setState(() {});
      });
    StorageService.canFreeSpinToday().then((ok) {
      if (mounted) setState(() => _freeAvailable = ok);
    });
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  Future<void> _spin({required bool free}) async {
    if (_spinning) return;
    if (!free && widget.account.gold < 300) {
      setState(() => _lastWin = 'Oro insuficiente (necesitas 300 oro).');
      return;
    }

    final idx = Random().nextInt(_prizes.length);
    final sliceAngle = (2 * pi) / _prizes.length;
    _targetAngle = _currentAngle + (pi * 2 * 5) + (idx * sliceAngle);
    setState(() {
      _spinning = true;
      _lastWin = '';
    });

    if (free) {
      await StorageService.markFreeSpinUsed();
      _freeAvailable = false;
    }

    _spinCtrl.reset();
    await _spinCtrl.forward();
    _currentAngle = _targetAngle % (pi * 2);

    final prize = _prizes[(_prizes.length - idx) % _prizes.length];
    final cost = free ? 0 : -300;
    widget.onReward(prize.$2 + cost, prize.$3, prize.$1);
    if (mounted) {
      setState(() {
        _spinning = false;
        _lastWin = '¡Ganaste ${prize.$1}!';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Curves.easeOutCubic.transform(_spinCtrl.value);
    final angle = _spinning
        ? _currentAngle + (_targetAngle - _currentAngle) * t
        : _currentAngle;

    return ModalFrame(
      title: 'RULETA SAKURA ROYALE',
      icon: Icons.casino_rounded,
      accent: const Color(0xFFFF7AA2),
      maxHeight: 330,
      child: Row(
        children: [
          Expanded(
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(
                    angle: angle,
                    child: CustomPaint(
                      size: const Size(210, 210),
                      painter: _WheelPainter(_prizes),
                    ),
                  ),
                  const Positioned(
                    top: 0,
                    child: Icon(Icons.arrow_drop_down,
                        color: Color(0xFFFFD166), size: 38),
                  ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF0E1322),
                    ),
                    child: const Icon(Icons.auto_awesome, color: Color(0xFFFFD166)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 240,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Premios garantizados en cada giro:\nhasta 1500 ORO o 120 💎',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _freeAvailable
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFFFB703),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _spinning ? null : () => _spin(free: _freeAvailable),
                    icon: const Icon(Icons.refresh),
                    label: Text(
                      _freeAvailable ? 'GIRO GRATIS DIARIO' : 'GIRAR (300 ORO)',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                if (_lastWin.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD166).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _lastWin,
                      style: const TextStyle(
                        color: Color(0xFFFFE082),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  final List<(String, int, int, Color)> prizes;
  _WheelPainter(this.prizes);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final sweep = (2 * pi) / prizes.length;
    for (var i = 0; i < prizes.length; i++) {
      final p = prizes[i];
      final paint = Paint()..color = p.$4;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * sweep - pi / 2,
        sweep,
        true,
        paint,
      );
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(i * sweep - pi / 2 + sweep / 2);
      final tp = TextPainter(
        text: TextSpan(
          text: p.$1,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w900,
            fontSize: 10.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(radius * 0.42, -tp.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFFFD166)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MissionsDialog extends StatelessWidget {
  final UserAccount account;
  final void Function(LobbyMission m) onClaim;

  const MissionsDialog({
    super.key,
    required this.account,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final missions = [
      LobbyMission(
        id: 'm_play_1',
        title: 'Veterano de Wandel Inc',
        desc: 'Juega 1 partida en cualquier mapa.',
        target: 1,
        progress: account.matchesPlayed.clamp(0, 1),
        rewardGold: 500,
        rewardXp: 80,
      ),
      LobbyMission(
        id: 'm_kills_5',
        title: 'Cazador Sakura',
        desc: 'Elimina a 5 enemigos en combate.',
        target: 5,
        progress: account.kills.clamp(0, 5),
        rewardDiamonds: 45,
        rewardXp: 120,
      ),
      LobbyMission(
        id: 'm_hs_2',
        title: 'Precisión Letal',
        desc: 'Consigue 2 headshots en partida.',
        target: 2,
        progress: account.headshots.clamp(0, 2),
        rewardGold: 800,
        rewardDiamonds: 25,
        rewardXp: 150,
      ),
      LobbyMission(
        id: 'm_win_1',
        title: '¡Rey del Booyah!',
        desc: 'Gana 1 partida y reclama tu premio.',
        target: 1,
        progress: account.wins.clamp(0, 1),
        rewardGold: 1200,
        rewardDiamonds: 60,
        rewardXp: 250,
      ),
    ];

    return ModalFrame(
      title: 'PASE BOOYAH & MISIONES DIARIAS',
      icon: Icons.military_tech_rounded,
      accent: const Color(0xFF22C55E),
      child: ListView.builder(
        itemCount: missions.length,
        itemBuilder: (_, i) {
          final m = missions[i];
          final claimed = account.claimedMissionIds.contains(m.id);
          final ready = m.progress >= m.target && !claimed;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: ready ? const Color(0xFF22C55E) : Colors.white12,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.title,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13),
                      ),
                      Text(m.desc, style: const TextStyle(color: Colors.white60, fontSize: 11)),
                      const SizedBox(height: 5),
                      LinearProgressIndicator(
                        value: (m.progress / m.target).clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: Colors.white12,
                        color: const Color(0xFF22C55E),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      [
                        if (m.rewardGold > 0) '${m.rewardGold} ORO',
                        if (m.rewardDiamonds > 0) '${m.rewardDiamonds} 💎',
                      ].join(' + '),
                      style: const TextStyle(
                        color: Color(0xFFFFD166),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: claimed
                            ? Colors.white12
                            : ready
                                ? const Color(0xFF22C55E)
                                : Colors.white24,
                        foregroundColor: ready ? Colors.black : Colors.white70,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: ready ? () => onClaim(m) : null,
                      child: Text(
                        claimed
                            ? 'RECLAMADO'
                            : ready
                                ? 'RECLAMAR'
                                : '${m.progress}/${m.target}',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class SettingsDialog extends StatefulWidget {
  final HudSettings settings;
  final ValueChanged<HudSettings> onSave;
  final VoidCallback onOpenHudEditor;

  const SettingsDialog({
    super.key,
    required this.settings,
    required this.onSave,
    required this.onOpenHudEditor,
  });

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late HudSettings _s;
  final TextEditingController _oauthCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _s = widget.settings;
    StorageService.loadGoogleClientId().then((v) {
      if (mounted) _oauthCtrl.text = v;
    });
  }

  @override
  void dispose() {
    _oauthCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ModalFrame(
      title: 'CONFIGURACIÓN  •  WANDEL INC',
      icon: Icons.settings_rounded,
      accent: const Color(0xFF94A3B8),
      maxHeight: 350,
      child: SingleChildScrollView(
        child: Column(
          children: [
            SwitchListTile(
              dense: true,
              title: const Text('Aim Assist (Asistencia de mira)',
                  style: TextStyle(color: Colors.white, fontSize: 13)),
              value: _s.aimAssist,
              activeThumbColor: const Color(0xFFFFD166),
              onChanged: (v) => setState(() => _s = _s.copyWith(aimAssist: v)),
            ),
            SwitchListTile(
              dense: true,
              title: const Text('Auto-Loot inteligente',
                  style: TextStyle(color: Colors.white, fontSize: 13)),
              value: _s.autoLoot,
              activeThumbColor: const Color(0xFFFFD166),
              onChanged: (v) => setState(() => _s = _s.copyWith(autoLoot: v)),
            ),
            SwitchListTile(
              dense: true,
              title: const Text('Mostrar FPS y Ping en partida',
                  style: TextStyle(color: Colors.white, fontSize: 13)),
              value: _s.showFps,
              activeThumbColor: const Color(0xFFFFD166),
              onChanged: (v) => setState(() => _s = _s.copyWith(showFps: v)),
            ),
            Row(
              children: [
                const Text('Sensibilidad:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                Expanded(
                  child: Slider(
                    value: _s.sensitivity,
                    min: 0.6,
                    max: 1.8,
                    activeColor: const Color(0xFFFF4D5A),
                    onChanged: (v) => setState(() => _s = _s.copyWith(sensitivity: v)),
                  ),
                ),
                Text('${(_s.sensitivity * 100).round()}%',
                    style: const TextStyle(color: Colors.white, fontSize: 12)),
              ],
            ),
            TextField(
              controller: _oauthCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 11.5),
              decoration: InputDecoration(
                labelText: 'Google OAuth Web Client ID (opcional)',
                labelStyle: const TextStyle(color: Colors.white60, fontSize: 11),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF38BDF8),
                    side: const BorderSide(color: Color(0xFF38BDF8)),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onOpenHudEditor();
                  },
                  icon: const Icon(Icons.touch_app, size: 17),
                  label: const Text('EDITOR HUD TÁCTIL'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFB703),
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () async {
                    await StorageService.saveGoogleClientId(_oauthCtrl.text);
                    widget.onSave(_s);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('GUARDAR CAMBIOS',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ShopDialog extends StatelessWidget {
  final UserAccount account;
  final VoidCallback onBuyGoldPack;
  final void Function(String heroId, int priceGold) onBuySora;
  final void Function(String petId, int priceDiamonds) onBuyDron;

  const ShopDialog({
    super.key,
    required this.account,
    required this.onBuyGoldPack,
    required this.onBuySora,
    required this.onBuyDron,
  });

  @override
  Widget build(BuildContext context) {
    final hasSora = account.unlockedHeroIds.contains('sora');
    final hasDron = account.unlockedPetIds.contains('dron');

    return ModalFrame(
      title: 'TIENDA SAKURA  •  WANDEL INC',
      icon: Icons.storefront_rounded,
      accent: const Color(0xFFFFD166),
      maxHeight: 280,
      child: Row(
        children: [
          _shopCard(
            title: 'HÉROE SORA',
            subtitle: 'Shinobi Esmeralda + Rifle Jade',
            color: const Color(0xFF10B981),
            price: hasSora ? 'DESBLOQUEADO' : '2200 ORO',
            image: 'assets/images/lobby_sora.jpg',
            onTap: hasSora ? null : () => onBuySora('sora', 2200),
          ),
          const SizedBox(width: 10),
          _shopCard(
            title: 'DRON VOLT',
            subtitle: 'Botiquines curan +25 HP extra',
            color: const Color(0xFFA855F7),
            price: hasDron ? 'DESBLOQUEADO' : '120 💎',
            image: 'assets/images/weapon_banner.jpg',
            onTap: hasDron ? null : () => onBuyDron('dron', 120),
          ),
          const SizedBox(width: 10),
          _shopCard(
            title: 'COFRE +1000 ORO',
            subtitle: 'Canjea 50 💎 por 1000 ORO',
            color: const Color(0xFFFFB703),
            price: '50 💎',
            image: 'assets/images/wandel_splash_bg.jpg',
            onTap: onBuyGoldPack,
          ),
        ],
      ),
    );
  }

  Widget _shopCard({
    required String title,
    required String subtitle,
    required Color color,
    required String price,
    required String image,
    VoidCallback? onTap,
  }) =>
      Expanded(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.6)),
            color: Colors.white.withValues(alpha: 0.04),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Expanded(
                child: Image.asset(image, fit: BoxFit.cover, width: double.infinity),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    Text(title,
                        style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 12)),
                    Text(subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white60, fontSize: 9.5)),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: onTap == null ? Colors.white12 : color,
                          foregroundColor: onTap == null ? Colors.white54 : Colors.black,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: onTap,
                        child: Text(price,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10.5)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class EmotesDialog extends StatelessWidget {
  final UserAccount account;
  final String equippedEmoteId;
  final ValueChanged<String> onEquip;
  final ValueChanged<EmoteDef> onPreview;
  final ValueChanged<EmoteDef> onBuy;

  const EmotesDialog({
    super.key,
    required this.account,
    required this.equippedEmoteId,
    required this.onEquip,
    required this.onPreview,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return ModalFrame(
      title: 'EMOTES Y BAILES  •  ¡ROCKY GRATIS!',
      icon: Icons.emoji_emotions_rounded,
      accent: const Color(0xFFFFB703),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.05,
        ),
        itemCount: GameCatalog.emotes.length,
        itemBuilder: (_, i) {
          final e = GameCatalog.emotes[i];
          final unlocked = e.isFree || account.unlockedEmoteIds.contains(e.id);
          final equipped = equippedEmoteId == e.id;
          return Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  e.color.withValues(alpha: 0.22),
                  const Color(0xFF0E1322).withValues(alpha: 0.92),
                ],
              ),
              border: Border.all(
                color: equipped
                    ? const Color(0xFF22C55E)
                    : e.isFree
                        ? const Color(0xFFFFD166)
                        : e.color.withValues(alpha: 0.55),
                width: equipped || e.isFree ? 2.2 : 1.2,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: e.isFree
                            ? const Color(0xFF22C55E)
                            : e.color.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        e.isFree ? 'GRATIS' : e.rarity,
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (e.isDance)
                      const Icon(Icons.music_note_rounded,
                          color: Color(0xFFFFD166), size: 14),
                  ],
                ),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(e.emoji, style: const TextStyle(fontSize: 32)),
                        const SizedBox(height: 2),
                        Text(
                          e.name.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          e.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 8.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 26,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: e.accentColor),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: () {
                            onPreview(e);
                            Navigator.pop(context);
                          },
                          child: const Text(
                            'PROBAR',
                            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: SizedBox(
                        height: 26,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: equipped
                                ? const Color(0xFF22C55E)
                                : unlocked
                                    ? e.color
                                    : const Color(0xFFFFB703),
                            foregroundColor: Colors.black,
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: equipped
                              ? null
                              : unlocked
                                  ? () {
                                      onEquip(e.id);
                                      Navigator.pop(context);
                                    }
                                  : () => onBuy(e),
                          child: Text(
                            equipped
                                ? 'ACTIVO'
                                : unlocked
                                    ? 'EQUIPAR'
                                    : e.priceDiamonds > 0
                                        ? '${e.priceDiamonds} 💎'
                                        : '${e.priceGold} ORO',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
