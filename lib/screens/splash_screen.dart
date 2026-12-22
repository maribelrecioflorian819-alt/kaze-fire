import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/game_models.dart';
import '../services/storage_service.dart';
import '../widgets/ambient_particles.dart';
import 'auth_screen.dart';
import 'lobby_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl;
  late final AnimationController _pulseCtrl;
  double _progress = 0.0;
  String _status = 'Inicializando Wandel Engine...';
  Timer? _loaderTimer;

  static const _stages = [
    (0.18, 'Inicializando Wandel Engine v3.0...'),
    (0.38, 'Cargando héroes Kairo, Yuki, Akira y Sora...'),
    (0.58, 'Preparando Isla Sakura, Distrito Neon y Cumbre Glacial...'),
    (0.76, 'Configurando Google OAuth y red multijugador...'),
    (0.92, 'Optimizando personajes y armas en partida...'),
    (1.00, '¡Listo para el Booyah!'),
  ];

  @override
  void initState() {
    super.initState();
    _introCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _startLoading();
  }

  void _startLoading() {
    int stageIndex = 0;
    _loaderTimer = Timer.periodic(const Duration(milliseconds: 55), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _progress = (_progress + 0.022).clamp(0.0, 1.0);
        while (stageIndex < _stages.length &&
            _progress >= _stages[stageIndex].$1) {
          _status = _stages[stageIndex].$2;
          stageIndex++;
        }
      });

      if (_progress >= 1.0) {
        timer.cancel();
        Future.delayed(const Duration(milliseconds: 350), _goNext);
      }
    });
  }

  Future<void> _goNext() async {
    if (!mounted) return;
    final savedAccount = await StorageService.loadAccount();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => savedAccount != null
            ? LobbyScreen(initialAccount: savedAccount)
            : const AuthScreen(),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _loaderTimer?.cancel();
    _introCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070910),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/wandel_splash_bg.jpg',
            fit: BoxFit.cover,
          ),
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 1.0,
                colors: [
                  Colors.transparent,
                  const Color(0xFF070910).withValues(alpha: 0.72),
                ],
              ),
            ),
          ),
          const AmbientParticles(kind: ParticleKind.sakura, count: 28),
          Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([_introCtrl, _pulseCtrl]),
              builder: (_, _) {
                final scale = 0.85 + 0.15 * Curves.easeOutBack.transform(_introCtrl.value);
                final glow = 0.4 + 0.45 * _pulseCtrl.value;
                return Opacity(
                  opacity: _introCtrl.value.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: scale,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Wandel Inc Emblem
                        Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFFF3B5C),
                                Color(0xFFFFB703),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF4D5A)
                                    .withValues(alpha: glow),
                                blurRadius: 34,
                                spreadRadius: 6,
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(3),
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF0B0E18),
                            ),
                            child: Center(
                              child: CustomPaint(
                                size: const Size(46, 46),
                                painter: _WandelCrestPainter(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [
                              Color(0xFFFFFFFF),
                              Color(0xFFFFD166),
                              Color(0xFFFF4D6D),
                            ],
                          ).createShader(bounds),
                          child: const Text(
                            'WANDEL INC',
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 8,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFFFC53D)
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                          child: const Text(
                            'PRESENTA  •  KAZE FIRE v3.0.0',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 3.2,
                              color: Color(0xFFFFE082),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Loading bar bottom
          Positioned(
            left: 72,
            right: 72,
            bottom: 34,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _status,
                        style: const TextStyle(
                          color: Color(0xFFE2E8F0),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${(_progress * 100).round()}%',
                      style: const TextStyle(
                        color: Color(0xFFFFD166),
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    height: 8,
                    color: Colors.white.withValues(alpha: 0.14),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: _progress,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFFFF3B5C),
                                Color(0xFFFF9F1C),
                                Color(0xFFFFE066),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '© 2026 WANDEL INC  •  ANIME BATTLE ROYALE MULTIJUGADOR',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 9.5,
                    letterSpacing: 1.8,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WandelCrestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFD166), Color(0xFFFF3B5C)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Stylized geometric "W" blade emblem
    final path = Path()
      ..moveTo(w * 0.12, h * 0.24)
      ..lineTo(w * 0.30, h * 0.78)
      ..lineTo(w * 0.50, h * 0.38)
      ..lineTo(w * 0.70, h * 0.78)
      ..lineTo(w * 0.88, h * 0.24);
    canvas.drawPath(path, paint);

    // Subtle spark diamond above center
    final star = Paint()..color = const Color(0xFFFFE082);
    canvas.save();
    canvas.translate(w * 0.50, h * 0.18);
    canvas.rotate(pi / 4);
    canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 6, height: 6), star);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
