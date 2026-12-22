import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/game_models.dart';

class AmbientParticles extends StatefulWidget {
  final ParticleKind kind;
  final int count;
  final double speedMultiplier;

  const AmbientParticles({
    super.key,
    this.kind = ParticleKind.sakura,
    this.count = 34,
    this.speedMultiplier = 1.0,
  });

  @override
  State<AmbientParticles> createState() => _AmbientParticlesState();
}

class _AmbientParticlesState extends State<AmbientParticles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final rng = Random(42);
    _particles = List.generate(widget.count, (_) {
      return _Particle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        vx: (rng.nextDouble() - 0.35) * 0.045,
        vy: 0.045 + rng.nextDouble() * 0.07,
        size: 3.0 + rng.nextDouble() * 5.0,
        rot: rng.nextDouble() * pi * 2,
        rotSpeed: (rng.nextDouble() - 0.5) * 2.5,
        alpha: 0.35 + rng.nextDouble() * 0.55,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..addListener(() {
        final dt = 0.016 * widget.speedMultiplier;
        for (final p in _particles) {
          p.x += p.vx * dt;
          p.y += p.vy * dt;
          p.rot += p.rotSpeed * dt;
          if (p.y > 1.08) {
            p.y = -0.06;
            p.x = (p.x + 0.37) % 1.0;
          }
          if (p.x > 1.08) p.x = -0.05;
          if (p.x < -0.08) p.x = 1.05;
        }
        setState(() {});
      })
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _ParticlePainter(
          particles: _particles,
          kind: widget.kind,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _Particle {
  double x, y, vx, vy, size, rot, rotSpeed, alpha;
  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.rot,
    required this.rotSpeed,
    required this.alpha,
  });
}

class _ParticlePainter extends CustomPainter {
  final List<_Particle> particles;
  final ParticleKind kind;

  _ParticlePainter({required this.particles, required this.kind});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final p in particles) {
      final pos = Offset(p.x * size.width, p.y * size.height);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.rot);

      if (kind == ParticleKind.sakura) {
        paint.color = const Color(0xFFFFA8C5).withValues(alpha: p.alpha);
        final path = Path()
          ..moveTo(0, -p.size)
          ..quadraticBezierTo(p.size * 0.9, -p.size * 0.2, 0, p.size)
          ..quadraticBezierTo(-p.size * 0.9, -p.size * 0.2, 0, -p.size);
        canvas.drawPath(path, paint);
      } else if (kind == ParticleKind.neon) {
        paint.color = ((p.rot > 0)
                ? const Color(0xFF00E5FF)
                : const Color(0xFFFF2A85))
            .withValues(alpha: p.alpha);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size * 0.45,
              height: p.size * 2.2,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      } else {
        paint.color = Colors.white.withValues(alpha: p.alpha);
        canvas.drawCircle(Offset.zero, p.size * 0.55, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => true;
}
