# Arquitectura Técnica de Producción — KAZE FIRE v4.0.0 (Wandel Inc)

## 1. Visión General

Este repositorio combina un cliente real funcional (**Flutter + Dart**) con un **backend modular Node.js + PostgreSQL** y un **servidor de juego autoritativo WebSocket**, diseñado con contratos HTTP/WS desacoplados para poder escalar o portar el cliente 3D a **Unity 6**, **Unreal Engine 5** o **Godot 4** sin reescribir la lógica de negocio, Auth ni Anti-Cheat.

| Capa | Implementación actual en el repo | Equivalente si se migra a 3D nativo |
| :--- | :--- | :--- |
| Cliente | Flutter 3.x (`lib/`) | Unity 6 / Unreal Engine 5 / Godot 4 |
| Transporte tiempo real | WebSocket (`server/server.js`) | Photon Fusion / Netcode for GameObjects / Mirror |
| Auth y correo | `backend/src/auth/emailAuthService.js` + SMTP | Supabase Auth / Firebase Auth / PlayFab |
| Base de datos | PostgreSQL 15+ (`backend/db/schema.sql`) | PostgreSQL / Supabase DB |
| Build & Gobernanza | GitHub Actions (`ci.yml`, `release.yml`) | Mismo pipeline (añadiendo build Unity/UE/Godot) |

## 2. Diagrama de Flujo de Autenticación y Acceso a Matchmaking

```mermaid
flowchart TD
    A["Cliente: Registro (Email + Password)"] --> B["Validar formato y fortaleza (10+ chars, A-Z, a-z, 0-9, símbolo)"]
    B -->|"Válido"| C["scrypt hash + crear usuario (role=player, verified=false)"]
    C --> D["Generar token opaco (SHA-256 en DB, TTL 20 min)"]
    D --> E["Enviar enlace por SMTP (cooldown reenvío: 60s)"]
    E --> F{"¿Usuario hace clic antes de 20 min?"}
    F -->|"No (expirado)"| G["Solicitar reenvío (si pasaron >= 60s)"]
    G --> D
    F -->|"Sí"| H["Marcar email_verified_at = NOW() (uso único)"]
    H --> I["Login: emitir Access JWT (15m) + Refresh Token rotativo"]
    I --> J["Verificar integridad de build (HMAC + versión mín. + cert SHA-256)"]
    J -->|"OK"| K{"¿Modo solicitado?"}
    K -->|"Clasificatoria / Torneo / Tienda"| L{"¿Email verificado Y Honor >= 80?"}
    L -->|"Sí"| M["Entrar a Matchmaking + servidor autoritativo"]
    L -->|"No"| N["Bloquear acceso y mostrar motivo"]
    K -->|"Casual / Entrenamiento"| O{"¿Honor >= 60 o Entrenamiento?"}
    O -->|"Sí"| M
    O -->|"No"| N
    K -->|"Sala especial con código"| P{"¿Rol creator o admin?"}
    P -->|"Sí"| M
    P -->|"No"| N
```

## 3. Flujo de Cambio de Correo con Doble Confirmación

1. El usuario autenticado solicita el cambio (`POST /v1/auth/change-email/request`) enviando su contraseña actual y el nuevo correo.
2. El servidor emite **dos tokens opacos independientes**:
   - `change_email_old` → enviado al correo **actual**.
   - `change_email_new` → enviado al correo **nuevo**.
3. El correo **NO** se actualiza hasta que **ambos** enlaces hayan sido confirmados dentro del plazo de caducidad (20 min).
4. Al completarse ambos pasos, el servidor revoca todas las sesiones anteriores (`revokeOtherSessions`) para mitigar robos de cuenta.

## 4. Separación entre Licencia Legal (`LICENSE`) y Verificación Técnica de Builds

Es un error frecuente mezclar la licencia legal con la seguridad del juego. En KAZE FIRE están estrictamente separados:

- **Capa Legal (`LICENSE` en GitHub)**: Define los derechos de propiedad intelectual de **Wandel Inc**. Al usar una licencia **Source-Available** (no comercial / marca protegida), terceros pueden estudiar o contribuir al código, pero no comercializarlo ni publicar clones usando la marca *KAZE FIRE* o *Wandel Inc*.
- **Capa Técnica (`backend/src/security/buildLicenseService.js`)**:
  - Valida en tiempo de ejecución que la versión del cliente sea ≥ `MIN_ALLOWED_APP_VERSION`.
  - Verifica el **SHA-256 del certificado de firma del APK/AAB** (nunca guardado en el repo como clave privada).
  - Realiza reto-respuesta **HMAC-SHA256** usando `BUILD_HMAC_SECRET` (variable de entorno exclusiva del servidor).
  - **Cero secretos en GitHub**: los keystores `.jks`, `android/key.properties`, `.env`, claves SMTP y secretos JWT viven solo en GitHub Secrets / Vault / hosting del servidor.

## 5. Arquitectura de Red, Anti-Cheat y Telemetría

- **Servidor autoritativo**: `server/engine/` valida movimiento, cadencia, munición, daño real (casco/chaleco + rareza) y línea de visión (intersección rayo vs AABB).
- **Predicción y reconciliación**: cada input de vehículo/movimiento lleva un `seq`; el servidor devuelve `lastAckSeq` o `movement_correction`.
- **Lag compensation**: `CombatValidator` guarda snapshots de los últimos `1.2s` y rebobina hasta un máximo acotado de `250ms`.
- **Reconexión automática**: `ReconnectionManager` emite un token con ventana de gracia de `90s` para volver a la partida sin perder el squad.
- **Anti-cheat + Reportes**: cada sala conserva un buffer de eventos sospechosos (`SPEEDHACK_SUSPECT`, `TELEPORT_SUSPECT`, `RAPID_FIRE_SUSPECT`, `LOS_BLOCKED_SHOT`) que se adjuntan automáticamente al reporte junto con el `match_id`.
- **Telemetría**: métricas de FPS, ping, packet loss, tasa de abandono y embudo `auth_register -> email_verified -> auth_login`.
