import 'package:material_ui/material_ui.dart';
import '../models/game_models.dart';
import '../services/storage_service.dart';

class HudEditorScreen extends StatefulWidget {
  final HudSettings initialSettings;
  final ValueChanged<HudSettings> onSaved;

  const HudEditorScreen({
    super.key,
    required this.initialSettings,
    required this.onSaved,
  });

  @override
  State<HudEditorScreen> createState() => _HudEditorScreenState();
}

class _HudEditorScreenState extends State<HudEditorScreen> {
  late Map<String, HudButtonLayout> _buttons;
  String _selected = 'fire';

  static const _meta = {
    'fire': ('DISPARO', Icons.gps_fixed, Color(0xFFFF4D5A)),
    'ice': ('PARED', Icons.shield, Color(0xFF38BDF8)),
    'med': ('CURA', Icons.medical_services, Color(0xFF22C55E)),
    'reload': ('RECARGA', Icons.refresh, Color(0xFFFFB703)),
    'dash': ('DASH', Icons.flash_on, Color(0xFFA855F7)),
    'crouch': ('AGACHAR', Icons.accessibility_new, Color(0xFF94A3B8)),
  };

  @override
  void initState() {
    super.initState();
    _buttons = Map.from(widget.initialSettings.buttons);
  }

  @override
  Widget build(BuildContext context) {
    final activeLayout = _buttons[_selected]!;
    return Scaffold(
      backgroundColor: const Color(0xFF0E1726),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          return Stack(
            children: [
              // Grid preview background
              CustomPaint(
                size: Size(w, h),
                painter: _EditorGridPainter(),
              ),
              // Draggable HUD buttons
              ..._buttons.entries.map((entry) {
                final key = entry.key;
                final layout = entry.value;
                final m = _meta[key]!;
                final sel = key == _selected;
                return Positioned(
                  left: layout.xFrac * w - layout.size / 2,
                  top: layout.yFrac * h - layout.size / 2,
                  child: GestureDetector(
                    onTap: () => setState(() => _selected = key),
                    onPanUpdate: (d) {
                      setState(() {
                        _selected = key;
                        _buttons[key] = layout.copyWith(
                          xFrac: layout.xFrac + d.delta.dx / w,
                          yFrac: layout.yFrac + d.delta.dy / h,
                        );
                      });
                    },
                    child: Opacity(
                      opacity: layout.opacity,
                      child: Container(
                        width: layout.size,
                        height: layout.size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: m.$3.withValues(alpha: 0.32),
                          border: Border.all(
                            color: sel ? const Color(0xFFFFD166) : m.$3,
                            width: sel ? 3 : 2,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(m.$2, color: Colors.white, size: layout.size * 0.36),
                            Text(
                              m.$1,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: (layout.size * 0.14).clamp(7, 11),
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
              // Top toolbar
              Positioned(
                top: 12,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.touch_app, color: Color(0xFFFFD166)),
                      const SizedBox(width: 8),
                      Text(
                        'EDITOR HUD: ${_meta[_selected]!.$1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Text('Tamaño', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      SizedBox(
                        width: 110,
                        child: Slider(
                          value: activeLayout.size,
                          min: 40,
                          max: 110,
                          activeColor: const Color(0xFFFFD166),
                          onChanged: (v) => setState(
                            () => _buttons[_selected] = activeLayout.copyWith(size: v),
                          ),
                        ),
                      ),
                      const Text('Opacidad', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      SizedBox(
                        width: 100,
                        child: Slider(
                          value: activeLayout.opacity,
                          min: 0.35,
                          max: 1.0,
                          activeColor: const Color(0xFF38BDF8),
                          onChanged: (v) => setState(
                            () => _buttons[_selected] = activeLayout.copyWith(opacity: v),
                          ),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () =>
                            setState(() => _buttons = HudSettings.defaults().buttons),
                        child: const Text('RESET', style: TextStyle(color: Colors.white70)),
                      ),
                      const SizedBox(width: 6),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF22C55E),
                          foregroundColor: Colors.black,
                        ),
                        onPressed: () async {
                          final updated =
                              widget.initialSettings.copyWith(buttons: _buttons);
                          await StorageService.saveHudSettings(updated);
                          widget.onSaved(updated);
                          if (context.mounted) Navigator.pop(context);
                        },
                        child: const Text('GUARDAR', style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                ),
              ),
              // Virtual joystick reference marker on bottom left
              Positioned(
                left: 38,
                bottom: 34,
                child: IgnorePointer(
                  child: Container(
                    width: 108,
                    height: 108,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                      border: Border.all(color: Colors.white24, width: 2),
                    ),
                    child: const Center(
                      child: Text(
                        'JOYSTICK',
                        style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EditorGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 48) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += 48) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
