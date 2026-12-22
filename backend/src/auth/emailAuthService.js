'use strict';

const crypto = require('node:crypto');
const { ROLES, hasPermission, canAccessMode } = require('../config/roles');

const EMAIL_REGEX = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/;

/**
 * Servicio completo de Autenticación, Verificación por Correo, Sesiones y
 * Vinculación de Cuentas para KAZE FIRE v4.0.0.
 *
 * Incluye:
 * - Validación de formato de correo y fortaleza de contraseña.
 * - Hashing seguro con `crypto.scryptSync` + salt único + comparación timing-safe.
 * - Enlace de verificación con caducidad configurable (15-30 min, defecto 20 min).
 * - Cooldown de reenvío estricto de 60 segundos.
 * - Cambio de correo con DOBLE confirmación (correo viejo + correo nuevo).
 * - Recuperación de contraseña con token de un solo uso (15 min).
 * - Tokens de sesión de corta duración (access token HMAC) + refresh token rotativo.
 * - Cierre de sesión en otros dispositivos.
 * - Vinculación Google / Apple / Invitado con migración a correo verificado.
 */
class EmailAuthService {
  constructor({
    accessSecret = process.env.JWT_ACCESS_SECRET || 'dev-only-access-secret-change-in-prod',
    verifyTtlMinutes = 20,
    resendCooldownSeconds = 60,
    resetTtlMinutes = 15,
    accessTtlSeconds = 15 * 60,
    refreshTtlDays = 30,
    emailSender = async () => {}, // Inyectar transporte SMTP/Resend/SES en producción
    telemetry = null,
    now = () => Date.now(),
  } = {}) {
    if (verifyTtlMinutes < 15 || verifyTtlMinutes > 30) {
      throw new Error('verifyTtlMinutes debe estar entre 15 y 30 minutos.');
    }
    this.accessSecret = accessSecret;
    this.verifyTtlMs = verifyTtlMinutes * 60_000;
    this.resendCooldownMs = resendCooldownSeconds * 1000;
    this.resetTtlMs = resetTtlMinutes * 60_000;
    this.accessTtlMs = accessTtlSeconds * 1000;
    this.refreshTtlMs = refreshTtlDays * 86_400_000;
    this.emailSender = emailSender;
    this.telemetry = telemetry;
    this.now = now;

    // Repositorios en memoria (sustituibles por PostgreSQL usando backend/db/schema.sql)
    this.users = new Map(); // id -> user
    this.usersByEmail = new Map(); // normalizedEmail -> id
    this.identities = new Map(); // `${provider}:${subject}` -> userId
    this.emailTokens = new Map(); // tokenHash -> record
    this.lastVerificationSentAt = new Map(); // userId -> timestamp
    this.emailChangeRequests = new Map(); // id -> request
    this.sessions = new Map(); // sessionId -> session
  }

  static hashToken(rawToken) {
    return crypto.createHash('sha256').update(String(rawToken)).digest('hex');
  }

  static normalizeEmail(email) {
    return String(email || '').trim().toLowerCase();
  }

  static validateEmail(email) {
    return EMAIL_REGEX.test(EmailAuthService.normalizeEmail(email));
  }

  static validatePasswordStrength(password) {
    const p = String(password || '');
    const issues = [];
    if (p.length < 10) issues.push('mínimo 10 caracteres');
    if (!/[A-Z]/.test(p)) issues.push('una mayúscula');
    if (!/[a-z]/.test(p)) issues.push('una minúscula');
    if (!/[0-9]/.test(p)) issues.push('un número');
    if (!/[^A-Za-z0-9]/.test(p)) issues.push('un símbolo');
    return { valid: issues.length === 0, issues };
  }

  static hashPassword(password) {
    const salt = crypto.randomBytes(16).toString('hex');
    const derived = crypto.scryptSync(String(password), salt, 64).toString('hex');
    return `scrypt$${salt}$${derived}`;
  }

  static verifyPassword(password, storedHash) {
    if (!storedHash || !storedHash.startsWith('scrypt$')) return false;
    const [, salt, hashHex] = storedHash.split('$');
    const derived = crypto.scryptSync(String(password), salt, 64);
    const stored = Buffer.from(hashHex, 'hex');
    return stored.length === derived.length && crypto.timingSafeEqual(stored, derived);
  }

  static generatePlayerUid(seed) {
    const digest = crypto.createHash('sha256').update(`wandel_kf:${seed}`).digest();
    const num = ((digest[0] << 16) | (digest[1] << 8) | digest[2]) % 900000 + 100000;
    return `KF-${num}`;
  }

