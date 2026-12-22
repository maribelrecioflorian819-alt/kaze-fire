# KAZE FIRE v3.0.0 — Anime Battle Royale (by Wandel Inc)

Juego estilo **Free Fire anime** compilado en **Flutter 3.50** para Android (pantalla horizontal completa) con **código fuente completo incluido**.

## Descarga directa del APK (v3.0.0)
[**⬇️ Descargar KAZE_FIRE_v3_release.apk (65 MB)**](https://github.com/maribelrecioflorian819-alt/kaze-fire/raw/main/KAZE_FIRE_v3_release.apk)

- **Versión:** `3.0.0` (`versionCode 3`)
- **Compatibilidad:** Android 7.0+ (`minSdk 24`, `targetSdk 35`)
- **Firma:** Certificado de release `CN=Wandel Inc, OU=KazeFire Studio, O=Wandel Inc, L=Santo Domingo, C=DO` (**apksigner verificado**)
- **APK SHA-256:** `30ff728cad885d20acc0be32ca5648535950d7e6363ce5e3d280d2c18087df46`
- **Certificado SHA-1 (para Google OAuth):** `D6:D1:43:A6:55:8B:4C:9A:F1:69:41:F8:2E:09:4A:A5:5F:AC:4A:15`
- **Versión anterior:** [`KAZE_FIRE_v2_release.apk`](https://github.com/maribelrecioflorian819-alt/kaze-fire/raw/main/KAZE_FIRE_v2_release.apk) (conservada)

## Novedades de v3.0.0 (Wandel Inc)
- **Pantalla de carga Wandel Inc:** Splash cinematográfico animado con emblema Wandel, energía carmesí/dorada, pétalos de sakura y barra de carga por etapas.
- **Google OAuth + Cuentas persistentes:** Integración real con `google_sign_in` v7 (`AuthService`), cuenta Wandel Inc y modo Invitado, con guardado automático (`shared_preferences`).
- **Personajes 100% VISIBLES en partida:** Motor `HeroSpriteRenderer` que dibuja cuerpo, cabello, capa, botas animadas, **casco/chaleco/mochila** que cambian por nivel, **arma en mano** apuntando con fogonazo, **mascota siguiéndote**, paracaídas, barra de HP/escudo y nombre arriba de cada jugador, aliado y enemigo.
- **Nunca apareces sin nada:** Al caer en cada partida ya traes equipados **Arma 1 y Arma 2** (M4A1 Dragón + MP40 Sakura o las que elijas en Armería), **Casco Nvl 1**, **Chaleco Nvl 1**, **Mochila Nvl 2**, **2 Botiquines**, **3 Paredes de Hielo** (+2 con *Kitsune Fuego*) y **100 EP** (con regeneración automática EP → HP).
- **Sistema de Amigos y Agregar Usuarios:** Tu propio ID `KF-XXXXXX` copiable, búsqueda y alta de nuevos jugadores por nombre o ID, solicitudes entrantes (aceptar/rechazar), estado en línea/en partida e **invitación directa a escuadra**.
- **Multijugador Real (WebSocket + Salas):** Cliente `MultiplayerService` y servidor incluido en [`server/server.js`](server/server.js) con códigos de sala, sincronización de posición/disparos/paredes de hielo/chat en vivo y ping en ms. Funciona también en modo **Escuadra Local** al instante sin servidor.
- **3 Mapas Mejorados:**
  1. **Isla Sakura** (Torii, Dojo Kaze, Bahía Turquesa, pétalos)
  2. **Distrito Neon** (Azoteas cyberpunk, puentes led, chispas de neón)
  3. **Cumbre Glacial** (Fortaleza helada, río cristal, nieve)
  Con caminos, puentes, río animado, edificios con colisiones, arbustos de sigilo, cajas destructibles, **Airdrop Nvl 4** y minimapa radar en tiempo real.
- **4 Héroes jugables:** **Kairo**, **Yuki**, **Akira** y el nuevo **Sora** (Shinobi Esmeralda).
- **Armería (6 armas), Mascotas (3), Tienda Sakura, Ruleta Sakura diaria, Pase Booyah/Misiones, Editor de HUD táctil** y pantalla de resultados **`¡BOOYAH!`**.

## Configurar Google OAuth (opcional, para login Google en vivo)
1. En [Google Cloud Console](https://console.cloud.google.com/apis/credentials), crea un **OAuth 2.0 Client ID (Android)**:
   - **Package name:** `com.kazefire.kaze_fire`
   - **SHA-1:** `D6:D1:43:A6:55:8B:4C:9A:F1:69:41:F8:2E:09:4A:A5:5F:AC:4A:15`
2. Opcionalmente crea un **Web Client ID** y pégalo dentro de la app en **Configurar Google Client ID / Servidor**.

## Ejecutar el servidor multijugador WebSocket
```bash
cd server
npm install
npm start
```
Luego dentro del juego toca **SALA** (barra superior), escribe la URL (ej. `ws://TU_IP:8080` o `wss://tu-dominio.com`), genera o escribe el código de sala y toca **CONECTAR / CREAR SALA**.

## Cómo instalar en Android
1. **Desinstala v2.0.0 primero** si la tienes instalada (la firma cambió a *Wandel Inc*).
2. Descarga y abre `KAZE_FIRE_v3_release.apk`.
3. Permite **Instalar apps desconocidas** para tu navegador o gestor de archivos.
4. Si aparece aviso de **Play Protect**, toca **Más detalles → Instalar de todas formas**.

## Compilar desde código fuente
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
*(Sin `android/key.properties`, el build usa firma debug automáticamente para pruebas locales.)*
