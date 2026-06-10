-- KidPark — Migration inicial corrigida
-- Alinhada com o schema.prisma final

-- CreateEnum
CREATE TYPE "SessionStatus" AS ENUM ('SCHEDULED', 'ACTIVE', 'PAUSED', 'ENDED', 'CANCELLED');

-- CreateEnum
CREATE TYPE "PaymentStatus" AS ENUM ('PENDING', 'PAID', 'REFUNDED');

-- CreateTable: roles
CREATE TABLE "roles" (
    "id"          TEXT NOT NULL,
    "name"        TEXT NOT NULL,
    "description" TEXT,
    CONSTRAINT "roles_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX "roles_name_key" ON "roles"("name");

-- CreateTable: users  (com email, phone, avatar_url)
CREATE TABLE "users" (
    "id"            TEXT        NOT NULL,
    "username"      TEXT        NOT NULL,
    "name"          TEXT        NOT NULL,
    "email"         TEXT,
    "phone"         TEXT,
    "avatar_url"    TEXT,
    "password_hash" TEXT        NOT NULL,
    "role_id"       TEXT        NOT NULL,
    "is_active"     BOOLEAN     NOT NULL DEFAULT true,
    "created_at"    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "updated_at"    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX "users_username_key" ON "users"("username");
CREATE UNIQUE INDEX "users_email_key"    ON "users"("email");

-- CreateTable: toys  (com slug e emoji)
CREATE TABLE "toys" (
    "id"               TEXT        NOT NULL,
    "name"             TEXT        NOT NULL,
    "slug"             TEXT        NOT NULL,
    "emoji"            TEXT        NOT NULL DEFAULT '🎠',
    "type"             TEXT        NOT NULL DEFAULT 'outro',
    "max_capacity"     INTEGER     NOT NULL DEFAULT 1,
    "default_minutes"  INTEGER     NOT NULL DEFAULT 15,
    "price_per_session" INTEGER    NOT NULL DEFAULT 1600,
    "is_active"        BOOLEAN     NOT NULL DEFAULT true,
    "created_at"       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT "toys_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX "toys_slug_key" ON "toys"("slug");

-- CreateTable: time_slots
CREATE TABLE "time_slots" (
    "id"         TEXT        NOT NULL,
    "toy_id"     TEXT        NOT NULL,
    "start_time" TEXT        NOT NULL,
    "is_booked"  BOOLEAN     NOT NULL DEFAULT false,
    "date"       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT "time_slots_pkey" PRIMARY KEY ("id")
);

-- CreateTable: child_sessions  (com todos os campos do controller)
CREATE TABLE "child_sessions" (
    "id"                      TEXT           NOT NULL,
    "child_name"              TEXT           NOT NULL,
    "parent_name"             TEXT           NOT NULL,
    "phone"                   TEXT           NOT NULL,
    "toy_id"                  TEXT           NOT NULL,
    "user_id"                 TEXT           NOT NULL,
    "scheduled_time"          TEXT,
    "started_at"              TIMESTAMPTZ,
    "ended_at"                TIMESTAMPTZ,
    "duration_minutes"        INTEGER        NOT NULL DEFAULT 15,
    "extra_minutes"           INTEGER        NOT NULL DEFAULT 0,
    "time_remaining_seconds"  INTEGER        NOT NULL DEFAULT 900,
    "is_paused"               BOOLEAN        NOT NULL DEFAULT false,
    "paused_at"               TIMESTAMPTZ,
    "status"                  "SessionStatus" NOT NULL DEFAULT 'SCHEDULED',
    "amount_cents"            INTEGER        NOT NULL DEFAULT 1600,
    "payment_status"          "PaymentStatus" NOT NULL DEFAULT 'PENDING',
    "paid_at"                 TIMESTAMPTZ,
    "notes"                   TEXT,
    "created_at"              TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    "updated_at"              TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    CONSTRAINT "child_sessions_pkey" PRIMARY KEY ("id")
);
CREATE INDEX "child_sessions_status_idx"     ON "child_sessions"("status");
CREATE INDEX "child_sessions_created_at_idx" ON "child_sessions"("created_at");

-- CreateTable: time_extensions
CREATE TABLE "time_extensions" (
    "id"          TEXT        NOT NULL,
    "session_id"  TEXT        NOT NULL,
    "minutes"     INTEGER     NOT NULL,
    "amount_cents" INTEGER    NOT NULL DEFAULT 0,
    "created_at"  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT "time_extensions_pkey" PRIMARY KEY ("id")
);

-- CreateTable: audit_logs
CREATE TABLE "audit_logs" (
    "id"         TEXT        NOT NULL,
    "user_id"    TEXT,
    "session_id" TEXT,
    "action"     TEXT        NOT NULL,
    "table"      TEXT,
    "record_id"  TEXT,
    "details"    JSONB,
    "ip"         TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT "audit_logs_pkey" PRIMARY KEY ("id")
);

-- Foreign Keys
ALTER TABLE "users"           ADD CONSTRAINT "users_role_id_fkey"               FOREIGN KEY ("role_id")    REFERENCES "roles"("id");
ALTER TABLE "time_slots"      ADD CONSTRAINT "time_slots_toy_id_fkey"            FOREIGN KEY ("toy_id")     REFERENCES "toys"("id");
ALTER TABLE "child_sessions"  ADD CONSTRAINT "child_sessions_toy_id_fkey"        FOREIGN KEY ("toy_id")     REFERENCES "toys"("id");
ALTER TABLE "child_sessions"  ADD CONSTRAINT "child_sessions_user_id_fkey"       FOREIGN KEY ("user_id")    REFERENCES "users"("id");
ALTER TABLE "time_extensions" ADD CONSTRAINT "time_extensions_session_id_fkey"   FOREIGN KEY ("session_id") REFERENCES "child_sessions"("id") ON DELETE CASCADE;
ALTER TABLE "audit_logs"      ADD CONSTRAINT "audit_logs_user_id_fkey"           FOREIGN KEY ("user_id")    REFERENCES "users"("id");
ALTER TABLE "audit_logs"      ADD CONSTRAINT "audit_logs_session_id_fkey"        FOREIGN KEY ("session_id") REFERENCES "child_sessions"("id");

-- updated_at trigger
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_users_updated          BEFORE UPDATE ON "users"          FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_child_sessions_updated BEFORE UPDATE ON "child_sessions" FOR EACH ROW EXECUTE FUNCTION update_updated_at();