  _track(eventName, userId, metrics = {}) {
    if (this.telemetry) {
      this.telemetry.record(eventName, { userId, ...metrics });
    }
  }

  _issueOpaqueEmailToken({ userId, purpose, targetEmail, ttlMs }) {
    const rawToken = crypto.randomBytes(32).toString('base64url');
    const tokenHash = EmailAuthService.hashToken(rawToken);
    this.emailTokens.set(tokenHash, {
      userId,
      purpose,
      targetEmail,
      tokenHash,
      expiresAt: this.now() + ttlMs,
      usedAt: null,
      createdAt: this.now(),
    });
    return rawToken;
  }

  _consumeOpaqueEmailToken(rawToken, expectedPurpose) {
    const tokenHash = EmailAuthService.hashToken(rawToken);
    const record = this.emailTokens.get(tokenHash);
    if (!record) return { ok: false, error: 'INVALID_TOKEN' };
    if (record.purpose !== expectedPurpose) return { ok: false, error: 'WRONG_TOKEN_PURPOSE' };
    if (record.usedAt) return { ok: false, error: 'TOKEN_ALREADY_USED' };
    if (this.now() > record.expiresAt) return { ok: false, error: 'TOKEN_EXPIRED' };
    record.usedAt = this.now();
    return { ok: true, record };
  }

  _signAccessToken({ userId, sessionId, role, emailVerified }) {
    const header = Buffer.from(JSON.stringify({ alg: 'HS256', typ: 'JWT' })).toString('base64url');
    const nowSec = Math.floor(this.now() / 1000);
    const payload = Buffer.from(
      JSON.stringify({
        sub: userId,
        sid: sessionId,
        role,
        ev: Boolean(emailVerified),
        iat: nowSec,
        exp: nowSec + Math.floor(this.accessTtlMs / 1000),
      })
    ).toString('base64url');
    const sig = crypto
      .createHmac('sha256', this.accessSecret)
      .update(`${header}.${payload}`)
      .digest('base64url');
    return `${header}.${payload}.${sig}`;
  }

