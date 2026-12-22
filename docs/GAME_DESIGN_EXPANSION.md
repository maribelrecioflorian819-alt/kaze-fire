# Plan de Expansión de Juego — KAZE FIRE v4.0.0

## 1. Mapa y Entorno
- **Isla principal con biomas**: Ciudad (Plaza Neon), Selva (Bosque Sakura), Desierto (Cañón Dorado) y Base Militar (Fortaleza Kaze).
- **Ciclo día/noche y clima dinámico**: despejado, niebla, lluvia y tormenta eléctrica (escalado según preset gráfico).
- **Movilidad vertical y POIs**: tirolesas, trampolines/portales de fase y zonas de botín de alto nivel con cajas blindadas que requieren llave.

## 2. Vehículos y Movilidad en Red (`server/engine/vehicleController.js`)
- **Todoterreno (SUV)**: 4 asientos, 600 HP, terrestre.
- **Moto**: 2 asientos, máxima velocidad terrestre (680 u/s).
- **Lancha**: 4 asientos, acuática.
- **Helicóptero / Dron**: 4 asientos, aéreo con mayor consumo de combustible.
- Combustible finito, daño por colisión y reconciliación por número de secuencia (`seq`).

## 3. Combate Avanzado y Economía Táctica
- **Retroceso por patrón** y multiplicadores por **rareza (Nvl 1–4)**.
- **Utilidades**: granadas de humo, cegadoras, fragmentación, minas de proximidad, escudos desplegables y paredes de hielo.
- **Estaciones y tarjetas de revivir**: comprables en **máquinas expendedoras** usando monedas del mapa o recompensas por contratos (cazar objetivo / defender zona).
- **Eventos dinámicos (`DynamicEventDirector`)**:
  - Zona roja de bombardeo.
  - Airdrops con radar visible en el minimapa.
  - Cajas blindadas que requieren llave (`vault_key`).
  - Drones/helicópteros de escaneo que revelan enemigos.
- **Comunicación rápida sin micrófono**:
  - Pings 3D y en minimapa: `enemy`, `weapon`, `vehicle`, `danger`, `need_medkit`, `regroup`.
  - Rueda de comandos rápidos de voz/texto.
- **Modo espectador, cámara libre y replay**: disponible para torneos y cuentas con rol `creator` o `admin`.

## 4. Metajuego, Retención y Comunidad
- **Sistema de Honor (0–100)**: abandono (`-15`), trolling (`-25`), partida limpia (`+2`). Honor `< 80` bloquea Clasificatoria; `< 60` limita a Entrenamiento/Duelo rápido.
- **Clanes completos**: misiones semanales, tienda exclusiva, emblemas editables, sala de entrenamiento propia (`CLN-XXXX`) y torneos internos (`TRN-XXXX`).
- **Medallas de fin de partida**: `top_damage` (Más daño), `top_healer` (Más curación), `top_headshots` (Más headshots), `squad_savior` (Salvador del squad).
- **Modos y eventos de temporada rotativos**:
  - Battle Royale (Solo/Dúo/Squad), Duelo de Escuadras 4v4, Zona de Guerra/Respawn, Entrenamiento con campo de tiro.
  - Rotación de fin de semana: *Solo Francotiradores*, *Baja Gravedad*, *Zombis/Supervivencia*.

## 5. Optimización Móvil y Bots Inteligentes
- **Presets gráficos (`lib/models/production_models.dart`)**: *Suave*, *Estándar*, *Ultra*, *FPS Altos* y *Ahorro de batería*.
- **Técnicas de motor recomendadas**: Object Pooling para balas/partículas/botín, LODs por distancia, Occlusion Culling en ciudad y World Streaming por cuadrantes (chunks 300×300m).
- **HUD táctil editable** con sincronización en `player_profiles.hud_layout_json`.
- **Bots inteligentes (`SmartBotFactory`)**: rellenan lobbies con pocos jugadores y escalan puntería según el nivel del usuario (`beginner` / `intermediate` / `tactical`).
