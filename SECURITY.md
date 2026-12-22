# Política de Seguridad — KAZE FIRE (Wandel Inc)

## Versiones Soportadas

| Versión | Estado |
| :--- | :--- |
| `4.x` (arquitectura modular) | Soportada con parches de seguridad |
| `3.0.x` (APK release actual) | Solo parches críticos |
| `< 3.0.0` | Sin soporte |

## Cómo Reportar una Vulnerabilidad

**NO publiques vulnerabilidades de seguridad, exploits de red, bypass de verificación de correo ni cheats activos en Issues públicos de GitHub.**

Envía un reporte privado usando una de estas vías:
1. **GitHub Security Advisories** (pestaña *Security → Report a vulnerability*).
2. **Correo privado**: `security@wandel.inc` (incluir versión, pasos para reproducir, `match_id` si aplica e impacto estimado).

## Tiempos de Respuesta Objetivo

- Confirmación de recepción: **≤ 48 horas**.
- Evaluación inicial y severidad: **≤ 5 días hábiles**.
- Parche para vulnerabilidades críticas (RCE, bypass de Auth, fraude de compras, aim/damage exploit en servidor): **≤ 72 horas** (hotfix).

## Alcance Prioritario

- Bypass de verificación de correo, cooldown de 60s o doble confirmación de cambio de correo.
- Escalación de privilegios RBAC (`player` → `moderator` / `creator` / `admin`).
- Falsificación de sesiones, refresh tokens o licencias de build.
- Manipulación de paquetes WebSocket (teletransporte, cadencia imposible, daño arbitrario, spoof de línea de visión).
- Exposición de secretos en el repositorio o builds.

## Nota sobre Secretos

Las claves de firma Android (`*.jks`, `android/key.properties`), secretos HMAC/JWT, credenciales SMTP/DB y tokens OAuth **nunca** deben almacenarse en GitHub. Se inyectan exclusivamente en tiempo de ejecución vía **GitHub Actions Secrets** y variables de entorno del servidor.
