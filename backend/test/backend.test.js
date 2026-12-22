'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { EmailAuthService } = require('../src/auth/emailAuthService');
const { ROLES } = require('../src/config/roles');
const { BuildLicenseService, SlidingWindowRateLimiter } = require('../src/security/buildLicenseService');
const {
  TelemetryService,
  HonorService,
  ClanService,
  MatchMetaService,
  ReportService,
} = require('../src/services/honorAndMetaService');

test('Auth: registro, caducidad 20m, cooldown 60s y desbloqueo de clasificatoria', async () => {
  let clock = 1_700_000_000_000;
  const sentEmails = [];
  const telemetry = new TelemetryService();
  const auth = new EmailAuthService({
    verifyTtlMinutes: 20,
    resendCooldownSeconds: 60,
    emailSender: async (mail) => sentEmails.push(mail),
    telemetry,
    now: () => clock,
  });

  // Rechaza contraseña débil
  const weak = await auth.register({ email: 'pro@wandel.inc', password: '123', displayName: 'Pro' });
  assert.equal(weak.ok, false);
  assert.equal(weak.error, 'WEAK_PASSWORD');

  // Registro válido (intenta inyectar rol admin -> backend fuerza player)
  const reg = await auth.register({
    email: 'Jugador1@Wandel.inc',
    password: 'KazeFire!2026',
    displayName: 'AkiraDO',
    role: ROLES.ADMIN,
  });
  assert.equal(reg.ok, true);
  assert.equal(reg.user.role, ROLES.PLAYER);
  assert.equal(reg.user.emailVerified, false);
  assert.equal(sentEmails.length, 1);

  // Bloqueado en clasificatoria antes de verificar correo
  const preCheck = auth.checkAccess({ userId: reg.user.id, mode: 'battle_royale_ranked' });
  assert.equal(preCheck.allowed, false);
  assert.equal(preCheck.reason, 'EMAIL_NOT_VERIFIED');

  // Cooldown de 60 segundos impide reenvío inmediato
  clock += 20_000;
  const earlyResend = await auth.resendVerificationEmail('jugador1@wandel.inc');
  assert.equal(earlyResend.ok, false);
  assert.equal(earlyResend.error, 'COOLDOWN_ACTIVE');
  assert.equal(earlyResend.retryAfterSeconds, 40);

  // Token viejo caduca tras 21 minutos
  clock += 21 * 60_000;
  const expiredVerify = auth.verifyEmail(reg._devVerificationToken);
  assert.equal(expiredVerify.ok, false);
  assert.equal(expiredVerify.error, 'TOKEN_EXPIRED');

  // Reenvío permitido tras pasar cooldown
  const resend = await auth.resendVerificationEmail('jugador1@wandel.inc');
  assert.equal(resend.ok, true);

  // Verificación válida y un solo uso
  const verified = auth.verifyEmail(resend._devVerificationToken);
  assert.equal(verified.ok, true);
  assert.equal(verified.user.emailVerified, true);

  const reuse = auth.verifyEmail(resend._devVerificationToken);
  assert.equal(reuse.ok, false);
  assert.equal(reuse.error, 'TOKEN_ALREADY_USED');

  // Ahora clasificatoria está desbloqueada
  const postCheck = auth.checkAccess({ userId: reg.user.id, mode: 'battle_royale_ranked' });
  assert.equal(postCheck.allowed, true);

  // Telemetría de embudo refleja 100% conversión
  assert.equal(telemetry.getAuthFunnel().verificationConversionPct, 100);
});

test('Auth: cambio de correo con DOBLE confirmación revoca sesiones anteriores', async () => {
  const auth = new EmailAuthService();
  const reg = await auth.register({
    email: 'old@wandel.inc',
    password: 'StrongPassword#1',
    displayName: 'Kairo',
  });
  auth.verifyEmail(reg._devVerificationToken);

  const login = auth.login({ email: 'old@wandel.inc', password: 'StrongPassword#1' });
  assert.equal(login.ok, true);

  const reqChange = await auth.requestEmailChange({
    userId: reg.user.id,
    currentPassword: 'StrongPassword#1',
    newEmail: 'new@wandel.inc',
  });
  assert.equal(reqChange.ok, true);

  // Solo confirmar correo viejo no completa el cambio
  const half = auth.confirmEmailChange({
    requestId: reqChange.requestId,
    token: reqChange._devOldToken,
    side: 'old',
  });
  assert.equal(half.ok, true);
  assert.equal(half.completed, false);
  assert.equal(half.waitingFor, 'new_email_confirmation');

  // Confirmar correo nuevo completa el cambio y revoca sesiones viejas
  const done = auth.confirmEmailChange({
    requestId: reqChange.requestId,
    token: reqChange._devNewToken,
    side: 'new',
  });
  assert.equal(done.ok, true);
  assert.equal(done.completed, true);
  assert.equal(done.user.email, 'new@wandel.inc');

  const checkOldToken = auth.verifyAccessToken(login.tokens.accessToken);
  assert.equal(checkOldToken.valid, false);
  assert.equal(checkOldToken.error, 'SESSION_REVOKED');
});

