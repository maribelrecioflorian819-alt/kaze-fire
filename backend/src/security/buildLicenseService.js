'use strict';

const crypto = require('node:crypto');

/**
 * Gestor de licencia de ejecución (runtime build integrity) y Rate Limiter.
 *
 * IMPORTANTE (Separación legal vs técnica):
 * - El archivo LICENSE en GitHub define derechos LEGALES sobre el código y la marca.
 * - Este módulo verifica la INTEGRIDAD TÉCNICA del cliente (versión mínima, hash
 *   de certificado de firma APK/EXE y tokens HMAC firmados con secretos que SOLO
 *   existen en el servidor, nunca en GitHub).
 */
class SlidingWindowRateLimiter {
  constructor({ maxRequests = 60, windowMs = 60_000 } = {}) {
    this.maxRequests = maxRequests;
    this.windowMs = windowMs;
    this.hits = new Map();
  }

  check(key, nowMs = Date.now()) {
    const windowStart = nowMs - this.windowMs;
    const list = (this.hits.get(key) || []).filter((t) => t > windowStart);
    if (list.length >= this.maxRequests) {
      this.hits.set(key, list);
      const retryAfterMs = list[0] + this.windowMs - nowMs;
      return { allowed: false, remaining: 0, retryAfterMs: Math.max(0, retryAfterMs) };
    }
    list.push(nowMs);
    this.hits.set(key, list);
    return { allowed: true, remaining: this.maxRequests - list.length, retryAfterMs: 0 };
  }
}

class BuildLicenseService {
  constructor({
    hmacSecret = process.env.BUILD_HMAC_SECRET || 'dev-only-build-secret-change-in-prod',
    minVersions = { android: '3.0.0', windows: '3.0.0', ios: '3.0.0' },
    allowedAndroidCertSha256 = new Set(),
  } = {}) {
    this.hmacSecret = hmacSecret;
    this.minVersions = minVersions;
    this.allowedAndroidCertSha256 = allowedAndroidCertSha256;
  }

  static compareSemver(a, b) {
    const pa = String(a).split('+')[0].split('.').map((n) => parseInt(n, 10) || 0);
    const pb = String(b).split('+')[0].split('.').map((n) => parseInt(n, 10) || 0);
    for (let i = 0; i < 3; i += 1) {
      const diff = (pa[i] || 0) - (pb[i] || 0);
      if (diff !== 0) return diff;
    }
    return 0;
  }

  signBuildChallenge({ platform, version, certSha256, nonce, timestamp }) {
    const payload = `${platform}:${version}:${certSha256 || ''}:${nonce}:${timestamp}`;
    return crypto.createHmac('sha256', this.hmacSecret).update(payload).digest('hex');
  }

  verifyClientBuild({
    platform,
    version,
    certSha256 = '',
    nonce,
    timestamp,
    signature,
    nowMs = Date.now(),
    maxSkewMs = 5 * 60_000,
  }) {
    const plat = String(platform || '').toLowerCase();
    if (!this.minVersions[plat]) {
      return { valid: false, reason: 'UNSUPPORTED_PLATFORM' };
    }
    if (BuildLicenseService.compareSemver(version, this.minVersions[plat]) < 0) {
      return {
        valid: false,
        reason: 'UPDATE_REQUIRED',
        minVersion: this.minVersions[plat],
      };
    }
    if (
      plat === 'android' &&
      this.allowedAndroidCertSha256.size > 0 &&
      !this.allowedAndroidCertSha256.has(String(certSha256).toLowerCase())
    ) {
      return { valid: false, reason: 'UNTRUSTED_BINARY_SIGNATURE' };
    }
    if (Math.abs(nowMs - Number(timestamp || 0)) > maxSkewMs) {
      return { valid: false, reason: 'STALE_CHALLENGE' };
    }
    if (!nonce || !signature) {
      return { valid: false, reason: 'MISSING_ATTESTATION' };
    }
    const expected = this.signBuildChallenge({
      platform: plat,
      version,
      certSha256,
      nonce,
      timestamp,
    });
    const sigBuf = Buffer.from(String(signature), 'hex');
    const expBuf = Buffer.from(expected, 'hex');
    if (sigBuf.length !== expBuf.length || !crypto.timingSafeEqual(sigBuf, expBuf)) {
      return { valid: false, reason: 'INVALID_BUILD_SIGNATURE' };
    }
    return { valid: true, platform: plat, version };
  }
}

module.exports = { BuildLicenseService, SlidingWindowRateLimiter };
