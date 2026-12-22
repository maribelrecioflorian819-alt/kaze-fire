## Descripción del Cambio
<!-- Resume qué cambia y por qué. Vincula el Issue: Fixes #123 -->

## Tipo de Cambio
- [ ] `feat`: Nueva funcionalidad
- [ ] `fix`: Corrección de bug
- [ ] `security`: Mejora de seguridad / Auth / Anti-cheat
- [ ] `perf`: Optimización móvil / red
- [ ] `docs`: Documentación / gobernanza / CI

## Checklist de Calidad y Seguridad
- [ ] No se incluyen secretos (`.env`, `*.jks`, `key.properties`, tokens SMTP/OAuth/JWT).
- [ ] Rama base correcta (`develop` para cambios normales, `main` solo desde `develop` o `hotfix/*`).
- [ ] `flutter analyze` y `flutter test` en verde (si toca cliente).
- [ ] `cd backend && npm test` en verde (si toca Auth/API).
- [ ] `cd server && npm test` en verde (si toca simulación/red).
- [ ] Actualizado changelog/docs si cambia contrato de API o protocolo WebSocket.
