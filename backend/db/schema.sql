-- ============================================================================
-- KAZE FIRE v4.0.0 — Esquema PostgreSQL de Producción (Wandel Inc)
-- Compatible con PostgreSQL 15+ / Supabase Auth (si se migra desde Node.js)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "citext";

-- ----------------------------------------------------------------------------
-- ENUMS DE DOMINIO
-- ----------------------------------------------------------------------------
CREATE TYPE user_role AS ENUM ('player', 'moderator', 'creator', 'admin');
CREATE TYPE auth_provider AS ENUM ('email', 'google', 'apple', 'guest');
CREATE TYPE email_token_purpose AS ENUM (
  'verify_email',
  'reset_password',
  'change_email_old',
  'change_email_new'
);
CREATE TYPE sanction_type AS ENUM ('warning', 'mute', 'ranked_ban', 'temp_ban', 'perm_ban');
CREATE TYPE clan_role AS ENUM ('member', 'elder', 'officer', 'leader');
CREATE TYPE match_mode AS ENUM (
  'battle_royale',
  'clash_squad_4v4',
  'war_zone_respawn',
  'training',
  'custom_room',
  'seasonal_snipers',
  'seasonal_low_gravity',
  'seasonal_zombies'
);
CREATE TYPE match_status AS ENUM ('lobby', 'in_progress', 'finished', 'aborted');
CREATE TYPE report_status AS ENUM ('open', 'reviewing', 'resolved_sanction', 'dismissed');
CREATE TYPE item_type AS ENUM ('hero', 'pet', 'weapon_skin', 'emote', 'outfit', 'bundle', 'parachute', 'vehicle_skin');

