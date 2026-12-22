# Gobernanza, Branches y Releases en GitHub — KAZE FIRE

## 1. Estrategia de Ramas Protegidas

| Rama | Propósito | Reglas de Protección Recomendadas |
| :--- | :--- | :--- |
| `main` | **Producción** (releases públicos) | PR obligatorio, 2 aprobaciones, CI verde (`secret-scan`, `backend-ci`, `server-ci`, `flutter-ci`), sin force-push, `enforce_admins`, commits firmados |
| `develop` | **Pruebas / Staging** | PR obligatorio, 1 aprobación, CI verde, sin force-push |
| `feat/*`, `fix/*`, `perf/*` | Desarrollo diario | Ramas cortas creadas desde `develop` |
| `hotfix/*` | Corrección urgente | Se mezcla a `main` y se hace back-merge a `develop` |

## 2. Estructura de GitHub Releases

Cada tag semántico `vX.Y.Z` dispara `.github/workflows/release.yml`, generando:

```text
Release KAZE FIRE v4.0.0
├── app-arm64-v8a-release.apk      # Android directo (64-bit)
├── app-armeabi-v7a-release.apk    # Android gama baja (32-bit)
├── app-release.aab                # Google Play Store Bundle
├── kaze-fire-windows-v4.0.0.zip   # Cliente Windows (cuando se habilite job desktop)
├── kaze-fire-server-v4.0.0.tar.gz # Servidor WebSocket + Backend Auth
└── SHA256SUMS.txt                 # Checksums verificables de todos los binarios
```

Además, el workflow extrae automáticamente los commits desde el tag anterior y publica las **notas de parche (changelog)** para que los jugadores vean qué cambió en cada actualización.

## 3. Plantillas de Issues y Pull Requests

- [`.github/ISSUE_TEMPLATE/bug_report.yml`](../.github/ISSUE_TEMPLATE/bug_report.yml): Reportes de bugs con `match_id` y preset gráfico.
- [`.github/ISSUE_TEMPLATE/cheat_report.yml`](../.github/ISSUE_TEMPLATE/cheat_report.yml): Reportes anti-cheat con `KF-XXXXXX` y `match_id` obligatorio.
- [`.github/ISSUE_TEMPLATE/feature_request.yml`](../.github/ISSUE_TEMPLATE/feature_request.yml): Propuestas de features.
- [`.github/PULL_REQUEST_TEMPLATE.md`](../.github/PULL_REQUEST_TEMPLATE.md): Checklist de pruebas y seguridad.

## 4. Recomendación de Licencia

Se eligió una **Licencia Source-Available Propietaria** (`LICENSE`) en lugar de MIT/Apache-2.0 porque:
- **MIT / Apache-2.0** permitiría que cualquiera tome el juego, cambie dos colores y lo publique comercialmente en Play Store compitiendo contra Wandel Inc.
- **Source-Available (KAZE FIRE v1.0)** mantiene el código visible para estudio, portafolio y contribuciones comunitarias, mientras **protege el uso comercial, la distribución pública de clones y la marca registrada** de Wandel Inc.
- Si en el futuro decides hacerlo 100% open source (solo código, manteniendo la marca aparte), puedes migrar módulos de utilidad (ej. librería de networking) a **Apache-2.0**.
