import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/game_models.dart';
import '../services/auth_service.dart';
import '../services/multiplayer_service.dart';
import '../services/storage_service.dart';
import '../widgets/ambient_particles.dart';
import '../widgets/lobby_panels.dart';
import '../widgets/social_panels.dart';
import 'auth_screen.dart';
import 'hud_editor_screen.dart';
import 'match_screen.dart';

class LobbyScreen extends StatefulWidget {
  final UserAccount initialAccount;

  const LobbyScreen({super.key, required this.initialAccount});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  late UserAccount _account;
  final MultiplayerService _mp = MultiplayerService();
  StreamSubscription? _mpSub;

  String _equippedHeroId = 'kairo';
  String _equippedPetId = 'kitsune';
  String _primaryWeaponId = 'm4a1_dragon';
  String _secondaryWeaponId = 'mp40_sakura';
  String _equippedEmoteId = 'rocky';
  String _selectedMapId = 'isla_sakura';
  GameModeType _mode = GameModeType.clasificatoria;
  SquadSizeMode _squadSize = SquadSizeMode.escuadra;

  List<FriendEntry> _friends = List.from(GameCatalog.defaultFriends);
  List<FriendRequest> _requests = List.from(GameCatalog.defaultRequests);
  List<SquadMember> _squad = [];
  HudSettings _hudSettings = HudSettings.defaults();

  final List<LobbyChatMessage> _chat = [];
  final TextEditingController _chatCtrl = TextEditingController();

  bool _isMatching = false;
  int _matchSeconds = 0;
  Timer? _matchTimer;
  EmoteDef? _activeEmote;
  Timer? _emoteBannerTimer;

  @override
  void initState() {
    super.initState();
    _account = widget.initialAccount;
    _equippedHeroId = _account.avatarHeroId;
    _rebuildSquad();
    _chat.addAll([
      LobbyChatMessage(
        sender: 'WANDEL INC',
        text: '¡Bienvenido a KAZE FIRE v3.0.0! Agrega amigos y juega con tus héroes visibles.',
        channel: 'SISTEMA',
        color: const Color(0xFFFFD166),
        time: DateTime.now(),
      ),
      LobbyChatMessage(
        sender: 'ZoroRD',
        text: 'Armen escuadra que subimos a Heroico 🔥',
        channel: 'GLOBAL',
        color: const Color(0xFF38BDF8),
        time: DateTime.now(),
      ),
    ]);
    _loadPersistentState();

    _mpSub = _mp.events.listen((event) {
      final type = event['type'] as String? ?? '';
      if (type == 'chat' && mounted) {
        setState(() {
          _chat.add(LobbyChatMessage(
            sender: event['sender'] as String? ?? 'Jugador',
            text: event['text'] as String? ?? '',
            channel: 'ESCUADRA',
            color: const Color(0xFF34D399),
            time: DateTime.now(),
          ));
        });
      } else if (type == 'start_match' && mounted && !_isMatching) {
        final mId = event['mapId'] as String? ?? _selectedMapId;
        _selectedMapId = mId;
        _enterMatch();
      }
    });
  }

  Future<void> _loadPersistentState() async {
    final loadout = await StorageService.loadLoadout();
    final friends = await StorageService.loadFriends();
    final requests = await StorageService.loadRequests();
    final hud = await StorageService.loadHudSettings();
    if (!mounted) return;
    setState(() {
      _equippedHeroId = loadout['hero'] ?? _equippedHeroId;
      _equippedPetId = loadout['pet'] ?? _equippedPetId;
      _primaryWeaponId = loadout['primary'] ?? _primaryWeaponId;
      _secondaryWeaponId = loadout['secondary'] ?? _secondaryWeaponId;
      _equippedEmoteId = loadout['emote'] ?? _equippedEmoteId;
      _selectedMapId = loadout['map'] ?? _selectedMapId;
      _friends = friends;
      _requests = requests;
      _hudSettings = hud;
      _rebuildSquad();
    });
  }

  void _playLobbyEmote(EmoteDef emote) {
    _emoteBannerTimer?.cancel();
    setState(() => _activeEmote = emote);
    _toast(
      emote.isDance ? '♪ Bailando ${emote.name} ${emote.emoji}' : emote.bubbleText,
      bg: emote.color.withValues(alpha: 0.9),
    );
    _emoteBannerTimer = Timer(
      Duration(milliseconds: (emote.durationSec * 1000).round()),
      () {
        if (mounted) setState(() => _activeEmote = null);
      },
    );
  }