-- ----------------------------------------------------------------------------
-- 1. USUARIOS, ROLES (RBAC) Y VINCULACIÓN DE CUENTAS
-- ----------------------------------------------------------------------------
CREATE TABLE users (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_uid          VARCHAR(16) NOT NULL UNIQUE, -- Ej: KF-842193
  email               CITEXT UNIQUE,               -- NULL permitido solo para guest
  password_hash       TEXT,                        -- scrypt / Argon2id (nunca texto plano)
  role                user_role NOT NULL DEFAULT 'player',
  email_verified_at   TIMESTAMPTZ,
  pending_email       CITEXT,                      -- Usado en cambio con doble confirmación
  is_active           BOOLEAN NOT NULL DEFAULT TRUE,
  last_login_at       TIMESTAMPTZ,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_users_email ON users (email);
CREATE INDEX idx_users_role ON users (role);

CREATE TABLE auth_identities (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  provider            auth_provider NOT NULL,
  provider_subject    TEXT NOT NULL,               -- sub de Google/Apple o device hash de guest
  provider_email      CITEXT,
  linked_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (provider, provider_subject)
);

CREATE INDEX idx_auth_identities_user ON auth_identities (user_id);

-- ----------------------------------------------------------------------------
-- 2. VERIFICACIÓN DE CORREO, COOLDOWN, DOBLE CONFIRMACIÓN Y SESIONES
-- ----------------------------------------------------------------------------
CREATE TABLE email_action_tokens (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  purpose             email_token_purpose NOT NULL,
  target_email        CITEXT NOT NULL,
  token_hash          CHAR(64) NOT NULL UNIQUE,    -- SHA-256 del token opaco
  expires_at          TIMESTAMPTZ NOT NULL,        -- Caducidad estricta: 15-30 min
  used_at             TIMESTAMPTZ,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  request_ip          INET
);

CREATE INDEX idx_email_tokens_user_purpose ON email_action_tokens (user_id, purpose, created_at DESC);

CREATE TABLE email_change_requests (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  old_email           CITEXT NOT NULL,
  new_email           CITEXT NOT NULL,
  old_confirmed_at    TIMESTAMPTZ,
  new_confirmed_at    TIMESTAMPTZ,
  expires_at          TIMESTAMPTZ NOT NULL,
  completed_at        TIMESTAMPTZ,
  cancelled_at        TIMESTAMPTZ,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE user_sessions (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  refresh_token_hash  CHAR(64) NOT NULL UNIQUE,
  device_id           VARCHAR(128) NOT NULL,
  device_name         VARCHAR(120),
  platform            VARCHAR(32),                 -- android / windows / ios
  app_version         VARCHAR(32),
  ip_address          INET,
  revoked_at          TIMESTAMPTZ,
  expires_at          TIMESTAMPTZ NOT NULL,
  last_seen_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_sessions_user_active ON user_sessions (user_id) WHERE revoked_at IS NULL;

-- ----------------------------------------------------------------------------
-- 3. PERFILES, HONOR / REPUTACIÓN, HUD EN LA NUBE Y AJUSTES
-- ----------------------------------------------------------------------------
CREATE TABLE player_profiles (
  user_id             UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  display_name        VARCHAR(32) NOT NULL UNIQUE,
  avatar_hero_id      VARCHAR(64) NOT NULL DEFAULT 'kairo',
  equipped_pet_id     VARCHAR(64) NOT NULL DEFAULT 'kitsune',
  primary_weapon_id   VARCHAR(64) NOT NULL DEFAULT 'm4a1_dragon',
  secondary_weapon_id VARCHAR(64) NOT NULL DEFAULT 'mp40_sakura',
  level               INT NOT NULL DEFAULT 1 CHECK (level >= 1),
  xp                  BIGINT NOT NULL DEFAULT 0 CHECK (xp >= 0),
  gold                BIGINT NOT NULL DEFAULT 0 CHECK (gold >= 0),
  diamonds            BIGINT NOT NULL DEFAULT 0 CHECK (diamonds >= 0),
  rank_points         INT NOT NULL DEFAULT 1000 CHECK (rank_points >= 0),
  honor_score         INT NOT NULL DEFAULT 100 CHECK (honor_score BETWEEN 0 AND 100),
  booyah_pass_xp      INT NOT NULL DEFAULT 0,
  booyah_pass_premium BOOLEAN NOT NULL DEFAULT FALSE,
  matches_played      INT NOT NULL DEFAULT 0,
  wins                INT NOT NULL DEFAULT 0,
  kills               INT NOT NULL DEFAULT 0,
  headshots           INT NOT NULL DEFAULT 0,
  hud_layout_json     JSONB NOT NULL DEFAULT '{}'::jsonb,
  graphics_preset     VARCHAR(32) NOT NULL DEFAULT 'standard', -- smooth|standard|ultra|high_fps|battery_saver
  battery_saver       BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE honor_events (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  match_id            UUID,
  delta               INT NOT NULL,                -- Ej: -15 abandono, -25 trolling, +2 partida limpia
  reason              VARCHAR(64) NOT NULL,
  notes               TEXT,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE hero_skill_unlocks (
  user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  hero_id             VARCHAR(64) NOT NULL,
  skill_node_id       VARCHAR(64) NOT NULL,
  skill_level         INT NOT NULL DEFAULT 1 CHECK (skill_level BETWEEN 1 AND 5),
  unlocked_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, hero_id, skill_node_id)
);

-- ----------------------------------------------------------------------------
-- 4. INVENTARIO, COSMÉTICOS, EMOTES Y ECONOMÍA
-- ----------------------------------------------------------------------------
CREATE TABLE catalog_items (
  id                  VARCHAR(64) PRIMARY KEY,
  type                item_type NOT NULL,
  name                VARCHAR(80) NOT NULL,
  rarity              VARCHAR(24) NOT NULL,        -- common|rare|epic|legendary|mythic
  price_gold          INT,
  price_diamonds      INT,
  is_clan_exclusive   BOOLEAN NOT NULL DEFAULT FALSE,
  metadata_json       JSONB NOT NULL DEFAULT '{}'::jsonb,
  active              BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE player_inventory (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  item_id             VARCHAR(64) NOT NULL REFERENCES catalog_items(id),
  quantity            INT NOT NULL DEFAULT 1 CHECK (quantity >= 1),
  source              VARCHAR(32) NOT NULL,        -- shop|battle_pass|roulette|clan_shop|event|reward
  acquired_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, item_id)
);

CREATE TABLE friends (
  user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  friend_id           UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status              VARCHAR(16) NOT NULL,        -- pending|accepted|blocked
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, friend_id),
  CHECK (user_id <> friend_id)
);

-- ----------------------------------------------------------------------------
-- 5. CLANES / GREMIOS, MISIONES SEMANALES, EMBLEMAS Y TORNEOS
-- ----------------------------------------------------------------------------
CREATE TABLE clans (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tag                 VARCHAR(6) NOT NULL UNIQUE,
  name                VARCHAR(40) NOT NULL UNIQUE,
  description         TEXT,
  owner_id            UUID NOT NULL REFERENCES users(id),
  emblem_json         JSONB NOT NULL DEFAULT '{}'::jsonb, -- color, forma, icono editable
  level               INT NOT NULL DEFAULT 1,
  xp                  BIGINT NOT NULL DEFAULT 0,
  clan_coins          BIGINT NOT NULL DEFAULT 0,
  war_rating          INT NOT NULL DEFAULT 1000,
  training_room_code  VARCHAR(12) UNIQUE,
  max_members         INT NOT NULL DEFAULT 50,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE clan_members (
  clan_id             UUID NOT NULL REFERENCES clans(id) ON DELETE CASCADE,
  user_id             UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  role                clan_role NOT NULL DEFAULT 'member',
  weekly_contribution INT NOT NULL DEFAULT 0,
  joined_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (clan_id, user_id)
);

CREATE TABLE clan_weekly_missions (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  clan_id             UUID NOT NULL REFERENCES clans(id) ON DELETE CASCADE,
  week_start          DATE NOT NULL,
  mission_key         VARCHAR(64) NOT NULL,        -- Ej: clan_kills_500, clan_wins_15
  progress            INT NOT NULL DEFAULT 0,
  target              INT NOT NULL,
  reward_coins        INT NOT NULL,
  completed_at        TIMESTAMPTZ,
  UNIQUE (clan_id, week_start, mission_key)
);

CREATE TABLE clan_tournaments (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  clan_id             UUID NOT NULL REFERENCES clans(id) ON DELETE CASCADE,
  title               VARCHAR(80) NOT NULL,
  room_code           VARCHAR(12) NOT NULL,
  rules_json          JSONB NOT NULL DEFAULT '{}'::jsonb,
  status              VARCHAR(24) NOT NULL DEFAULT 'scheduled',
  starts_at           TIMESTAMPTZ NOT NULL,
  created_by          UUID NOT NULL REFERENCES users(id),
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 6. PARTIDAS, PARTICIPANTES, MEDALLAS, REPETICIONES Y EVENTOS DE TEMPORADA
-- ----------------------------------------------------------------------------
CREATE TABLE matches (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  public_match_id     VARCHAR(32) NOT NULL UNIQUE, -- Ej: M-20261222-8F3A12
  room_code           VARCHAR(12),
  mode                match_mode NOT NULL,
  squad_size          SMALLINT NOT NULL DEFAULT 4 CHECK (squad_size IN (1, 2, 4)),
  map_id              VARCHAR(40) NOT NULL,
  weather             VARCHAR(24) NOT NULL DEFAULT 'clear',
  time_of_day         VARCHAR(24) NOT NULL DEFAULT 'day',
  status              match_status NOT NULL DEFAULT 'lobby',
  is_ranked           BOOLEAN NOT NULL DEFAULT FALSE,
  custom_rules_json   JSONB NOT NULL DEFAULT '{}'::jsonb,
  replay_storage_url  TEXT,                        -- URL firmada para replay / cámara libre
  started_at          TIMESTAMPTZ,
  ended_at            TIMESTAMPTZ,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_matches_status_mode ON matches (status, mode);

CREATE TABLE match_participants (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id            UUID NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
  user_id             UUID REFERENCES users(id) ON DELETE SET NULL, -- NULL si es bot
  is_bot              BOOLEAN NOT NULL DEFAULT FALSE,
  team_id             SMALLINT NOT NULL,
  placement           SMALLINT,
  kills               INT NOT NULL DEFAULT 0,
  assists             INT NOT NULL DEFAULT 0,
  headshots           INT NOT NULL DEFAULT 0,
  damage_dealt        INT NOT NULL DEFAULT 0,
  healing_done        INT NOT NULL DEFAULT 0,
  revives_done        INT NOT NULL DEFAULT 0,
  coins_earned        INT NOT NULL DEFAULT 0,
  disconnected_abandoned BOOLEAN NOT NULL DEFAULT FALSE,
  rank_delta          INT NOT NULL DEFAULT 0,
  medals_json         JSONB NOT NULL DEFAULT '[]'::jsonb -- ["top_damage","squad_savior",...]
);

CREATE UNIQUE INDEX idx_match_participants_unique_user
  ON match_participants (match_id, user_id)
  WHERE user_id IS NOT NULL;

CREATE TABLE seasonal_events (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  event_key           VARCHAR(64) NOT NULL UNIQUE,
  title               VARCHAR(80) NOT NULL,
  mode                match_mode NOT NULL,
  modifiers_json      JSONB NOT NULL DEFAULT '{}'::jsonb, -- ej: {"gravity": 0.45, "weapons": ["sniper"]}
  starts_at           TIMESTAMPTZ NOT NULL,
  ends_at             TIMESTAMPTZ NOT NULL,
  active              BOOLEAN NOT NULL DEFAULT TRUE
);

-- ----------------------------------------------------------------------------
-- 7. ANTI-CHEAT, REPORTES, SANCIONES Y TELEMETRÍA
-- ----------------------------------------------------------------------------
CREATE TABLE player_reports (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id            UUID REFERENCES matches(id) ON DELETE SET NULL,
  reporter_id         UUID NOT NULL REFERENCES users(id),
  reported_id         UUID NOT NULL REFERENCES users(id),
  category            VARCHAR(40) NOT NULL,
  description         TEXT,
  clip_url            TEXT,
  server_logs_json    JSONB NOT NULL DEFAULT '{}'::jsonb, -- snapshots de velocidad, cadencia, LOS
  status              report_status NOT NULL DEFAULT 'open',
  reviewed_by         UUID REFERENCES users(id),
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  resolved_at         TIMESTAMPTZ
);

CREATE TABLE sanctions (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  issued_by           UUID REFERENCES users(id),          -- NULL si es automática (anti-cheat)
  type                sanction_type NOT NULL,
  reason              TEXT NOT NULL,
  expires_at          TIMESTAMPTZ,
  active              BOOLEAN NOT NULL DEFAULT TRUE,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE telemetry_events (
  id                  BIGSERIAL PRIMARY KEY,
  user_id             UUID REFERENCES users(id) ON DELETE SET NULL,
  match_id            UUID REFERENCES matches(id) ON DELETE SET NULL,
  event_name          VARCHAR(64) NOT NULL,        -- auth_register|email_verified|fps_sample|packet_loss|abandon
  metrics_json        JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_telemetry_event_time ON telemetry_events (event_name, created_at DESC);

-- ----------------------------------------------------------------------------
-- 8. LICENCIAS / VERSIONES DE BUILD AUTORIZADAS (SEPARADO DEL LICENSE LEGAL)
-- ----------------------------------------------------------------------------
CREATE TABLE client_build_manifests (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  platform            VARCHAR(24) NOT NULL,        -- android|windows|ios
  version             VARCHAR(32) NOT NULL,        -- Ej: 4.0.0+4
  apk_sha256          CHAR(64) NOT NULL,
  signing_cert_sha256 CHAR(64) NOT NULL,
  min_supported       BOOLEAN NOT NULL DEFAULT FALSE,
  deprecated          BOOLEAN NOT NULL DEFAULT FALSE,
  released_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (platform, version)
);
