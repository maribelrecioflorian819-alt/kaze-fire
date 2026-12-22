import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class RemotePlayerState {
  final String uid;
  final String name;
  final String heroId;
  final String petId;
  final String weaponId;
  double x;
  double y;
  double angle;
  double hp;
  double shield;
  bool alive;
  bool isParachuting;
  int helmetLvl;
  int vestLvl;
  int kills;
  DateTime lastSeen;

  RemotePlayerState({
    required this.uid,
    required this.name,
    required this.heroId,
    required this.petId,
    required this.weaponId,
    this.x = 1200,
    this.y = 1200,
    this.angle = 0,
    this.hp = 200,
    this.shield = 100,
    this.alive = true,
    this.isParachuting = false,
    this.helmetLvl = 1,
    this.vestLvl = 1,
    this.kills = 0,
    DateTime? lastSeen,
  }) : lastSeen = lastSeen ?? DateTime.now();
}

/// Real-time WebSocket Multiplayer service for KAZE FIRE v3.0.0 (Wandel Inc).
/// Connects to any compatible `server/server.js` relay URL.
/// When no remote server is configured/reachable, gracefully operates in Local/Squad simulation mode.
class MultiplayerService extends ChangeNotifier {
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _pingTimer;

  bool isConnected = false;
  bool isConnecting = false;
  String serverUrl = '';
  String roomCode = '';
  String lastError = '';
  int pingMs = 0;
  DateTime? _lastPingSent;

  final Map<String, RemotePlayerState> remotePlayers = {};
  final StreamController<Map<String, dynamic>> _eventCtrl =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get events => _eventCtrl.stream;

  String generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Future<bool> connect({
    required String url,
    required String uid,
    required String name,
    required String heroId,
    required String petId,
    required String weaponId,
    String? joinRoomCode,
  }) async {
    await disconnect();
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      lastError = 'Ingresa una URL WebSocket (ej: wss://tu-servidor.com/ws)';
      notifyListeners();
      return false;
    }

    isConnecting = true;
    lastError = '';
    serverUrl = trimmed;
    roomCode = (joinRoomCode != null && joinRoomCode.trim().isNotEmpty)
        ? joinRoomCode.trim().toUpperCase()
        : generateRoomCode();
    notifyListeners();

    try {
      final uri = Uri.parse(trimmed);
      _channel = WebSocketChannel.connect(uri);
      await _channel!.ready.timeout(const Duration(seconds: 6));

      isConnected = true;
      isConnecting = false;

      _sub = _channel!.stream.listen(
        _onMessage,
        onError: (e) {
          lastError = 'Error de conexión: $e';
          _cleanup();
        },
        onDone: () {
          _cleanup();
        },
      );

      send({
        'type': 'join_room',
        'room': roomCode,
        'uid': uid,
        'name': name,
        'heroId': heroId,
        'petId': petId,
        'weaponId': weaponId,
      });

      _pingTimer = Timer.periodic(const Duration(seconds: 4), (_) {
        _lastPingSent = DateTime.now();
        send({'type': 'ping', 'ts': _lastPingSent!.millisecondsSinceEpoch});
      });

      notifyListeners();
      return true;
    } catch (e) {
      isConnecting = false;
      isConnected = false;
      lastError = 'No se pudo conectar al servidor ($e). Modo Sala Local activo.';
      notifyListeners();
      return false;
    }
  }

  void _onMessage(dynamic raw) {
    try {
      final data = jsonDecode(raw as String) as Map<String, dynamic>;
      final type = data['type'] as String? ?? '';

      if (type == 'pong' && _lastPingSent != null) {
        pingMs = DateTime.now().difference(_lastPingSent!).inMilliseconds;
        notifyListeners();
        return;
      }

      if (type == 'room_state') {
        final players = data['players'] as List<dynamic>? ?? [];
        remotePlayers.clear();
        for (final p in players) {
          final m = p as Map<String, dynamic>;
          final uid = m['uid'] as String? ?? '';
          if (uid.isEmpty) continue;
          remotePlayers[uid] = RemotePlayerState(
            uid: uid,
            name: m['name'] as String? ?? 'Jugador',
            heroId: m['heroId'] as String? ?? 'kairo',
            petId: m['petId'] as String? ?? 'kitsune',
            weaponId: m['weaponId'] as String? ?? 'm4a1_dragon',
          );
        }
        notifyListeners();
      } else if (type == 'player_update') {
        final uid = data['uid'] as String? ?? '';
        if (uid.isNotEmpty) {
          final rp = remotePlayers.putIfAbsent(
            uid,
            () => RemotePlayerState(
              uid: uid,
              name: data['name'] as String? ?? 'Jugador',
              heroId: data['heroId'] as String? ?? 'kairo',
              petId: data['petId'] as String? ?? 'kitsune',
              weaponId: data['weaponId'] as String? ?? 'm4a1_dragon',
            ),
          );
          rp.x = (data['x'] as num?)?.toDouble() ?? rp.x;
          rp.y = (data['y'] as num?)?.toDouble() ?? rp.y;
          rp.angle = (data['angle'] as num?)?.toDouble() ?? rp.angle;
          rp.hp = (data['hp'] as num?)?.toDouble() ?? rp.hp;
          rp.shield = (data['shield'] as num?)?.toDouble() ?? rp.shield;
          rp.alive = data['alive'] as bool? ?? rp.alive;
          rp.isParachuting = data['isParachuting'] as bool? ?? false;
          rp.helmetLvl = data['helmetLvl'] as int? ?? rp.helmetLvl;
          rp.vestLvl = data['vestLvl'] as int? ?? rp.vestLvl;
          rp.kills = data['kills'] as int? ?? rp.kills;
          rp.lastSeen = DateTime.now();
        }
      } else if (type == 'player_left') {
        remotePlayers.remove(data['uid'] as String? ?? '');
        notifyListeners();
      }

      _eventCtrl.add(data);
    } catch (_) {}
  }

  void send(Map<String, dynamic> payload) {
    if (!isConnected || _channel == null) return;
    try {
      payload['room'] ??= roomCode;
      _channel!.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void sendChat(String sender, String text) {
    send({
      'type': 'chat',
      'sender': sender,
      'text': text,
    });
  }

  void sendStartMatch(String mapId, String mode) {
    send({
      'type': 'start_match',
      'mapId': mapId,
      'mode': mode,
    });
  }

  void _cleanup() {
    _pingTimer?.cancel();
    _pingTimer = null;
    _sub?.cancel();
    _sub = null;
    _channel = null;
    isConnected = false;
    isConnecting = false;
    notifyListeners();
  }

  Future<void> disconnect() async {
    try {
      await _channel?.sink.close();
    } catch (_) {}
    remotePlayers.clear();
    _cleanup();
  }

  @override
  void dispose() {
    disconnect();
    _eventCtrl.close();
    super.dispose();
  }
}
