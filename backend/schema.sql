-- ============================================================
-- Schéma Poritra — PostgreSQL + PostGIS
-- ============================================================
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ---------- Types énumérés ----------
DO $$ BEGIN
  CREATE TYPE user_role AS ENUM ('user', 'moderateur', 'admin');
EXCEPTION WHEN duplicate_object THEN null; END $$;

DO $$ BEGIN
  CREATE TYPE toilet_statut AS ENUM ('a_verifier', 'actif', 'signale', 'rejete', 'supprime');
EXCEPTION WHEN duplicate_object THEN null; END $$;

DO $$ BEGIN
  CREATE TYPE toilet_type AS ENUM ('public', 'commerce', 'station', 'restaurant', 'autre');
EXCEPTION WHEN duplicate_object THEN null; END $$;

DO $$ BEGIN
  CREATE TYPE recompense_statut AS ENUM ('en_attente', 'validee', 'refusee', 'utilisee');
EXCEPTION WHEN duplicate_object THEN null; END $$;

-- ---------- Utilisateurs ----------
CREATE TABLE IF NOT EXISTS users (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nom              VARCHAR(100) NOT NULL,
  email            VARCHAR(255) UNIQUE,
  telephone        VARCHAR(30)  UNIQUE,
  password_hash    TEXT NOT NULL,
  langue           VARCHAR(5)  NOT NULL DEFAULT 'fr',
  role             user_role   NOT NULL DEFAULT 'user',
  points           INTEGER     NOT NULL DEFAULT 0,
  date_inscription TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT users_contact_check CHECK (email IS NOT NULL OR telephone IS NOT NULL)
);
CREATE INDEX IF NOT EXISTS idx_users_email     ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_telephone ON users(telephone);

-- ---------- Toilettes ----------
CREATE TABLE IF NOT EXISTS toilettes (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nom               VARCHAR(150),
  latitude          DOUBLE PRECISION NOT NULL,
  longitude         DOUBLE PRECISION NOT NULL,
  geog              GEOGRAPHY(Point, 4326) NOT NULL,
  type              toilet_type NOT NULL DEFAULT 'public',
  gratuit           BOOLEAN NOT NULL DEFAULT true,
  prix              INTEGER,
  accessible_pmr    BOOLEAN NOT NULL DEFAULT false,
  horaires          JSONB,          -- {"lun":"08:00-18:00", ...,"dim":null}
  photo_url         TEXT,
  telephone_contact VARCHAR(30),
  statut            toilet_statut NOT NULL DEFAULT 'a_verifier',
  ajoute_par        UUID REFERENCES users(id) ON DELETE SET NULL,
  date_ajout        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  date_maj          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_toilettes_geog   ON toilettes USING GIST(geog);
CREATE INDEX IF NOT EXISTS idx_toilettes_statut ON toilettes(statut);
CREATE INDEX IF NOT EXISTS idx_toilettes_type   ON toilettes(type);

-- Remplit automatiquement la géométrie depuis lat/lng
CREATE OR REPLACE FUNCTION set_toilette_geog() RETURNS TRIGGER AS $$
BEGIN
  NEW.geog     := ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326)::geography;
  NEW.date_maj := NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_toilettes_geog ON toilettes;
CREATE TRIGGER trg_toilettes_geog BEFORE INSERT OR UPDATE OF latitude, longitude
  ON toilettes FOR EACH ROW EXECUTE FUNCTION set_toilette_geog();

-- ---------- Avis ----------
CREATE TABLE IF NOT EXISTS avis (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  toilette_id    UUID NOT NULL REFERENCES toilettes(id) ON DELETE CASCADE,
  utilisateur_id UUID REFERENCES users(id) ON DELETE SET NULL,
  note           SMALLINT NOT NULL CHECK (note BETWEEN 1 AND 5),
  commentaire    TEXT,
  date           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_avis_toilette ON avis(toilette_id);

-- ---------- Signalements ----------
CREATE TABLE IF NOT EXISTS signalements (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  toilette_id    UUID NOT NULL REFERENCES toilettes(id) ON DELETE CASCADE,
  utilisateur_id UUID REFERENCES users(id) ON DELETE SET NULL,
  motif          VARCHAR(50) NOT NULL,
  date           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_signalements_toilette ON signalements(toilette_id);

-- ---------- Récompenses (gamification) ----------
CREATE TABLE IF NOT EXISTS recompenses (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nom           VARCHAR(150) NOT NULL,
  description   TEXT,
  points_requis INTEGER NOT NULL CHECK (points_requis > 0),
  stock         INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0),
  actif         BOOLEAN NOT NULL DEFAULT true,
  date_creation TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS user_recompenses (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  recompense_id   UUID NOT NULL REFERENCES recompenses(id) ON DELETE CASCADE,
  statut          recompense_statut NOT NULL DEFAULT 'en_attente',
  date_demande    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  date_traitement TIMESTAMPTZ
);

-- ============================================================
-- SEED (optionnel — ré-exécutable sans dupliquer)
-- Mot de passe de tous les comptes : "password"
-- ============================================================
INSERT INTO users (nom, email, password_hash, role) VALUES
  ('Admin Poritra',   'admin@poritra.mg', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'admin'),
  ('Modérateur Tana', 'modo@poritra.mg',  '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'moderateur'),
  ('Utilisateur Test','user@poritra.mg',  '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'user')
ON CONFLICT (email) DO NOTHING;

-- Quelques toilettes de démonstration à Antananarivo
INSERT INTO toilettes (nom, latitude, longitude, type, gratuit, accessible_pmr, horaires, statut, ajoute_par) VALUES
  ('Toilette Analakely',     -18.9089, 47.5256, 'public',     true,  false, '{"lun-ven":"06:00-20:00","sam":"06:00-18:00"}', 'actif', (SELECT id FROM users WHERE email = 'modo@poritra.mg')),
  ('Station Jovenna',        -18.9083, 47.5217, 'station',    true,  true,  '{"lun-dim":"00:00-23:59"}',                      'actif', (SELECT id FROM users WHERE email = 'modo@poritra.mg')),
  ('Resto Ambohijatovo',     -18.9103, 47.5244, 'restaurant', false, false, '{"lun-sam":"10:00-22:00"}',                      'actif', (SELECT id FROM users WHERE email = 'modo@poritra.mg')),
  ('Toilette Andravoahangy', -18.9044, 47.5244, 'public',     true,  true,  '{"lun-dim":"05:00-21:00"}',                      'actif', (SELECT id FROM users WHERE email = 'modo@poritra.mg')),
  ('Toilette Mahamasina',    -18.9194, 47.5286, 'public',     true,  false, NULL,                                             'actif', (SELECT id FROM users WHERE email = 'modo@poritra.mg'))
ON CONFLICT DO NOTHING;