import 'package:shared_preferences/shared_preferences.dart';
import '../models/production_models.dart';

/// Persistencia local de presets gráficos (Suave, Estándar, Ultra, FPS Altos y Ahorro de batería).
class GraphicsSettingsService {
  static const String _kPresetKey = 'kf_graphics_preset_v4';

  static Future<GraphicsProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kPresetKey);
    final preset = GraphicsPreset.values.firstWhere(
      (p) => p.name == raw,
      orElse: () => GraphicsPreset.standard,
    );
    return GraphicsProfile.presets[preset]!;
  }

  static Future<void> savePreset(GraphicsPreset preset) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPresetKey, preset.name);
  }
}