  void _rebuildSquad() {
    final you = SquadMember(
      uid: _account.uid,
      name: _account.displayName,
      heroId: _equippedHeroId,
      petId: _equippedPetId,
      weaponId: _primaryWeaponId,
      rank: _account.rankTitle,
      isReady: true,
      isHost: true,
      isYou: true,
    );
    final others = _squad.where((m) => !m.isYou).toList();
    _squad = [you, ...others.take(_maxSquadMembers - 1)];
  }

  int get _maxSquadMembers {
    switch (_squadSize) {
      case SquadSizeMode.solo:
        return 1;
      case SquadSizeMode.duo:
        return 2;
      case SquadSizeMode.escuadra:
        return 4;
    }
  }

  Future<void> _saveAccount(UserAccount next) async {
    setState(() => _account = next);
    await StorageService.saveAccount(next);
  }

  void _toast(String msg, {Color bg = const Color(0xFF1E293B)}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: bg,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _inviteFriendToSquad(FriendEntry f) {
    if (_squadSize == SquadSizeMode.solo) {
      setState(() => _squadSize = SquadSizeMode.escuadra);
    }
    if (_squad.any((m) => m.uid == f.uid)) return;
    if (_squad.length >= _maxSquadMembers) {
      _toast('Tu escuadra está llena ($_maxSquadMembers/$_maxSquadMembers).');
      return;
    }
    setState(() {
      _squad.add(SquadMember(
        uid: f.uid,
        name: f.name,
        heroId: f.heroId,
        petId: 'lobo',
        weaponId: 'mp40_sakura',
        rank: f.rank,
        isReady: true,
      ));
      _chat.add(LobbyChatMessage(
        sender: 'ESCUADRA',
        text: '${f.name} se unió a tu escuadra.',
        channel: 'ESCUADRA',
        color: const Color(0xFF34D399),
        time: DateTime.now(),
      ));
    });
    _toast('${f.name} unido a la escuadra!', bg: const Color(0xFF047857));
  }

  void _sendChat() {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty) return;
    _chatCtrl.clear();
    if (_mp.isConnected) {
      _mp.sendChat(_account.displayName, text);
    }
    setState(() {
      _chat.add(LobbyChatMessage(
        sender: _account.displayName,
        text: text,
        channel: _mp.isConnected ? 'ESCUADRA' : 'GLOBAL',
        color: const Color(0xFFFFD166),
        time: DateTime.now(),
      ));
    });
  }

