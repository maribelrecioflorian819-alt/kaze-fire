import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/game_models.dart';

class MapBuilding {
  final Rect rect;
  final Color roofColor;
  final String? label;
  final bool isTorii;
  final bool isTower;
  const MapBuilding({
    required this.rect,
    required this.roofColor,
    this.label,
    this.isTorii = false,
    this.isTower = false,
  });
}

class MapTree {
  final Offset pos;
  final double radius;
  final bool isBush; // stealth cover!
  final Color color;
  const MapTree({
    required this.pos,
    required this.radius,
    this.isBush = false,
    required this.color,
  });
}

class MapCrate {
  final String id;
  final Offset pos;
  double hp;
  bool broken;
  MapCrate({
    required this.id,
    required this.pos,
    this.hp = 60,
    this.broken = false,
  });
}

class MapLootItem {
  final String id;
  final Offset pos;
  final String kind; // weapon | med | ice | vest | helmet | bag | airdrop
  final int level;
  final String? weaponId;
  bool picked;

  MapLootItem({
    required this.id,
    required this.pos,
    required this.kind,
    this.level = 1,
    this.weaponId,
    this.picked = false,
  });
}

class GeneratedMapData {
  final MapDef def;
  final List<Rect> roads;
  final List<Rect> riverSegments;
  final List<Rect> bridges;
  final List<MapBuilding> buildings;
  final List<MapTree> trees;
  final List<MapCrate> crates;
  final List<MapLootItem> loot;
  final List<(Offset, String)> poiLabels;

  GeneratedMapData({
    required this.def,
    required this.roads,
    required this.riverSegments,
    required this.bridges,
    required this.buildings,
    required this.trees,
    required this.crates,
    required this.loot,
    required this.poiLabels,
  });
}

