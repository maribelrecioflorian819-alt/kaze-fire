import 'package:material_ui/material_ui.dart';
import '../models/game_models.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import '../widgets/ambient_particles.dart';
import 'lobby_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _busy = false;
  int _bgHero = 0;

  static const _heroSlides = [
    'assets/images/lobby_kairo.jpg',
    'assets/images/lobby_yuki.jpg',
    'assets/images/lobby_akira.jpg',
    'assets/images/lobby_sora.jpg',
  ];

  void _enterLobby(UserAccount account) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => LobbyScreen(initialAccount: account),
        transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
      ),
    );
  }

  Future<void> _handleGoogleOAuth() async {
    setState(() => _busy = true);
    final res = await AuthService.signInWithGoogle();
    if (!mounted) return;
    setState(() => _busy = false);

    if (res.account != null) {
      _enterLobby(res.account!);
      return;
    }

    if (res.needsOAuthSetup) {
      _showGoogleFallbackDialog(res.error ?? 'OAuth no vinculado aún.');
    } else if (res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.error!),
          backgroundColor: const Color(0xFFB91C1C),
        ),
      );
    }
  }

  void _showGoogleFallbackDialog(String reason) {
    final nameCtrl = TextEditingController(text: 'WANDEL_PRO');
    final emailCtrl = TextEditingController(text: 'jugador@gmail.com');
    String selectedHero = 'kairo';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: const Color(0xFF101524),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF4285F4), width: 1.4),
          ),
          title: const Row(
            children: [
              Icon(Icons.g_mobiledata_rounded, color: Color(0xFF4285F4), size: 34),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Acceso con cuenta Google',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4285F4).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF4285F4).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      reason,
                      style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDeco('Nombre de jugador', Icons.person_outline),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDeco('Correo Gmail', Icons.email_outlined),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Héroe inicial:',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: GameCatalog.heroes.map((h) {
                      final active = selectedHero == h.id;
                      return GestureDetector(
                        onTap: () => setD(() => selectedHero = h.id),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: active ? h.primaryColor : Colors.white24,
                              width: active ? 2.5 : 1,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundImage: AssetImage(h.avatarAsset),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _showOAuthConfigDialog();
              },
              child: const Text('Configurar Client ID', style: TextStyle(color: Color(0xFF60A5FA))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4285F4),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final acc = await AuthService.signInGoogleLocal(
                  name: nameCtrl.text,
                  email: emailCtrl.text,
                  heroId: selectedHero,
                );
                _enterLobby(acc);
              },
              child: const Text('ENTRAR AHORA', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  void _showLocalLoginDialog() {
    final userCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF101524),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFFF4D5A)),
        ),
        title: const Text(
          'Cuenta Wandel Inc',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: userCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Usuario (ej: Kairo_RD)', Icons.badge_outlined),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Correo electrónico', Icons.alternate_email),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B5C),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final acc = await AuthService.signInLocalAccount(
                username: userCtrl.text,
                email: emailCtrl.text,
              );
              _enterLobby(acc);
            },
            child: const Text('INICIAR SESIÓN', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Future<void> _showOAuthConfigDialog() async {
    final currentClient = await StorageService.loadGoogleClientId();
    final currentServer = await StorageService.loadServerUrl();
    if (!mounted) return;
    final clientCtrl = TextEditingController(text: currentClient);
    final serverCtrl = TextEditingController(text: currentServer);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF101524),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFFFC53D)),
        ),
        title: const Text(
          'Configuración OAuth & Multijugador',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Package: com.kazefire.kaze_fire\nSHA-1 Wandel Inc: D6:D1:43:A6:55:8B:4C:9A:F1:69:41:F8:2E:09:4A:A5:5F:AC:4A:15',
                  style: TextStyle(color: Color(0xFFFFE082), fontSize: 10.5, fontFamily: 'monospace'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: clientCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: _inputDeco(
                    'Google Web Client ID (opcional)',
                    Icons.vpn_key_outlined,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: serverCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: _inputDeco(
                    'Servidor WebSocket (ej: wss://tu-sala.com/ws)',
                    Icons.dns_outlined,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFB703),
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              await StorageService.saveGoogleClientId(clientCtrl.text);
              await StorageService.saveServerUrl(serverCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Configuración OAuth/Servidor guardada.')),
              );
            },
            child: const Text('GUARDAR', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDeco(String label, IconData icon) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
        prefixIcon: Icon(icon, color: Colors.white54, size: 19),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4285F4)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070910),
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 600),
            child: Image.asset(
              _heroSlides[_bgHero],
              key: ValueKey(_heroSlides[_bgHero]),
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  const Color(0xFF070910).withValues(alpha: 0.88),
                  const Color(0xFF070910).withValues(alpha: 0.45),
                  const Color(0xFF070910).withValues(alpha: 0.78),
                ],
              ),
            ),
          ),
          const AmbientParticles(kind: ParticleKind.sakura, count: 24),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
              child: Row(
                children: [
                  // Left branding
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF3B5C).withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFF3B5C)),
                          ),
                          child: const Text(
                            'WANDEL INC  •  v3.0.0',
                            style: TextStyle(
                              color: Color(0xFFFFD166),
                              fontWeight: FontWeight.w900,
                              fontSize: 10.5,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.asset(
                                'assets/images/kaze_fire_logo.png',
                                width: 58,
                                height: 58,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'KAZE FIRE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 46,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 4,
                                height: 1.0,
                                shadows: [
                                  Shadow(color: Color(0xFFFF3B5C), blurRadius: 24),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'ANIME BATTLE ROYALE  •  MULTIJUGADOR',
                          style: TextStyle(
                            color: Color(0xFFFFB703),
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.2,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: const [
                            _FeatureChip(Icons.verified_user, 'Google OAuth'),
                            _FeatureChip(Icons.groups, 'Amigos & Escuadra'),
                            _FeatureChip(Icons.map, '3 Mapas HD'),
                            _FeatureChip(Icons.person_pin, 'Héroes Visibles'),
                          ],
                        ),
                        const SizedBox(height: 18),
                        // Hero slide dots
                        Row(
                          children: List.generate(_heroSlides.length, (i) {
                            final active = _bgHero == i;
                            return GestureDetector(
                              onTap: () => setState(() => _bgHero = i),
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                width: active ? 26 : 10,
                                height: 6,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  color: active
                                      ? const Color(0xFFFFC53D)
                                      : Colors.white30,
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  // Right auth card
                  Expanded(
                    flex: 4,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E1320).withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.5),
                            blurRadius: 30,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'INICIAR SESIÓN',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Guarda tu rango, amigos, skins y escuadra',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white60, fontSize: 11.5),
                          ),
                          const SizedBox(height: 16),
                          // Google OAuth Button
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF1F2937),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _busy ? null : _handleGoogleOAuth,
                            icon: _busy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(
                                    Icons.g_mobiledata_rounded,
                                    color: Color(0xFFEA4335),
                                    size: 28,
                                  ),
                            label: const Text(
                              'CONTINUAR CON GOOGLE',
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Local Wandel account
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF3B5C),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _busy ? null : _showLocalLoginDialog,
                            icon: const Icon(Icons.person_add_alt_1, size: 19),
                            label: const Text(
                              'CUENTA WANDEL INC',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Guest button
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _busy
                                ? null
                                : () async {
                                    final acc = await AuthService.signInGuest();
                                    _enterLobby(acc);
                                  },
                            icon: const Icon(Icons.flash_on, color: Color(0xFFFFD166), size: 18),
                            label: const Text(
                              'JUGAR COMO INVITADO',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                            ),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: _showOAuthConfigDialog,
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.settings, color: Colors.white54, size: 14),
                                SizedBox(width: 5),
                                Text(
                                  'Configurar Google Client ID / Servidor',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 10.5,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FeatureChip(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFFFFD166), size: 13),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
