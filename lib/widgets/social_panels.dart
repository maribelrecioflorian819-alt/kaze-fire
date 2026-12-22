import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/game_models.dart';
import '../services/multiplayer_service.dart';
import '../services/storage_service.dart';

class ModalFrame extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final Widget child;
  final double maxWidth;
  final double maxHeight;

  const ModalFrame({
    super.key,
    required this.title,
    required this.icon,
    this.accent = const Color(0xFFFF4D5A),
    required this.child,
    this.maxWidth = 680,
    this.maxHeight = 360,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1322).withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withValues(alpha: 0.65), width: 1.5),
          boxShadow: [
            BoxShadow(color: accent.withValues(alpha: 0.25), blurRadius: 28),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(18)),
              ),
              child: Row(
                children: [
                  Icon(icon, color: accent, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FriendsPanelDialog extends StatefulWidget {
  final UserAccount account;
  final List<FriendEntry> friends;
  final List<FriendRequest> requests;
  final Set<String> squadUids;
  final ValueChanged<List<FriendEntry>> onFriendsChanged;
  final ValueChanged<List<FriendRequest>> onRequestsChanged;
  final ValueChanged<FriendEntry> onInviteToSquad;

  const FriendsPanelDialog({
    super.key,
    required this.account,
    required this.friends,
    required this.requests,
    required this.squadUids,
    required this.onFriendsChanged,
    required this.onRequestsChanged,
    required this.onInviteToSquad,
  });

  @override
  State<FriendsPanelDialog> createState() => _FriendsPanelDialogState();
}

class _FriendsPanelDialogState extends State<FriendsPanelDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final TextEditingController _addCtrl = TextEditingController();
  late List<FriendEntry> _friends;
  late List<FriendRequest> _requests;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _friends = List.from(widget.friends);
    _requests = List.from(widget.requests);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _addCtrl.dispose();
    super.dispose();
  }

  void _addCustomFriend() {
    final query = _addCtrl.text.trim();
    if (query.isEmpty) return;

    // Look up in community directory first
    final found = GameCatalog.communityDirectory.where((e) =>
        e.uid.toLowerCase() == query.toLowerCase() ||
        e.name.toLowerCase() == query.toLowerCase());

    final FriendEntry entry;
    if (found.isNotEmpty) {
      entry = found.first;
    } else {
      final isId = query.toUpperCase().startsWith('KF-');
      final rng = Random(query.hashCode);
      final hero = GameCatalog.heroes[rng.nextInt(GameCatalog.heroes.length)];
      entry = FriendEntry(
        uid: isId ? query.toUpperCase() : 'KF-${100000 + rng.nextInt(899999)}',
        name: isId ? 'Jugador_${query.substring(query.length - 3)}' : query,
        heroId: hero.id,
        rank: 'DIAMANTE IV',
        status: FriendStatus.online,
      );
    }

    if (_friends.any((f) => f.uid == entry.uid)) {
      _toast('${entry.name} ya está en tu lista de amigos.');
      return;
    }

    setState(() {
      _friends.insert(0, entry);
      _addCtrl.clear();
    });
    widget.onFriendsChanged(_friends);
    _toast('¡${entry.name} (${entry.uid}) agregado a tus amigos!');
  }

  void _acceptRequest(FriendRequest req) {
    setState(() {
      _requests.removeWhere((r) => r.uid == req.uid);
      if (!_friends.any((f) => f.uid == req.uid)) {
        _friends.insert(
          0,
          FriendEntry(
            uid: req.uid,
            name: req.name,
            heroId: req.heroId,
            rank: req.rank,
            status: FriendStatus.online,
            isVerified: true,
          ),
        );
      }
    });
    widget.onFriendsChanged(_friends);
    widget.onRequestsChanged(_requests);
    _toast('Aceptaste a ${req.name}. ¡Invítalo a tu escuadra!');
  }

  void _rejectRequest(FriendRequest req) {
    setState(() => _requests.removeWhere((r) => r.uid == req.uid));
    widget.onRequestsChanged(_requests);
  }

  void _removeFriend(FriendEntry f) {
    setState(() => _friends.removeWhere((x) => x.uid == f.uid));
    widget.onFriendsChanged(_friends);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  Color _statusColor(FriendStatus s) {
    switch (s) {
      case FriendStatus.online:
        return const Color(0xFF22C55E);
      case FriendStatus.inMatch:
        return const Color(0xFFF59E0B);
      case FriendStatus.offline:
        return Colors.white38;
    }
  }

  String _statusLabel(FriendStatus s) {
    switch (s) {
      case FriendStatus.online:
        return 'En línea';
      case FriendStatus.inMatch:
        return 'En partida';
      case FriendStatus.offline:
        return 'Desconectado';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModalFrame(
      title: 'AMIGOS & AGREGAR USUARIOS',
      icon: Icons.group_add_rounded,
      accent: const Color(0xFF38BDF8),
      child: Column(
        children: [
          // My Player ID copy bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                const Icon(Icons.qr_code_2, color: Color(0xFFFFD166), size: 18),
                const SizedBox(width: 8),
                Text(
                  'TU ID: ${widget.account.uid}  •  ${widget.account.displayName}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: const Color(0xFF38BDF8),
                  ),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: widget.account.uid));
                    _toast('ID ${widget.account.uid} copiado.');
                  },
                  icon: const Icon(Icons.copy, size: 14),
                  label: const Text('COPIAR ID', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TabBar(
            controller: _tabCtrl,
            indicatorColor: const Color(0xFF38BDF8),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            tabs: [
              Tab(text: 'AMIGOS (${_friends.length})'),
              Tab(text: 'SOLICITUDES (${_requests.length})'),
              const Tab(text: 'AGREGAR'),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                // Tab 1: Friends list
                ListView.builder(
                  itemCount: _friends.length,
                  itemBuilder: (_, i) {
                    final f = _friends[i];
                    final hero = GameCatalog.heroById(f.heroId);
                    final inSquad = widget.squadUids.contains(f.uid);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 7),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: inSquad
                              ? const Color(0xFFFFD166)
                              : Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 19,
                                backgroundImage: AssetImage(hero.avatarAsset),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: _statusColor(f.status),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.black, width: 1.5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      f.name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    if (f.isVerified) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.verified, color: Color(0xFF38BDF8), size: 14),
                                    ],
                                  ],
                                ),
                                Text(
                                  '${f.uid} • ${f.rank} • ${_statusLabel(f.status)}',
                                  style: const TextStyle(color: Colors.white60, fontSize: 10.5),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: inSquad
                                  ? Colors.white12
                                  : const Color(0xFFFFB703),
                              foregroundColor: inSquad ? Colors.white60 : Colors.black,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onPressed: inSquad ? null : () => widget.onInviteToSquad(f),
                            child: Text(
                              inSquad ? 'EN ESCUADRA' : 'INVITAR',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _removeFriend(f),
                            icon: const Icon(Icons.person_remove_outlined,
                                color: Colors.white38, size: 18),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                // Tab 2: Friend requests
                _requests.isEmpty
                    ? const Center(
                        child: Text(
                          'No tienes solicitudes pendientes.',
                          style: TextStyle(color: Colors.white54),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _requests.length,
                        itemBuilder: (_, i) {
                          final r = _requests[i];
                          final hero = GameCatalog.heroById(r.heroId);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 7),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 19,
                                  backgroundImage: AssetImage(hero.avatarAsset),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${r.name}  •  ${r.rank}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                        ),
                                      ),
                                      Text(
                                        '"${r.message}"',
                                        style: const TextStyle(color: Colors.white60, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF22C55E),
                                    foregroundColor: Colors.black,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: () => _acceptRequest(r),
                                  child: const Text('ACEPTAR',
                                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11)),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _rejectRequest(r),
                                  icon: const Icon(Icons.close, color: Color(0xFFFF4D5A)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                // Tab 3: Search & Add new users
                SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _addCtrl,
                              style: const TextStyle(color: Colors.white, fontSize: 13),
                              decoration: InputDecoration(
                                hintText: 'Ingresa nombre o ID (ej: KF-401288)',
                                hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                                prefixIcon: const Icon(Icons.search, color: Colors.white54),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.06),
                                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onSubmitted: (_) => _addCustomFriend(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF38BDF8),
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                            onPressed: _addCustomFriend,
                            icon: const Icon(Icons.person_add, size: 17),
                            label: const Text('AGREGAR',
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'JUGADORES RECOMENDADOS (WANDEL COMMUNITY)',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...GameCatalog.communityDirectory.map((c) {
                        final added = _friends.any((f) => f.uid == c.uid);
                        final hero = GameCatalog.heroById(c.heroId);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundImage: AssetImage(hero.avatarAsset),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${c.name}  •  ${c.uid}  •  ${c.rank}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: added
                                    ? null
                                    : () {
                                        setState(() => _friends.insert(0, c));
                                        widget.onFriendsChanged(_friends);
                                        _toast('${c.name} agregado.');
                                      },
                                child: Text(
                                  added ? 'AGREGADO ✓' : '+ AGREGAR',
                                  style: TextStyle(
                                    color: added
                                        ? const Color(0xFF22C55E)
                                        : const Color(0xFF38BDF8),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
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

class MultiplayerRoomDialog extends StatefulWidget {
  final MultiplayerService mp;
  final UserAccount account;
  final String heroId;
  final String petId;
  final String weaponId;

  const MultiplayerRoomDialog({
    super.key,
    required this.mp,
    required this.account,
    required this.heroId,
    required this.petId,
    required this.weaponId,
  });

  @override
  State<MultiplayerRoomDialog> createState() => _MultiplayerRoomDialogState();
}

class _MultiplayerRoomDialogState extends State<MultiplayerRoomDialog> {
  final TextEditingController _urlCtrl = TextEditingController();
  final TextEditingController _codeCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _codeCtrl.text = widget.mp.roomCode;
    StorageService.loadServerUrl().then((u) {
      if (mounted) _urlCtrl.text = u;
    });
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ModalFrame(
      title: 'SALA MULTIJUGADOR ONLINE / LAN',
      icon: Icons.wifi_tethering,
      accent: const Color(0xFF10B981),
      maxHeight: 330,
      child: AnimatedBuilder(
        animation: widget.mp,
        builder: (_, _) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (widget.mp.isConnected
                            ? const Color(0xFF10B981)
                            : const Color(0xFFF59E0B))
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: widget.mp.isConnected
                          ? const Color(0xFF10B981)
                          : const Color(0xFFF59E0B),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        widget.mp.isConnected ? Icons.cloud_done : Icons.sports_esports,
                        color: widget.mp.isConnected
                            ? const Color(0xFF34D399)
                            : const Color(0xFFFBBF24),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.mp.isConnected
                              ? 'CONECTADO  •  Sala: ${widget.mp.roomCode}  •  Ping: ${widget.mp.pingMs} ms  •  Jugadores: ${widget.mp.remotePlayers.length + 1}'
                              : 'MODO ESCUADRA LOCAL ACTIVO (Conecta tu servidor WebSocket `server/server.js` para partidas online con amigos)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _urlCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 12.5),
                  decoration: InputDecoration(
                    labelText: 'URL del Servidor WebSocket (ej: ws://192.168.1.10:8080)',
                    labelStyle: const TextStyle(color: Colors.white70, fontSize: 11.5),
                    prefixIcon: const Icon(Icons.dns, color: Colors.white54),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.06),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        style: const TextStyle(
                          color: Color(0xFFFFD166),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Código de Sala (vacío = crear nueva)',
                          labelStyle: const TextStyle(color: Colors.white70, fontSize: 11.5),
                          prefixIcon: const Icon(Icons.meeting_room, color: Colors.white54),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.06),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Generar código',
                      onPressed: () =>
                          _codeCtrl.text = widget.mp.generateRoomCode(),
                      icon: const Icon(Icons.casino, color: Color(0xFFFFD166)),
                    ),
                  ],
                ),
                if (widget.mp.lastError.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    widget.mp.lastError,
                    style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 11),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (widget.mp.isConnected)
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFF4D5A),
                          side: const BorderSide(color: Color(0xFFFF4D5A)),
                        ),
                        onPressed: () => widget.mp.disconnect(),
                        child: const Text('DESCONECTAR'),
                      ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                      ),
                      onPressed: widget.mp.isConnecting
                          ? null
                          : () async {
                              await StorageService.saveServerUrl(_urlCtrl.text);
                              final ok = await widget.mp.connect(
                                url: _urlCtrl.text,
                                uid: widget.account.uid,
                                name: widget.account.displayName,
                                heroId: widget.heroId,
                                petId: widget.petId,
                                weaponId: widget.weaponId,
                                joinRoomCode: _codeCtrl.text,
                              );
                              if (ok && mounted) {
                                _codeCtrl.text = widget.mp.roomCode;
                              }
                            },
                      icon: widget.mp.isConnecting
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.link),
                      label: const Text(
                        'CONECTAR / CREAR SALA',
                        style: TextStyle(fontWeight: FontWeight.w900),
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

class ProfileDialog extends StatelessWidget {
  final UserAccount account;
  final VoidCallback onSignOut;
  final VoidCallback onCopyId;

  const ProfileDialog({
    super.key,
    required this.account,
    required this.onSignOut,
    required this.onCopyId,
  });

  @override
  Widget build(BuildContext context) {
    final hero = GameCatalog.heroById(account.avatarHeroId);
    final kd = account.matchesPlayed > 0
        ? (account.kills / account.matchesPlayed).toStringAsFixed(1)
        : account.kills.toString();
    final hsPct = account.kills > 0
        ? ((account.headshots / account.kills) * 100).round()
        : 0;

    return ModalFrame(
      title: 'PERFIL DE JUGADOR  •  WANDEL INC',
      icon: Icons.badge_rounded,
      accent: account.rankColor,
      maxHeight: 330,
      child: Row(
        children: [
          Container(
            width: 190,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundImage: AssetImage(hero.avatarAsset),
                ),
                const SizedBox(height: 8),
                Text(
                  account.displayName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: account.provider == AuthProviderType.google
                        ? const Color(0xFF4285F4).withValues(alpha: 0.25)
                        : Colors.white12,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        account.provider == AuthProviderType.google
                            ? Icons.verified_user
                            : Icons.person,
                        size: 12,
                        color: account.provider == AuthProviderType.google
                            ? const Color(0xFF60A5FA)
                            : Colors.white70,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        account.providerLabel,
                        style: const TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  account.email,
                  style: const TextStyle(color: Colors.white54, fontSize: 10),
                  overflow: TextOverflow.ellipsis,
                ),
                TextButton.icon(
                  onPressed: onCopyId,
                  icon: const Icon(Icons.copy, size: 13),
                  label: Text(account.uid, style: const TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        account.rankColor.withValues(alpha: 0.35),
                        Colors.transparent,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: account.rankColor.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.emoji_events, color: account.rankColor, size: 28),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.rankTitle,
                            style: TextStyle(
                              color: account.rankColor,
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                            ),
                          ),
                          Text(
                            '${account.rankPoints} RP  •  Nivel ${account.level}',
                            style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.6,
                    children: [
                      _statBox('PARTIDAS', '${account.matchesPlayed}', Colors.white),
                      _statBox('BOOYAH!', '${account.wins}', const Color(0xFFFFD166)),
                      _statBox('BAJAS', '${account.kills}', const Color(0xFFFF4D5A)),
                      _statBox('K/D', kd, const Color(0xFF38BDF8)),
                      _statBox('HEADSHOTS', '$hsPct%', const Color(0xFFA855F7)),
                      _statBox('PASE XP', '${account.booyahPassXp}', const Color(0xFF22C55E)),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        onSignOut();
                      },
                      icon: const Icon(Icons.logout, size: 16),
                      label: const Text('CERRAR SESIÓN',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) => Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: Colors.white54, fontSize: 9.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
}
