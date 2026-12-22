BEGIN;
SET LOCAL search_path = public;
SET LOCAL lock_timeout = '5s';

CREATE TABLE IF NOT EXISTS users (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    username text NOT NULL CHECK (username <> '' AND username = btrim(username)),
    email text NOT NULL CHECK (email <> '' AND email = btrim(email)),
    password_hash text NOT NULL CHECK (btrim(password_hash) <> ''),
    verified_at timestamptz,
    notify_comments boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS users_username_unique ON users (lower(username));
CREATE UNIQUE INDEX IF NOT EXISTS users_email_unique ON users (lower(email));

CREATE TABLE IF NOT EXISTS sessions (
    token_hash text PRIMARY KEY CHECK (btrim(token_hash) <> ''),
    user_id bigint NOT NULL REFERENCES users ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    expires_at timestamptz NOT NULL CHECK (expires_at > created_at)
);
CREATE INDEX IF NOT EXISTS sessions_user_idx ON sessions (user_id);
CREATE INDEX IF NOT EXISTS sessions_expiry_idx ON sessions (expires_at);

CREATE TABLE IF NOT EXISTS user_tokens (
    token_hash text PRIMARY KEY CHECK (btrim(token_hash) <> ''),
    user_id bigint NOT NULL REFERENCES users ON DELETE CASCADE,
    purpose text NOT NULL CHECK (purpose IN ('verify_email', 'reset_password')),
    created_at timestamptz NOT NULL DEFAULT now(),
    expires_at timestamptz NOT NULL CHECK (expires_at > created_at)
);
CREATE INDEX IF NOT EXISTS user_tokens_user_idx ON user_tokens (user_id);
CREATE INDEX IF NOT EXISTS user_tokens_expiry_idx ON user_tokens (expires_at);

CREATE TABLE IF NOT EXISTS photos (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id bigint NOT NULL REFERENCES users ON DELETE CASCADE,
    file_path text NOT NULL UNIQUE CHECK (btrim(file_path) <> ''),
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS photos_gallery_idx ON photos (created_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS photos_owner_idx ON photos (user_id, created_at DESC, id DESC);

CREATE TABLE IF NOT EXISTS likes (
    user_id bigint REFERENCES users ON DELETE CASCADE,
    photo_id bigint REFERENCES photos ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, photo_id)
);
CREATE INDEX IF NOT EXISTS likes_photo_idx ON likes (photo_id);

CREATE TABLE IF NOT EXISTS comments (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id bigint NOT NULL REFERENCES users ON DELETE CASCADE,
    photo_id bigint NOT NULL REFERENCES photos ON DELETE CASCADE,
    body text NOT NULL CHECK (body ~ '[^[:space:]]'),
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS comments_user_idx ON comments (user_id);
CREATE INDEX IF NOT EXISTS comments_photo_idx ON comments (photo_id, created_at, id);
COMMIT;
