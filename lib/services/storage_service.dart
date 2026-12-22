import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_models.dart';

class StorageService {
  static const _kAccount = 'kf_account_v3';
  static const _kFriends = 'kf_friends_v3';
  static const _kRequests = 'kf_requests_v3';
  static const _kHero = 'kf_equipped_hero_v3';
  static const _kPet = 'kf_equipped_pet_v3';
  static const _kPrimary = 'kf_primary_weapon_v3';
  static const _kSecondary = 'kf_secondary_weapon_v3';
  static const _kEmote = 'kf_equipped_emote_v4';
  static const _kMap = 'kf_selected_map_v3';
  static const _kHud = 'kf_hud_settings_v3';
  static const _kServerUrl = 'kf_mp_server_url_v3';
  static const _kGoogleClientId = 'kf_google_client_id_v3';
  static const _kLastSpin = 'kf_last_free_spin_v3';

  static Future<UserAccount?> loadAccount() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAccount);
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserAccount.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveAccount(UserAccount account) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccount, jsonEncode(account.toJson()));
  }

  static Future<void> clearAccount() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccount);
  }

  static Future<List<FriendEntry>> loadFriends() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kFriends);
    if (raw == null) return List<FriendEntry>.from(GameCatalog.defaultFriends);
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => FriendEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return List<FriendEntry>.from(GameCatalog.defaultFriends);
    }
  }

  static Future<void> saveFriends(List<FriendEntry> friends) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kFriends,
      jsonEncode(friends.map((e) => e.toJson()).toList()),
    );
  }

  static Future<List<FriendRequest>> loadRequests() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kRequests);
    if (raw == null) {
      return List<FriendRequest>.from(GameCatalog.defaultRequests);
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => FriendRequest.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return List<FriendRequest>.from(GameCatalog.defaultRequests);
    }
  }

  static Future<void> saveRequests(List<FriendRequest> requests) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kRequests,
      jsonEncode(requests.map((e) => e.toJson()).toList()),
    );
  }

  static Future<Map<String, String>> loadLoadout() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'hero': prefs.getString(_kHero) ?? 'kairo',
      'pet': prefs.getString(_kPet) ?? 'kitsune',
      'primary': prefs.getString(_kPrimary) ?? 'm4a1_dragon',
      'secondary': prefs.getString(_kSecondary) ?? 'mp40_sakura',
      'emote': prefs.getString(_kEmote) ?? 'rocky',
      'map': prefs.getString(_kMap) ?? 'isla_sakura',
    };
  }

  static Future<void> saveLoadout({
    String? hero,
    String? pet,
    String? primary,
    String? secondary,
    String? emote,
    String? map,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (hero != null) await prefs.setString(_kHero, hero);
    if (pet != null) await prefs.setString(_kPet, pet);
    if (primary != null) await prefs.setString(_kPrimary, primary);
    if (secondary != null) await prefs.setString(_kSecondary, secondary);
    if (emote != null) await prefs.setString(_kEmote, emote);
    if (map != null) await prefs.setString(_kMap, map);
  }

  static Future<HudSettings> loadHudSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kHud);
    if (raw == null) return HudSettings.defaults();
    try {
      return HudSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return HudSettings.defaults();
    }
  }

  static Future<void> saveHudSettings(HudSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kHud, jsonEncode(settings.toJson()));
  }

  static Future<String> loadServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kServerUrl) ?? '';
  }

  static Future<void> saveServerUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kServerUrl, url.trim());
  }

  static Future<String> loadGoogleClientId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kGoogleClientId) ?? '';
  }

  static Future<void> saveGoogleClientId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kGoogleClientId, id.trim());
  }

  static Future<bool> canFreeSpinToday() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString(_kLastSpin);
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return last != today;
  }

  static Future<void> markFreeSpinUsed() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    await prefs.setString(_kLastSpin, today);
  }
}