  void _startMatchmaking() {
    if (_isMatching) return;
    if (_mp.isConnected) {
      _mp.sendStartMatch(_selectedMapId, _mode.name);
      _enterMatch();
      return;
    }
    setState(() {
      _isMatching = true;
      _matchSeconds = 0;
    });
    _matchTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _matchSeconds++);
      if (_matchSeconds >= 2) {
        t.cancel();
        setState(() => _isMatching = false);
        _enterMatch();
      }
    });
  }

  void _cancelMatchmaking() {
    _matchTimer?.cancel();
    setState(() => _isMatching = false);
  }

  Future<void> _enterMatch() async {
    final map = GameCatalog.mapById(_selectedMapId);
    final hero = GameCatalog.heroById(_equippedHeroId);
    final pet = GameCatalog.petById(_equippedPetId);
    final primary = GameCatalog.weaponById(_primaryWeaponId);
    final secondary = GameCatalog.weaponById(_secondaryWeaponId);

    // Ensure squad mates appear if Duo/Escuadra selected so players feel the squad!
    final allies = List<SquadMember>.from(_squad.where((m) => !m.isYou));
    if (_squadSize != SquadSizeMode.solo && allies.isEmpty) {
      final fillFriends = _friends.take(_maxSquadMembers - 1);
      for (final f in fillFriends) {
        allies.add(SquadMember(
          uid: f.uid,
          name: f.name,
          heroId: f.heroId,
          petId: 'lobo',
          weaponId: 'mp40_sakura',
          rank: f.rank,
        ));
      }
    }

    final result = await Navigator.of(context).push<MatchResult>(
      MaterialPageRoute(
        builder: (_) => MatchScreen(
          account: _account,
          mapDef: map,
          hero: hero,
          pet: pet,
          primaryWeapon: primary,
          secondaryWeapon: secondary,
          allies: allies,
          mode: _mode,
          hudSettings: _hudSettings,
          multiplayer: _mp,
          equippedEmoteId: _equippedEmoteId,
        ),
      ),
    );

    if (result != null && mounted) {
      final newXp = _account.xp + result.rewardXp;
      final levelUp = newXp >= 1000;
      await _saveAccount(_account.copyWith(
        gold: _account.gold + result.rewardGold,
        xp: levelUp ? newXp - 1000 : newXp,
        level: levelUp ? _account.level + 1 : _account.level,
        rankPoints: (_account.rankPoints + result.rankDelta).clamp(1000, 9999),
        matchesPlayed: _account.matchesPlayed + 1,
        wins: _account.wins + (result.isVictory ? 1 : 0),
        kills: _account.kills + result.kills,
        headshots: _account.headshots + result.headshots,
        booyahPassXp: _account.booyahPassXp + (result.isVictory ? 120 : 45),
      ));
      _toast(
        result.isVictory
            ? '¡BOOYAH! +${result.rewardGold} ORO  •  +${result.rankDelta} RP'
            : 'Partida finalizada: +${result.rewardGold} ORO  •  ${result.rankDelta >= 0 ? '+' : ''}${result.rankDelta} RP',
        bg: result.isVictory ? const Color(0xFFB45309) : const Color(0xFF1E293B),
      );
    }
  }

  Future<void> _signOut() async {
    await _mp.disconnect();
    await AuthService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
  }

  @override
  void dispose() {
    _matchTimer?.cancel();
    _emoteBannerTimer?.cancel();
    _mpSub?.cancel();
    _chatCtrl.dispose();
    _mp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hero = GameCatalog.heroById(_equippedHeroId);
    final map = GameCatalog.mapById(_selectedMapId);
    final primary = GameCatalog.weaponById(_primaryWeaponId);
    final pet = GameCatalog.petById(_equippedPetId);

    return Scaffold(
      backgroundColor: const Color(0xFF070910),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-bleed Anime Hero Backdrop
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: Image.asset(
              hero.lobbyAsset,
              key: ValueKey(hero.lobbyAsset),
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
          ),
          // Soft dark vignette for crisp UI readability
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Colors.black.withValues(alpha: 0.62),
                  Colors.black.withValues(alpha: 0.14),
                  Colors.black.withValues(alpha: 0.68),
                ],
              ),
            ),
          ),
          AmbientParticles(kind: map.particleKind, count: 26),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: [
                  _buildTopBar(),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildLeftMenu(),
                        Expanded(
                          child: _buildCenterShowcase(hero, pet, primary),
                        ),
                        _buildRightPlayColumn(map),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildBottomBar(),
                ],
              ),
            ),
          ),

          if (_isMatching) _buildMatchmakingOverlay(map),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    final hero = GameCatalog.heroById(_equippedHeroId);
    return Row(
      children: [
        // Profile Pill
        GestureDetector(
          onTap: () => showDialog(
            context: context,
            builder: (_) => ProfileDialog(
              account: _account,
              onSignOut: _signOut,
              onCopyId: () {
                Clipboard.setData(ClipboardData(text: _account.uid));
                _toast('ID ${_account.uid} copiado.');
              },
            ),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF0E1322).withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _account.rankColor.withValues(alpha: 0.8)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundImage: AssetImage(hero.avatarAsset),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          _account.displayName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                        if (_account.provider == AuthProviderType.google) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified_user,
                              color: Color(0xFF60A5FA), size: 13),
                        ],
                      ],
                    ),
                    Text(
                      '${_account.rankTitle} • NVL ${_account.level} • ${_account.uid}',
                      style: TextStyle(
                        color: _account.rankColor,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        // New KAZE FIRE logo + Wandel Inc compact badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFFFD166).withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(
                child: Image.asset(
                  'assets/images/kaze_fire_logo.png',
                  width: 18,
                  height: 18,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 5),
              const Text(
                'WANDEL INC',
                style: TextStyle(
                  color: Color(0xFFFFD166),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        // Gold
        _currencyPill(Icons.monetization_on, '${_account.gold}', const Color(0xFFFFD166)),
        const SizedBox(width: 6),
        // Diamonds
        _currencyPill(Icons.diamond, '${_account.diamonds}', const Color(0xFF38BDF8)),
        const SizedBox(width: 6),
        // Multiplayer Server pill
        AnimatedBuilder(
          animation: _mp,
          builder: (_, _) => GestureDetector(
            onTap: _openMultiplayerDialog,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: (_mp.isConnected
                        ? const Color(0xFF065F46)
                        : const Color(0xFF0E1322))
                    .withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _mp.isConnected
                      ? const Color(0xFF34D399)
                      : Colors.white24,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _mp.isConnected ? Icons.wifi : Icons.wifi_tethering,
                    color: _mp.isConnected
                        ? const Color(0xFF34D399)
                        : const Color(0xFFFBBF24),
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _mp.isConnected ? '${_mp.pingMs}ms' : 'SALA',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        // Friends button with red dot for requests
        GestureDetector(
          onTap: _openFriendsDialog,
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E1322).withValues(alpha: 0.86),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF38BDF8)),
                ),
                child: const Icon(Icons.group_add, color: Color(0xFF38BDF8), size: 18),
              ),
              if (_requests.isNotEmpty)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF3B5C),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${_requests.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        // Settings button
        GestureDetector(
          onTap: () => showDialog(
            context: context,
            builder: (_) => SettingsDialog(
              settings: _hudSettings,
              onSave: (s) async {
                await StorageService.saveHudSettings(s);
                setState(() => _hudSettings = s);
                _toast('Ajustes guardados.');
              },
              onOpenHudEditor: _openHudEditor,
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFF0E1322).withValues(alpha: 0.86),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: const Icon(Icons.settings, color: Colors.white, size: 18),
          ),
        ),
      ],
    );
  }

  Widget _currencyPill(IconData icon, String value, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1322).withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      );

  Widget _buildLeftMenu() {
    return SizedBox(
      width: 118,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _menuBtn(Icons.person_search, 'HÉROES', const Color(0xFFFF4D5A), () {
            showDialog(
              context: context,
              builder: (_) => HeroesDialog(
                account: _account,
                equippedHeroId: _equippedHeroId,
                onEquip: (id) async {
                  setState(() {
                    _equippedHeroId = id;
                    _account = _account.copyWith(avatarHeroId: id);
                    _rebuildSquad();
                  });
                  await StorageService.saveLoadout(hero: id);
                  await StorageService.saveAccount(_account);
                },
                onBuy: (h) async {
                  if (_account.gold < h.priceGold) {
                    _toast('Oro insuficiente para ${h.name}.');
                    return;
                  }
                  await _saveAccount(_account.copyWith(
                    gold: _account.gold - h.priceGold,
                    unlockedHeroIds: [..._account.unlockedHeroIds, h.id],
                  ));
                  _toast('¡Desbloqueaste a ${h.name}!');
                },
              ),
            );
          }),
          _menuBtn(Icons.gps_fixed, 'ARMERÍA', const Color(0xFFFFB703), () {
            showDialog(
              context: context,
              builder: (_) => ArmoryDialog(
                account: _account,
                primaryWeaponId: _primaryWeaponId,
                secondaryWeaponId: _secondaryWeaponId,
                onEquipPrimary: (id) async {
                  setState(() {
                    _primaryWeaponId = id;
                    _rebuildSquad();
                  });
                  await StorageService.saveLoadout(primary: id);
                  _toast('Arma 1 equipada: ${GameCatalog.weaponById(id).name}');
                },
                onEquipSecondary: (id) async {
                  setState(() => _secondaryWeaponId = id);
                  await StorageService.saveLoadout(secondary: id);
                  _toast('Arma 2 equipada: ${GameCatalog.weaponById(id).name}');
                },
                onBuy: (w) async {
                  if (_account.gold < w.priceGold) {
                    _toast('Oro insuficiente.');
                    return;
                  }
                  await _saveAccount(_account.copyWith(
                    gold: _account.gold - w.priceGold,
                    unlockedWeaponIds: [..._account.unlockedWeaponIds, w.id],
                  ));
                  _toast('¡${w.name} ${w.skinName} desbloqueada!');
                },
              ),
            );
          }),
          _menuBtn(Icons.pets, 'MASCOTAS', const Color(0xFFA855F7), () {
            showDialog(
              context: context,
              builder: (_) => PetsDialog(
                account: _account,
                equippedPetId: _equippedPetId,
                onEquip: (id) async {
                  setState(() {
                    _equippedPetId = id;
                    _rebuildSquad();
                  });
                  await StorageService.saveLoadout(pet: id);
                },
                onBuy: (p) async {
                  if (_account.diamonds < p.priceDiamonds) {
                    _toast('Diamantes insuficientes.');
                    return;
                  }
                  await _saveAccount(_account.copyWith(
                    diamonds: _account.diamonds - p.priceDiamonds,
                    unlockedPetIds: [..._account.unlockedPetIds, p.id],
                  ));
                  _toast('¡${p.name} desbloqueado!');
                },
              ),
            );
          }),
          _menuBtn(Icons.emoji_emotions, 'EMOTES', const Color(0xFF22C55E), () {
            showDialog(
              context: context,
              builder: (_) => EmotesDialog(
                account: _account,
                equippedEmoteId: _equippedEmoteId,
                onEquip: (id) async {
                  setState(() => _equippedEmoteId = id);
                  await StorageService.saveLoadout(emote: id);
                  _playLobbyEmote(GameCatalog.emoteById(id));
                },
                onPreview: _playLobbyEmote,
                onBuy: (e) async {
                  if (e.priceDiamonds > 0) {
                    if (_account.diamonds < e.priceDiamonds) {
                      _toast('Diamantes insuficientes.');
                      return;
                    }
                    await _saveAccount(_account.copyWith(
                      diamonds: _account.diamonds - e.priceDiamonds,
                      unlockedEmoteIds: [..._account.unlockedEmoteIds, e.id],
                    ));
                  } else if (e.priceGold > 0) {
                    if (_account.gold < e.priceGold) {
                      _toast('Oro insuficiente.');
                      return;
                    }
                    await _saveAccount(_account.copyWith(
                      gold: _account.gold - e.priceGold,
                      unlockedEmoteIds: [..._account.unlockedEmoteIds, e.id],
                    ));
                  }
                  setState(() => _equippedEmoteId = e.id);
                  await StorageService.saveLoadout(emote: e.id);
                  if (mounted) Navigator.pop(context);
                  _playLobbyEmote(e);
                },
              ),
            );
          }),
          _menuBtn(Icons.storefront, 'TIENDA', const Color(0xFFFFD166), () {
            showDialog(
              context: context,
              builder: (_) => ShopDialog(
                account: _account,
                onBuyGoldPack: () async {
                  if (_account.diamonds < 50) {
                    _toast('Necesitas 50 💎.');
                    return;
                  }
                  await _saveAccount(_account.copyWith(
                    diamonds: _account.diamonds - 50,
                    gold: _account.gold + 1000,
                  ));
                  if (mounted) Navigator.pop(context);
                  _toast('+1000 ORO recibido!');
                },
                onBuySora: (id, price) async {
                  if (_account.gold < price) {
                    _toast('Oro insuficiente.');
                    return;
                  }
                  await _saveAccount(_account.copyWith(
                    gold: _account.gold - price,
                    unlockedHeroIds: [..._account.unlockedHeroIds, id],
                  ));
                  if (mounted) Navigator.pop(context);
                  _toast('¡Héroe SORA desbloqueado!');
                },
                onBuyDron: (id, price) async {
                  if (_account.diamonds < price) {
                    _toast('Diamantes insuficientes.');
                    return;
                  }
                  await _saveAccount(_account.copyWith(
                    diamonds: _account.diamonds - price,
                    unlockedPetIds: [..._account.unlockedPetIds, id],
                  ));
                  if (mounted) Navigator.pop(context);
                  _toast('¡DRON VOLT desbloqueado!');
                },
              ),
            );
          }),
          _menuBtn(Icons.casino, 'RULETA', const Color(0xFFFF7AA2), () {
            showDialog(
              context: context,
              builder: (_) => RouletteDialog(
                account: _account,
                onReward: (gDelta, dDelta, label) async {
                  await _saveAccount(_account.copyWith(
                    gold: _account.gold + gDelta,
                    diamonds: _account.diamonds + dDelta,
                  ));
                  _toast('Ruleta Sakura: $label');
                },
              ),
            );
          }),
          _menuBtn(Icons.military_tech, 'MISIONES', const Color(0xFF22C55E), () {
            showDialog(
              context: context,
              builder: (_) => MissionsDialog(
                account: _account,
                onClaim: (m) async {
                  await _saveAccount(_account.copyWith(
                    gold: _account.gold + m.rewardGold,
                    diamonds: _account.diamonds + m.rewardDiamonds,
                    booyahPassXp: _account.booyahPassXp + m.rewardXp,
                    claimedMissionIds: [..._account.claimedMissionIds, m.id],
                  ));
                  if (mounted) Navigator.pop(context);
                  _toast('¡Recompensa reclamada!');
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _menuBtn(IconData icon, String label, Color accent, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1322).withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(10),
          border: Border(left: BorderSide(color: accent, width: 3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: accent, size: 16),
            const SizedBox(width: 7),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 10.5,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterShowcase(HeroProfile hero, PetProfile pet, WeaponDef primary) {
    final equippedEmote = GameCatalog.emoteById(_equippedEmoteId);
    return Stack(
      children: [
        if (_activeEmote != null)
          Positioned(
            top: 12,
            left: 0,
            right: 0,
            child: Center(
              child: TweenAnimationBuilder<double>(
                key: ValueKey('${_activeEmote!.id}-${DateTime.now().second}'),
                tween: Tween(begin: 0.85, end: 1.0),
                duration: const Duration(milliseconds: 350),
                curve: Curves.elasticOut,
                builder: (_, value, child) => Transform.scale(scale: value, child: child),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1322).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: _activeEmote!.color, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: _activeEmote!.color.withValues(alpha: 0.55),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_activeEmote!.emoji, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 8),
                      Text(
                        _activeEmote!.isDance
                            ? '♪ BAILANDO ${_activeEmote!.name.toUpperCase()}!'
                            : _activeEmote!.name.toUpperCase(),
                        style: TextStyle(
                          color: _activeEmote!.color,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        // Hero quote & equipped loadout chip bottom-center
        Positioned(
          left: 16,
          bottom: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hero.name,
                style: TextStyle(
                  color: hero.primaryColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  letterSpacing: 2,
                  shadows: const [Shadow(color: Colors.black, blurRadius: 10)],
                ),
              ),
              Text(
                hero.quote,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  shadows: [Shadow(color: Colors.black, blurRadius: 6)],
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  _loadoutChip(Icons.gps_fixed, primary.name, primary.color),
                  const SizedBox(width: 6),
                  _loadoutChip(Icons.pets, pet.name, pet.primaryColor),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => _playLobbyEmote(equippedEmote),
                    child: _loadoutChip(
                      Icons.emoji_emotions,
                      '${equippedEmote.emoji} ${equippedEmote.name}',
                      equippedEmote.color,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Squad lineup cards on upper-left of center area
        Positioned(
          right: 12,
          bottom: 4,
          child: Row(
            children: [
              ..._squad.map((m) {
                final mh = GameCatalog.heroById(m.heroId);
                return Container(
                  margin: const EdgeInsets.only(left: 5),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1322).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: m.isYou ? const Color(0xFFFFD166) : const Color(0xFF38BDF8),
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundImage: AssetImage(mh.avatarAsset),
                      ),
                      const SizedBox(width: 4),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.name.length > 8 ? m.name.substring(0, 8) : m.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 9,
                            ),
                          ),
                          const Text(
                            'LISTO ✓',
                            style: TextStyle(
                              color: Color(0xFF22C55E),
                              fontSize: 7.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
              if (_squad.length < _maxSquadMembers)
                GestureDetector(
                  onTap: _openFriendsDialog,
                  child: Container(
                    margin: const EdgeInsets.only(left: 5),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white38),
                    ),
                    child: const Icon(Icons.add, color: Color(0xFFFFD166), size: 18),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _loadoutChip(IconData icon, String label, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.withValues(alpha: 0.7)),
        ),
        child: Row(
          children: [
            Icon(icon, color: c, size: 12),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );

  Widget _buildRightPlayColumn(MapDef map) {
    return SizedBox(
      width: 204,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Map Preview Selector Card
          GestureDetector(
            onTap: () => showDialog(
              context: context,
              builder: (_) => MapSelectorDialog(
                selectedMapId: _selectedMapId,
                onSelect: (id) async {
                  setState(() => _selectedMapId = id);
                  await StorageService.saveLoadout(map: id);
                },
              ),
            ),
            child: Container(
              height: 76,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: map.accentGlow, width: 1.8),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(map.previewAsset, fit: BoxFit.cover),
                  Container(color: Colors.black.withValues(alpha: 0.36)),
                  Positioned(
                    left: 8,
                    bottom: 6,
                    right: 8,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                map.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                              const Text(
                                'Toca para cambiar mapa',
                                style: TextStyle(color: Colors.white70, fontSize: 9),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.swap_horiz, color: Color(0xFFFFD166), size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Mode dropdown pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0E1322).withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white24),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<GameModeType>(
                value: _mode,
                isExpanded: true,
                dropdownColor: const Color(0xFF0E1322),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 11.5,
                ),
                items: GameModeType.values
                    .map((m) => DropdownMenuItem(
                          value: m,
                          child: Text(GameCatalog.modeLabel(m)),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _mode = v);
                },
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Solo / Duo / Escuadra toggle
          Row(
            children: SquadSizeMode.values.map((sz) {
              final active = _squadSize == sz;
              final label = sz == SquadSizeMode.solo
                  ? 'SOLO'
                  : sz == SquadSizeMode.duo
                      ? 'DÚO'
                      : 'ESCUADRA';
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() {
                    _squadSize = sz;
                    _rebuildSquad();
                  }),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active
                          ? const Color(0xFFFFD166)
                          : Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: active ? Colors.black : Colors.white70,
                        fontWeight: FontWeight.w900,
                        fontSize: 9.5,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          // Giant glowing PLAY button
          GestureDetector(
            onTap: _startMatchmaking,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF9F1C), Color(0xFFFFD166)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFB703).withValues(alpha: 0.65),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Text(
                _mp.isConnected ? 'INICIAR SALA' : '¡JUGAR!',
                style: const TextStyle(
                  color: Color(0xFF1E1200),
                  fontWeight: FontWeight.w900,
                  fontSize: 19,
                  letterSpacing: 2.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final last = _chat.isNotEmpty ? _chat.last : null;
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0E1322).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                if (last != null)
                  Expanded(
                    flex: 3,
                    child: Text(
                      '[${last.channel}] ${last.sender}: ${last.text}',
                      style: TextStyle(color: last.color, fontSize: 10.5, fontWeight: FontWeight.w700),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _chatCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                    decoration: const InputDecoration(
                      hintText: 'Escribir en chat...',
                      hintStyle: TextStyle(color: Colors.white38, fontSize: 10.5),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onSubmitted: (_) => _sendChat(),
                  ),
                ),
                GestureDetector(
                  onTap: _sendChat,
                  child: const Icon(Icons.send, color: Color(0xFFFFD166), size: 16),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _openHudEditor,
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF0E1322).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: const Row(
              children: [
                Icon(Icons.tune, color: Color(0xFF38BDF8), size: 14),
                SizedBox(width: 5),
                Text(
                  'EDITOR HUD',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 10),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMatchmakingOverlay(MapDef map) {
    return Container(
      color: Colors.black.withValues(alpha: 0.72),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 24),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1322),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFD166), width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Color(0xFFFFD166)),
              const SizedBox(height: 14),
              Text(
                'BUSCANDO PARTIDA • ${map.name}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${GameCatalog.modeLabel(_mode)}  •  00:0$_matchSeconds',
                style: const TextStyle(color: Color(0xFFFFD166), fontSize: 12),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _cancelMatchmaking,
                child: const Text('CANCELAR', style: TextStyle(color: Colors.white70)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openFriendsDialog() {
    showDialog(
      context: context,
      builder: (_) => FriendsPanelDialog(
        account: _account,
        friends: _friends,
        requests: _requests,
        squadUids: _squad.map((e) => e.uid).toSet(),
        onFriendsChanged: (list) async {
          setState(() => _friends = list);
          await StorageService.saveFriends(list);
        },
        onRequestsChanged: (list) async {
          setState(() => _requests = list);
          await StorageService.saveRequests(list);
        },
        onInviteToSquad: _inviteFriendToSquad,
      ),
    );
  }

  void _openMultiplayerDialog() {
    showDialog(
      context: context,
      builder: (_) => MultiplayerRoomDialog(
        mp: _mp,
        account: _account,
        heroId: _equippedHeroId,
        petId: _equippedPetId,
        weaponId: _primaryWeaponId,
      ),
    );
  }

  void _openHudEditor() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HudEditorScreen(
          initialSettings: _hudSettings,
          onSaved: (s) => setState(() => _hudSettings = s),
        ),
      ),
    );
  }
}