class MapGenerator {
  static GeneratedMapData generate(MapDef def) {
    final seed = def.id.hashCode ^ 2026;
    final rng = Random(seed);
    final s = def.worldSize;

    // Main cross highway + ring roads
    final roads = <Rect>[
      Rect.fromLTWH(0, s * 0.46, s, 96),
      Rect.fromLTWH(s * 0.46, 0, 96, s),
      Rect.fromLTWH(s * 0.18, s * 0.18, s * 0.64, 52),
      Rect.fromLTWH(s * 0.18, s * 0.78, s * 0.64, 52),
      Rect.fromLTWH(s * 0.18, s * 0.18, 52, s * 0.64),
      Rect.fromLTWH(s * 0.78, s * 0.18, 52, s * 0.64),
    ];

    // Scenic river dividing eastern or diagonal section
    final riverSegments = <Rect>[
      Rect.fromLTWH(s * 0.63, 0, 118, s * 0.44),
      Rect.fromLTWH(s * 0.63, s * 0.56, 118, s * 0.44),
      Rect.fromLTWH(s * 0.63, s * 0.42, 118, s * 0.16),
    ];

    // 3 Bridges across river
    final bridges = <Rect>[
      Rect.fromLTWH(s * 0.60, s * 0.20 - 12, 190, 74),
      Rect.fromLTWH(s * 0.60, s * 0.45, 190, 112),
      Rect.fromLTWH(s * 0.60, s * 0.77, 190, 74),
    ];

    // Named POIs & tactical buildings around them
    final poiCenters = [
      Offset(s * 0.50, s * 0.50),
      Offset(s * 0.28, s * 0.27),
      Offset(s * 0.84, s * 0.28),
      Offset(s * 0.27, s * 0.74),
      Offset(s * 0.84, s * 0.75),
    ];

    final poiLabels = <(Offset, String)>[];
    final buildings = <MapBuilding>[];

    for (var i = 0; i < poiCenters.length; i++) {
      final c = poiCenters[i];
      final label = i < def.pois.length ? def.pois[i] : 'ZONA $i';
      poiLabels.add((c, label));

      if (i == 0) {
        // Central landmark cluster (Dojo / Plaza / Fortaleza)
        buildings.add(MapBuilding(
          rect: Rect.fromCenter(center: c + const Offset(-130, -110), width: 130, height: 84),
          roofColor: def.buildingRoofA,
          label: label,
        ));
        buildings.add(MapBuilding(
          rect: Rect.fromCenter(center: c + const Offset(130, -115), width: 110, height: 78),
          roofColor: def.buildingRoofB,
          isTorii: def.id == 'isla_sakura',
        ));
        buildings.add(MapBuilding(
          rect: Rect.fromCenter(center: c + const Offset(-125, 115), width: 120, height: 80),
          roofColor: def.buildingRoofB,
        ));
        buildings.add(MapBuilding(
          rect: Rect.fromCenter(center: c + const Offset(125, 115), width: 100, height: 76),
          roofColor: def.buildingRoofA,
          isTower: true,
        ));
      } else {
        buildings.add(MapBuilding(
          rect: Rect.fromCenter(center: c + const Offset(-88, -68), width: 116, height: 72),
          roofColor: def.buildingRoofA,
        ));
        buildings.add(MapBuilding(
          rect: Rect.fromCenter(center: c + const Offset(82, 65), width: 106, height: 76),
          roofColor: def.buildingRoofB,
        ));
        buildings.add(MapBuilding(
          rect: Rect.fromCenter(center: c + const Offset(75, -80), width: 64, height: 64),
          roofColor: def.buildingRoofA,
          isTower: true,
        ));
      }
    }

    // Extra mid-map cover walls
    for (var i = 0; i < 14; i++) {
      final px = 180 + rng.nextDouble() * (s - 360);
      final py = 180 + rng.nextDouble() * (s - 360);
      final rect = Rect.fromCenter(
        center: Offset(px, py),
        width: 58 + rng.nextDouble() * 44,
        height: 44 + rng.nextDouble() * 34,
      );
      if (buildings.any((b) => b.rect.inflate(48).overlaps(rect))) continue;
      if (riverSegments.any((r) => r.inflate(20).overlaps(rect))) continue;
      if (roads.any((r) => r.inflate(10).overlaps(rect))) continue;
      buildings.add(MapBuilding(
        rect: rect,
        roofColor: i.isEven ? def.buildingRoofA : def.buildingRoofB,
      ));
    }

    // Decorative trees (sakura/neon/pine) + stealth bushes
    final trees = <MapTree>[];
    final treeColors = def.id == 'isla_sakura'
        ? [const Color(0xFFFFA5C3), const Color(0xFFFF7AA2), const Color(0xFF4D8B55)]
        : def.id == 'distrito_neon'
            ? [const Color(0xFF00E5FF), const Color(0xFFD946EF), const Color(0xFF3B82F6)]
            : [const Color(0xFF5A8A7B), const Color(0xFF7FAFC4), const Color(0xFF3E6B62)];

    for (var i = 0; i < 72; i++) {
      final pos = Offset(110 + rng.nextDouble() * (s - 220), 110 + rng.nextDouble() * (s - 220));
      if (buildings.any((b) => b.rect.inflate(28).contains(pos))) continue;
      if (riverSegments.any((r) => r.inflate(16).contains(pos))) continue;
      if (roads.any((r) => r.contains(pos))) continue;
      final isBush = i % 3 == 0;
      trees.add(MapTree(
        pos: pos,
        radius: isBush ? 22 + rng.nextDouble() * 8 : 26 + rng.nextDouble() * 14,
        isBush: isBush,
        color: isBush
            ? (def.id == 'cumbre_glacial'
                ? const Color(0xFF6B9BB5)
                : const Color(0xFF2D6A4F))
            : treeColors[rng.nextInt(treeColors.length)],
      ));
    }

    // Destructible crates
    final crates = <MapCrate>[];
    for (var i = 0; i < 22; i++) {
      final pos = Offset(200 + rng.nextDouble() * (s - 400), 200 + rng.nextDouble() * (s - 400));
      if (buildings.any((b) => b.rect.inflate(18).contains(pos))) continue;
      if (riverSegments.any((r) => r.contains(pos))) continue;
      crates.add(MapCrate(id: 'c$i', pos: pos));
    }

    // Rich ground loot (upgrade weapons, armor Nvl 2-4, medkits, ice walls)
    final loot = <MapLootItem>[];
    final lootKinds = ['med', 'ice', 'vest', 'helmet', 'bag', 'weapon'];
    for (var i = 0; i < 42; i++) {
      final pos = Offset(180 + rng.nextDouble() * (s - 360), 180 + rng.nextDouble() * (s - 360));
      if (buildings.any((b) => b.rect.inflate(14).contains(pos))) continue;
      if (riverSegments.any((r) => r.contains(pos))) continue;
      final kind = lootKinds[i % lootKinds.length];
      final wId = kind == 'weapon'
          ? GameCatalog.weapons[rng.nextInt(GameCatalog.weapons.length)].id
          : null;
      loot.add(MapLootItem(
        id: 'l$i',
        pos: pos,
        kind: kind,
        level: 2 + rng.nextInt(3), // Lv 2..4 upgrades
        weaponId: wId,
      ));
    }

    return GeneratedMapData(
      def: def,
      roads: roads,
      riverSegments: riverSegments,
      bridges: bridges,
      buildings: buildings,
      trees: trees,
      crates: crates,
      loot: loot,
      poiLabels: poiLabels,
    );
  }
}
