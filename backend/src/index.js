'use strict';

const http = require('node:http');
const { EmailAuthService } = require('./auth/emailAuthService');
const { BuildLicenseService, SlidingWindowRateLimiter } = require('./security/buildLicenseService');
const {
  TelemetryService,
  HonorService,
  ClanService,
  MatchMetaService,
  ReportService,
} = require('./services/honorAndMetaService');

const telemetry = new TelemetryService();
const authService = new EmailAuthService({ telemetry });
const buildLicense = new BuildLicenseService();
const rateLimiter = new SlidingWindowRateLimiter({ maxRequests: 120, windowMs: 60_000 });
const honorService = new HonorService();
const clanService = new ClanService();
const reportService = new ReportService();

function sendJson(res, statusCode, payload) {
  res.writeHead(statusCode, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(JSON.stringify(payload));
}

function readJson(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > 1_000_000) reject(new Error('PAYLOAD_TOO_LARGE'));
    });
    req.on('end', () => {
      try {
        resolve(raw ? JSON.parse(raw) : {});
      } catch {
        reject(new Error('INVALID_JSON'));
      }
    });
  });
}

function createServer() {
  return http.createServer(async (req, res) => {
    const ip = req.socket.remoteAddress || 'unknown';
    const rl = rateLimiter.check(`${ip}:${req.url}`);
    if (!rl.allowed) {
      return sendJson(res, 429, { ok: false, error: 'RATE_LIMITED', retryAfterMs: rl.retryAfterMs });
    }

    const url = new URL(req.url, `http://${req.headers.host || 'localhost'}`);

    try {
      if (req.method === 'GET' && url.pathname === '/health') {
        return sendJson(res, 200, {
          ok: true,
          service: 'kaze-fire-backend',
          version: '4.0.0',
          seasonalEvent: MatchMetaService.getActiveWeekendEvent(),
        });
      }

      if (req.method === 'POST' && url.pathname === '/v1/auth/register') {
        const body = await readJson(req);
        const out = await authService.register(body);
        return sendJson(res, out.ok ? 201 : 400, out);
      }

      if (req.method === 'POST' && url.pathname === '/v1/auth/verify-email') {
        const body = await readJson(req);
        const out = authService.verifyEmail(body.token);
        return sendJson(res, out.ok ? 200 : 400, out);
      }

      if (req.method === 'POST' && url.pathname === '/v1/auth/resend-verification') {
        const body = await readJson(req);
        const out = await authService.resendVerificationEmail(body.email);
        return sendJson(res, out.ok ? 200 : 429, out);
      }

      if (req.method === 'POST' && url.pathname === '/v1/auth/login') {
        const body = await readJson(req);
        const out = authService.login(body);
        return sendJson(res, out.ok ? 200 : 401, out);
      }

      if (req.method === 'POST' && url.pathname === '/v1/auth/change-email/request') {
        const body = await readJson(req);
        const out = await authService.requestEmailChange(body);
        return sendJson(res, out.ok ? 200 : 400, out);
      }

      if (req.method === 'POST' && url.pathname === '/v1/auth/change-email/confirm') {
        const body = await readJson(req);
        const out = authService.confirmEmailChange(body);
        return sendJson(res, out.ok ? 200 : 400, out);
      }

      if (req.method === 'POST' && url.pathname === '/v1/build/verify') {
        const body = await readJson(req);
        const out = buildLicense.verifyClientBuild(body);
        return sendJson(res, out.valid ? 200 : 403, out);
      }

      if (req.method === 'POST' && url.pathname === '/v1/reports') {
        const body = await readJson(req);
        const out = reportService.submitReport(body);
        return sendJson(res, out.ok ? 201 : 400, out);
      }

      if (req.method === 'GET' && url.pathname === '/v1/telemetry/auth-funnel') {
        return sendJson(res, 200, { ok: true, funnel: telemetry.getAuthFunnel() });
      }

      return sendJson(res, 404, { ok: false, error: 'NOT_FOUND' });
    } catch (err) {
      return sendJson(res, 400, { ok: false, error: err.message });
    }
  });
}

if (require.main === module) {
  const PORT = process.env.PORT || 4000;
  createServer().listen(PORT, () => {
    console.log(`KAZE FIRE v4 Backend escuchando en http://0.0.0.0:${PORT}`);
  });
}

module.exports = { createServer, authService, buildLicense, honorService, clanService, reportService, telemetry };
