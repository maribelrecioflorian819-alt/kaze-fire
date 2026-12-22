'use strict';

/**
 * Matriz RBAC (Role-Based Access Control) de KAZE FIRE v4.0.0.
 * Roles oficiales:
 * - player: Jugador estándar
 * - moderator: Moderación de reportes, chat y sanciones temporales
 * - creator: Creador de contenido (salas especiales, códigos de torneo, replay/cámara libre)
 * - admin: Control total de sistema, temporadas, manifiestos de build y sanciones permanentes
 */
const ROLES = Object.freeze({
  PLAYER: 'player',
  MODERATOR: 'moderator',
  CREATOR: 'creator',
  ADMIN: 'admin',
});

const ROLE_PERMISSIONS = Object.freeze({
  [ROLES.PLAYER]: Object.freeze([
    'match:play_casual',
    'match:play_ranked',
    'shop:purchase',
    'clan:participate',
    'report:submit',
    'profile:edit_own',
  ]),
  [ROLES.MODERATOR]: Object.freeze([
    'match:play_casual',
    'match:play_ranked',
    'shop:purchase',
    'clan:participate',
    'report:submit',
    'profile:edit_own',
    'report:review',
    'chat:mute',
    'sanction:temp_ban',
    'honor:adjust',
  ]),
  [ROLES.CREATOR]: Object.freeze([
    'match:play_casual',
    'match:play_ranked',
    'shop:purchase',
    'clan:participate',
    'report:submit',
    'profile:edit_own',
    'room:create_special',
    'room:issue_creator_code',
    'replay:free_cam',
  ]),
  [ROLES.ADMIN]: Object.freeze(['*']),
});

function hasPermission(role, permission) {
  const perms = ROLE_PERMISSIONS[role];
  if (!perms) return false;
  return perms.includes('*') || perms.includes(permission);
}

/**
 * Reglas de acceso por verificación de correo y puntaje de Honor.
 * - Correos NO verificados no pueden entrar a Clasificatoria ni Tienda.
 * - Honor < 60 bloquea Clasificatoria; Honor < 80 limita a casual/entrenamiento.
 */
function canAccessMode({ user, honorScore = 100, mode }) {
  const isVerified = Boolean(user && user.emailVerifiedAt);
  const restrictedUnverifiedModes = new Set(['battle_royale_ranked', 'clash_squad_ranked', 'tournament']);
  if (!isVerified && restrictedUnverifiedModes.has(mode)) {
    return {
      allowed: false,
      reason: 'EMAIL_NOT_VERIFIED',
      message: 'Debes verificar tu correo electrónico para jugar partidas clasificatorias o torneos.',
    };
  }
  if (restrictedUnverifiedModes.has(mode) && honorScore < 80) {
    return {
      allowed: false,
      reason: 'HONOR_TOO_LOW',
      message: `Tu puntaje de honor (${honorScore}) es insuficiente para ${mode}. Mínimo requerido: 80.`,
    };
  }
  if (mode === 'battle_royale' && honorScore < 60) {
    return {
      allowed: false,
      reason: 'HONOR_RESTRICTED',
      message: `Honor muy bajo (${honorScore}). Juega Entrenamiento o Duelo rápido para recuperar al menos 60.`,
    };
  }
  if (mode === 'custom_special' && !hasPermission(user?.role, 'room:create_special')) {
    return {
      allowed: false,
      reason: 'ROLE_FORBIDDEN',
      message: 'Solo Creadores de Contenido o Administradores pueden crear salas especiales con código.',
    };
  }
  return { allowed: true };
}

module.exports = { ROLES, ROLE_PERMISSIONS, hasPermission, canAccessMode };