test('Auth: invitado puede vincular cuenta Google y RBAC de creador', async () => {
  const auth = new EmailAuthService();
  const guest = auth.createGuestSession({ deviceId: 'dev-android-01' });
  assert.equal(guest.user.emailVerified, false);

  const linked = auth.linkOAuthAccount({
    userId: guest.user.id,
    provider: 'google',
    providerSubject: 'google-sub-999',
    providerEmail: 'creator@wandel.inc',
    emailVerified: true,
  });
  assert.equal(linked.ok, true);
  assert.equal(linked.user.emailVerified, true);
  assert.ok(linked.user.linkedProviders.includes('google'));

  // Jugador normal no puede crear salas especiales
  assert.equal(auth.checkAccess({ userId: guest.user.id, mode: 'custom_special' }).allowed, false);

  // Ascender manualmente a creator (simulando admin)
  auth.users.get(guest.user.id).role = ROLES.CREATOR;
  assert.equal(auth.checkAccess({ userId: guest.user.id, mode: 'custom_special' }).allowed, true);
});

test('BuildLicenseService y RateLimiter validan firma HMAC, semver y límites', () => {
  const license = new BuildLicenseService({
    hmacSecret: 'test-hmac-secret',
    minVersions: { android: '3.0.0', windows: '3.0.0' },
    allowedAndroidCertSha256: new Set(['abcdef123456']),
  });

  const ts = Date.now();
  const sig = license.signBuildChallenge({
    platform: 'android',
    version: '4.0.0+4',
    certSha256: 'abcdef123456',
    nonce: 'n-123',
    timestamp: ts,
  });

  assert.equal(
    license.verifyClientBuild({
      platform: 'android',
      version: '4.0.0+4',
      certSha256: 'abcdef123456',
      nonce: 'n-123',
      timestamp: ts,
      signature: sig,
      nowMs: ts,
    }).valid,
    true
  );

  assert.equal(
    license.verifyClientBuild({
      platform: 'android',
      version: '2.9.0',
      certSha256: 'abcdef123456',
      nonce: 'n-123',
      timestamp: ts,
      signature: sig,
      nowMs: ts,
    }).reason,
    'UPDATE_REQUIRED'
  );

  assert.equal(
    license.verifyClientBuild({
      platform: 'android',
      version: '4.0.0',
      certSha256: 'badcert',
      nonce: 'n-123',
      timestamp: ts,
      signature: sig,
      nowMs: ts,
    }).reason,
    'UNTRUSTED_BINARY_SIGNATURE'
  );

  const limiter = new SlidingWindowRateLimiter({ maxRequests: 2, windowMs: 1000 });
  assert.equal(limiter.check('ip1', 100).allowed, true);
  assert.equal(limiter.check('ip1', 200).allowed, true);
  assert.equal(limiter.check('ip1', 300).allowed, false);
});

test('Honor, Clanes, Medallas, Eventos rotativos y Reportes con match_id', () => {
  const honor = new HonorService();
  const user = { id: 'u1', honorScore: 100 };
  const r1 = honor.applyEvent(user, 'afk_abandon');
  assert.equal(r1.honorScore, 85);
  const r2 = honor.applyEvent(user, 'trolling_sabotage');
  assert.equal(r2.honorScore, 60);
  assert.ok(r2.restrictions.includes('ranked'));

  const clans = new ClanService();
  const clan = clans.createClan({ name: 'Sakura Elite', tag: 'SKR', ownerId: 'u1' });
  const prog = clans.addMissionProgress(clan.id, 'clan_kills_200', 200);
  assert.equal(prog.clanCoins, 500);
  const trn = clans.scheduleTournament({ clanId: clan.id, title: 'Copa Wandel', startsAt: '2026-12-30T20:00:00Z' });
  assert.ok(trn.roomCode.startsWith('TRN-'));

  const medals = MatchMetaService.computeMatchMedals([
    { uid: 'a', damageDealt: 2400, healingDone: 100, headshots: 8, revivesDone: 0 },
    { uid: 'b', damageDealt: 900, healingDone: 650, headshots: 2, revivesDone: 3 },
  ]);
  assert.deepEqual(medals[0].medals, ['top_damage', 'top_headshots']);
  assert.deepEqual(medals[1].medals, ['top_healer', 'squad_savior']);

  const reports = new ReportService();
  const rep = reports.submitReport({
    matchId: 'M-20261222-001',
    reporterId: 'u1',
    reportedId: 'u2',
    category: 'speedhack',
    serverLogs: [{ tick: 420, speed: 980, maxAllowed: 310 }],
  });
  assert.equal(rep.ok, true);
  assert.equal(rep.report.matchId, 'M-20261222-001');
  assert.equal(rep.report.serverLogs.length, 1);
});
