-- Disposable databases only. Refuse to modify the project database.
DO $$
DECLARE
    owner_id bigint;
    visitor bigint;
    picture bigint;
BEGIN
    IF current_database() !~ '^camagru_test_[0-9]+$' THEN RAISE EXCEPTION 'Test database required'; END IF;
    SELECT id INTO STRICT owner_id FROM users WHERE username = 'Alice'
        AND notify_comments AND verified_at IS NULL;
    SELECT id INTO STRICT visitor FROM users WHERE username = 'Bob';

    INSERT INTO sessions (user_id, token_hash, expires_at)
        VALUES (owner_id, 'session-fixture', now() + interval '1 hour');
    INSERT INTO user_tokens (user_id, token_hash, purpose, expires_at)
        VALUES (owner_id, 'token-fixture', 'verify_email', now() + interval '1 hour');
    INSERT INTO photos (user_id, file_path) VALUES (owner_id, 'test.png') RETURNING id INTO picture;
    INSERT INTO likes (user_id, photo_id) VALUES (visitor, picture), (owner_id, picture);
    INSERT INTO comments (user_id, photo_id, body) VALUES (visitor, picture, 'Hello');

    -- Each block catches only the expected database error.
    BEGIN
        INSERT INTO likes (user_id, photo_id) VALUES (visitor, picture);
        RAISE EXCEPTION 'Duplicate like accepted';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        UPDATE users SET username = 'ALICE' WHERE id = visitor;
        RAISE EXCEPTION 'Duplicate username accepted';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        UPDATE users SET email = 'ALICE@example.invalid' WHERE id = visitor;
        RAISE EXCEPTION 'Duplicate email accepted';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        UPDATE comments SET photo_id = -1;
        RAISE EXCEPTION 'Orphan comment accepted';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        UPDATE comments SET body = E' \t';
        RAISE EXCEPTION 'Blank comment accepted';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE sessions SET expires_at = created_at;
        RAISE EXCEPTION 'Invalid expiry accepted';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE user_tokens SET purpose = 'invalid';
        RAISE EXCEPTION 'Invalid purpose accepted';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    DELETE FROM photos WHERE id = picture;
    IF EXISTS (SELECT FROM likes) OR EXISTS (SELECT FROM comments) THEN
        RAISE EXCEPTION 'Photo cascade failed';
    END IF;
    INSERT INTO photos (user_id, file_path) VALUES (owner_id, 'second.png');
    DELETE FROM users WHERE id = owner_id;
    IF EXISTS (SELECT FROM photos) OR EXISTS (SELECT FROM sessions)
        OR EXISTS (SELECT FROM user_tokens) OR NOT EXISTS (SELECT FROM users WHERE id = visitor) THEN
        RAISE EXCEPTION 'User cascade failed';
    END IF;
END $$;
