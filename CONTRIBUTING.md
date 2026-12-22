# Guía de Contribución — KAZE FIRE (Wandel Inc)

¡Gracias por tu interés en contribuir a **KAZE FIRE**! Este proyecto utiliza un modelo **Source-Available** (ver [LICENSE](LICENSE)) con protección de marca y activos originales de Wandel Inc.

## Flujo de Ramas (Git Flow simplificado)

- `main`: **Producción**. Rama protegida. Solo acepta merges desde `develop` o `hotfix/*` con PR aprobado, CI en verde y firma de release verificada.
- `develop`: **Integración / Pruebas (Staging)**. Rama protegida. Todos los PRs de nuevas características deben apuntar aquí.
- `feat/<nombre>`: Nuevas mecánicas o módulos (ej. `feat/vending-machines`).
- `fix/<nombre>`: Correcciones de bugs (ej. `fix/vehicle-sync-jitter`).
- `hotfix/<nombre>`: Arreglos urgentes en producción.
- `security/<nombre>`: Parches de seguridad (coordinar primero según [SECURITY.md](SECURITY.md)).

## Requisitos antes de abrir un Pull Request

1. **No expongas secretos**: nunca subas `.env`, `key.properties`, `*.jks`, `*.keystore`, claves SMTP, secretos JWT ni tokens OAuth.
2. **Convención de commits (Conventional Commits)**:
   - `feat(auth): agregar cooldown de 60s al reenvío de verificación`
   - `fix(combat): validar línea de visión en servidor`
   - `perf(mobile): añadir preset ahorro de batería`
   - `docs(arch): actualizar diagrama de matchmaking`
3. **Pruebas y análisis estático**:
   - Cliente Flutter:
     ```bash
     flutter pub get
     flutter analyze
     flutter test
     ```
   - Backend y Servidor autoritativo:
     ```bash
     cd backend && npm test
     cd ../server && npm test
     ```
4. **Identidad 100% original**: no subas modelos, sprites, sonidos ni marcas de terceros protegidos por copyright.

## Configuración de Branch Protection recomendada en GitHub

Para `main` y `develop`:
- Require a pull request before merging (mín. 1 revisión en `develop`, 2 revisiones en `main`).
- Require status checks to pass before merging (`flutter-ci`, `backend-ci`, `server-ci`, `secret-scan`).
- Require branches to be up to date before merging.
- Include administrators (`enforce_admins: true` en `main`).
- Block force pushes and deletions.
- Require signed commits (recomendado para releases).

## Estructura de Releases (Android / Windows / Servidor)

Consulta [docs/GITHUB_GOVERNANCE.md](docs/GITHUB_GOVERNANCE.md) para el formato estándar de artefactos (`APK`, `AAB`, `Windows .zip`, imagen Docker de servidor y `SHA256SUMS.txt`).