  verifyAccessToken(token) {
    const parts = String(token || '').split('.');
    if (parts.length !== 3) return { valid: false, error: 'MALFORMED_TOKEN' };
    const [header, payload, sig] = parts;
    const expected = crypto
      .createHmac('sha256', this.accessSecret)
      .update(`${header}.${payload}`)
      .digest('base64url');
    const a = Buffer.from(sig);
    const b = Buffer.from(expected);
    if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
      return { valid: false, error: 'INVALID_SIGNATURE' };
    }
    const data = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
    if (Math.floor(this.now() / 1000) >= data.exp) {
      return { valid: false, error: 'TOKEN_EXPIRED' };
    }
    const session = this.sessions.get(data.sid);
    if (!session || session.revokedAt) {
      return { valid: false, error: 'SESSION_REVOKED' };
    }
    session.lastSeenAt = this.now();
    return { valid: true, claims: data, session };
  }

  _createSession(user, { deviceId = 'unknown', deviceName = 'Mobile', platform = 'android' } = {}) {
    const sessionId = crypto.randomUUID();
    const rawRefresh = crypto.randomBytes(32).toString('base64url');
    const session = {
      id: sessionId,
      userId: user.id,
      refreshTokenHash: EmailAuthService.hashToken(rawRefresh),
      deviceId,
      deviceName,
      platform,
      revokedAt: null,
      expiresAt: this.now() + this.refreshTtlMs,
      lastSeenAt: this.now(),
      createdAt: this.now(),
    };
    this.sessions.set(sessionId, session);
    const accessToken = this._signAccessToken({
      userId: user.id,
      sessionId,
      role: user.role,
      emailVerified: Boolean(user.emailVerifiedAt),
    });
    return {
      sessionId,
      accessToken,
      refreshToken: rawRefresh,
      expiresInSeconds: Math.floor(this.accessTtlMs / 1000),
    };
  }

  /**
   * Registro por correo y contraseña + envío automático del enlace de verificación.
   */
  async register({ email, password, displayName, role = ROLES.PLAYER }) {
    const cleanEmail = EmailAuthService.normalizeEmail(email);
    if (!EmailAuthService.validateEmail(cleanEmail)) {
      return { ok: false, error: 'INVALID_EMAIL', message: 'Formato de correo inválido.' };
    }
    const strength = EmailAuthService.validatePasswordStrength(password);
    if (!strength.valid) {
      return {
        ok: false,
        error: 'WEAK_PASSWORD',
        message: `La contraseña requiere: ${strength.issues.join(', ')}.`,
      };
    }
    if (this.usersByEmail.has(cleanEmail)) {
      return { ok: false, error: 'EMAIL_EXISTS', message: 'El correo ya está registrado.' };
    }

    // Seguridad: el registro público nunca puede auto-asignar admin/moderator/creator
    const safeRole = Object.values(ROLES).includes(role) && role === ROLES.PLAYER ? role : ROLES.PLAYER;
    const id = crypto.randomUUID();
    const user = {
      id,
      playerUid: EmailAuthService.generatePlayerUid(`${cleanEmail}:${id}`),
      displayName: String(displayName || cleanEmail.split('@')[0]).toUpperCase().slice(0, 24),
      email: cleanEmail,
      passwordHash: EmailAuthService.hashPassword(password),
      role: safeRole,
      emailVerifiedAt: null,
      honorScore: 100,
      linkedProviders: ['email'],
      createdAt: this.now(),
    };

    this.users.set(id, user);
    this.usersByEmail.set(cleanEmail, id);
    this.identities.set(`email:${cleanEmail}`, id);

    const verifyToken = this._issueOpaqueEmailToken({
      userId: id,
      purpose: 'verify_email',
      targetEmail: cleanEmail,
      ttlMs: this.verifyTtlMs,
    });
    this.lastVerificationSentAt.set(id, this.now());

    await this.emailSender({
      to: cleanEmail,
      template: 'verify_email',
      token: verifyToken,
      expiresInMinutes: Math.round(this.verifyTtlMs / 60_000),
    });

    this._track('auth_register', id, { provider: 'email' });
    return {
      ok: true,
      user: this.sanitizeUser(user),
      verificationRequired: true,
      // En producción NO se devuelve verifyToken por HTTP; se expone aquí solo para tests/dev
      _devVerificationToken: process.env.NODE_ENV === 'production' ? undefined : verifyToken,
    };
  }

  /**
   * Reenvío de correo de verificación respetando el cooldown estricto de 60 segundos.
   */
  async resendVerificationEmail(email) {
    const cleanEmail = EmailAuthService.normalizeEmail(email);
    const userId = this.usersByEmail.get(cleanEmail);
    if (!userId) return { ok: false, error: 'USER_NOT_FOUND' };
    const user = this.users.get(userId);
    if (user.emailVerifiedAt) return { ok: false, error: 'ALREADY_VERIFIED' };

    const lastSent = this.lastVerificationSentAt.get(userId) || 0;
    const elapsed = this.now() - lastSent;
    if (elapsed < this.resendCooldownMs) {
      const retryAfterSeconds = Math.ceil((this.resendCooldownMs - elapsed) / 1000);
      return {
        ok: false,
        error: 'COOLDOWN_ACTIVE',
        retryAfterSeconds,
        message: `Espera ${retryAfterSeconds}s antes de reenviar el enlace.`,
      };
    }

    const verifyToken = this._issueOpaqueEmailToken({
      userId,
      purpose: 'verify_email',
      targetEmail: cleanEmail,
      ttlMs: this.verifyTtlMs,
    });
    this.lastVerificationSentAt.set(userId, this.now());

    await this.emailSender({
      to: cleanEmail,
      template: 'verify_email',
      token: verifyToken,
      expiresInMinutes: Math.round(this.verifyTtlMs / 60_000),
    });

    return {
      ok: true,
      cooldownSeconds: Math.round(this.resendCooldownMs / 1000),
      _devVerificationToken: process.env.NODE_ENV === 'production' ? undefined : verifyToken,
    };
  }

  verifyEmail(rawToken) {
    const result = this._consumeOpaqueEmailToken(rawToken, 'verify_email');
    if (!result.ok) return result;
    const user = this.users.get(result.record.userId);
    if (!user) return { ok: false, error: 'USER_NOT_FOUND' };
    user.emailVerifiedAt = this.now();
    this._track('email_verified', user.id);
    return { ok: true, user: this.sanitizeUser(user) };
  }

  login({ email, password, device = {} }) {
    const cleanEmail = EmailAuthService.normalizeEmail(email);
    const userId = this.usersByEmail.get(cleanEmail);
    if (!userId) return { ok: false, error: 'INVALID_CREDENTIALS' };
    const user = this.users.get(userId);
    if (!EmailAuthService.verifyPassword(password, user.passwordHash)) {
      return { ok: false, error: 'INVALID_CREDENTIALS' };
    }
    const tokens = this._createSession(user, device);
    this._track('auth_login', user.id, { emailVerified: Boolean(user.emailVerifiedAt) });
    return {
      ok: true,
      user: this.sanitizeUser(user),
      tokens,
      rankedUnlocked: Boolean(user.emailVerifiedAt),
      shopUnlocked: Boolean(user.emailVerifiedAt),
    };
  }

  /**
   * Inicia cambio de correo con DOBLE confirmación (token al correo actual + token al nuevo).
   */
  async requestEmailChange({ userId, currentPassword, newEmail }) {
    const user = this.users.get(userId);
    if (!user) return { ok: false, error: 'USER_NOT_FOUND' };
    if (!EmailAuthService.verifyPassword(currentPassword, user.passwordHash)) {
      return { ok: false, error: 'INVALID_PASSWORD' };
    }
    const cleanNew = EmailAuthService.normalizeEmail(newEmail);
    if (!EmailAuthService.validateEmail(cleanNew)) {
      return { ok: false, error: 'INVALID_EMAIL' };
    }
    if (cleanNew === user.email || this.usersByEmail.has(cleanNew)) {
      return { ok: false, error: 'EMAIL_UNAVAILABLE' };
    }

    const requestId = crypto.randomUUID();
    const oldToken = this._issueOpaqueEmailToken({
      userId,
      purpose: 'change_email_old',
      targetEmail: user.email,
      ttlMs: this.verifyTtlMs,
    });
    const newToken = this._issueOpaqueEmailToken({
      userId,
      purpose: 'change_email_new',
      targetEmail: cleanNew,
      ttlMs: this.verifyTtlMs,
    });

    this.emailChangeRequests.set(requestId, {
      id: requestId,
      userId,
      oldEmail: user.email,
      newEmail: cleanNew,
      oldConfirmedAt: null,
      newConfirmedAt: null,
      expiresAt: this.now() + this.verifyTtlMs,
      completedAt: null,
    });

    await this.emailSender({ to: user.email, template: 'confirm_change_old', token: oldToken, requestId });
    await this.emailSender({ to: cleanNew, template: 'confirm_change_new', token: newToken, requestId });

    return {
      ok: true,
      requestId,
      _devOldToken: process.env.NODE_ENV === 'production' ? undefined : oldToken,
      _devNewToken: process.env.NODE_ENV === 'production' ? undefined : newToken,
    };
  }

  confirmEmailChange({ requestId, token, side }) {
    const req = this.emailChangeRequests.get(requestId);
    if (!req || req.completedAt) return { ok: false, error: 'REQUEST_NOT_FOUND' };
    if (this.now() > req.expiresAt) return { ok: false, error: 'REQUEST_EXPIRED' };

    const expectedPurpose = side === 'old' ? 'change_email_old' : 'change_email_new';
    const consumed = this._consumeOpaqueEmailToken(token, expectedPurpose);
    if (!consumed.ok) return consumed;
    if (consumed.record.userId !== req.userId) return { ok: false, error: 'USER_MISMATCH' };

    if (side === 'old') req.oldConfirmedAt = this.now();
    if (side === 'new') req.newConfirmedAt = this.now();

    // Solo aplica el cambio cuando AMBOS correos confirmaron
    if (req.oldConfirmedAt && req.newConfirmedAt) {
      const user = this.users.get(req.userId);
      this.usersByEmail.delete(req.oldEmail);
      user.email = req.newEmail;
      user.emailVerifiedAt = this.now();
      this.usersByEmail.set(req.newEmail, user.id);
      req.completedAt = this.now();
      this.revokeOtherSessions(user.id, null); // Invalidar sesiones anteriores por seguridad
      return { ok: true, completed: true, user: this.sanitizeUser(user) };
    }

    return {
      ok: true,
      completed: false,
      waitingFor: req.oldConfirmedAt ? 'new_email_confirmation' : 'old_email_confirmation',
    };
  }

  async requestPasswordReset(email) {
    const cleanEmail = EmailAuthService.normalizeEmail(email);
    const userId = this.usersByEmail.get(cleanEmail);
    // Respuesta genérica para evitar enumeración de correos
    if (!userId) return { ok: true };
    const token = this._issueOpaqueEmailToken({
      userId,
      purpose: 'reset_password',
      targetEmail: cleanEmail,
      ttlMs: this.resetTtlMs,
    });
    await this.emailSender({ to: cleanEmail, template: 'reset_password', token });
    return {
      ok: true,
      _devResetToken: process.env.NODE_ENV === 'production' ? undefined : token,
    };
  }

  resetPassword({ token, newPassword }) {
    const strength = EmailAuthService.validatePasswordStrength(newPassword);
    if (!strength.valid) return { ok: false, error: 'WEAK_PASSWORD', issues: strength.issues };
    const consumed = this._consumeOpaqueEmailToken(token, 'reset_password');
    if (!consumed.ok) return consumed;
    const user = this.users.get(consumed.record.userId);
    user.passwordHash = EmailAuthService.hashPassword(newPassword);
    this.revokeOtherSessions(user.id, null);
    return { ok: true };
  }

  /**
   * Creación de Invitado y posterior migración/vinculación a Google, Apple o Email verificado.
   */
  createGuestSession({ deviceId }) {
    const id = crypto.randomUUID();
    const user = {
      id,
      playerUid: EmailAuthService.generatePlayerUid(`guest:${deviceId}:${id}`),
      displayName: `INVITADO_${id.slice(0, 4).toUpperCase()}`,
      email: null,
      passwordHash: null,
      role: ROLES.PLAYER,
      emailVerifiedAt: null,
      honorScore: 100,
      linkedProviders: ['guest'],
      createdAt: this.now(),
    };
    this.users.set(id, user);
    this.identities.set(`guest:${deviceId}`, id);
    return { ok: true, user: this.sanitizeUser(user), tokens: this._createSession(user, { deviceId }) };
  }

  linkOAuthAccount({ userId, provider, providerSubject, providerEmail, emailVerified = true }) {
    if (!['google', 'apple'].includes(provider)) {
      return { ok: false, error: 'INVALID_PROVIDER' };
    }
    const user = this.users.get(userId);
    if (!user) return { ok: false, error: 'USER_NOT_FOUND' };
    const identityKey = `${provider}:${providerSubject}`;
    if (this.identities.has(identityKey) && this.identities.get(identityKey) !== userId) {
      return { ok: false, error: 'IDENTITY_ALREADY_LINKED' };
    }
    this.identities.set(identityKey, userId);
    if (!user.linkedProviders.includes(provider)) {
      user.linkedProviders.push(provider);
    }
    const cleanEmail = EmailAuthService.normalizeEmail(providerEmail);
    if (!user.email && cleanEmail && !this.usersByEmail.has(cleanEmail)) {
      user.email = cleanEmail;
      this.usersByEmail.set(cleanEmail, userId);
      if (emailVerified) user.emailVerifiedAt = this.now();
    }
    return { ok: true, user: this.sanitizeUser(user) };
  }

  revokeOtherSessions(userId, keepSessionId) {
    let revoked = 0;
    for (const session of this.sessions.values()) {
      if (session.userId === userId && session.id !== keepSessionId && !session.revokedAt) {
        session.revokedAt = this.now();
        revoked += 1;
      }
    }
    return { ok: true, revoked };
  }

  checkAccess({ userId, permission, mode }) {
    const user = this.users.get(userId);
    if (!user) return { allowed: false, reason: 'USER_NOT_FOUND' };
    if (permission && !hasPermission(user.role, permission)) {
      return { allowed: false, reason: 'ROLE_FORBIDDEN' };
    }
    if (mode) {
      return canAccessMode({ user, honorScore: user.honorScore, mode });
    }
    return { allowed: true };
  }

  setRoleByAdmin({ actorId, targetUserId, newRole }) {
    const actor = this.users.get(actorId);
    if (!actor || actor.role !== ROLES.ADMIN) {
      return { ok: false, error: 'ADMIN_REQUIRED' };
    }
    if (!Object.values(ROLES).includes(newRole)) {
      return { ok: false, error: 'INVALID_ROLE' };
    }
    const target = this.users.get(targetUserId);
    if (!target) return { ok: false, error: 'USER_NOT_FOUND' };
    target.role = newRole;
    return { ok: true, user: this.sanitizeUser(target) };
  }

  sanitizeUser(user) {
    return {
      id: user.id,
      playerUid: user.playerUid,
      displayName: user.displayName,
      email: user.email,
      role: user.role,
      emailVerified: Boolean(user.emailVerifiedAt),
      honorScore: user.honorScore,
      linkedProviders: [...user.linkedProviders],
    };
  }
}

module.exports = { EmailAuthService };
