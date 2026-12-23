# Camagru

The app serves a temporary welcome page. No npm installation or local database is needed.

## Install and run

Install [Docker with Compose](https://docs.docker.com/compose/install/) and OpenSSL.
Start Docker, open a terminal in the project root and check the tools.

```sh
docker version
docker compose version
openssl version
```

On a fresh checkout, generate two private local passwords once. This command refuses to overwrite an existing file.

```sh
(umask 077; set -C; printf 'POSTGRES_PASSWORD=%s\nAPP_DB_PASSWORD=%s\n' "$(openssl rand -hex 32)" "$(openssl rand -hex 32)" > .env)
```

If you already have a configured .env, preserve POSTGRES_PASSWORD. If APP_DB_PASSWORD
is missing, append it with a distinct random value generated using openssl rand -hex 32.
The bootstrap reserves the role name camagru_app and sets its password on each run.
Keep the password with the database volume. Changing .env does not update an initialized database.
Avoid sharing full Compose configuration or container inspection output because they can contain secrets.

```sh
docker compose up --build
```

Open [Camagru](http://127.0.0.1:8080) once all services start. Use Ctrl+C to stop.
For background operation use `docker compose up --build -d --wait`.

## Verify

Run these in a second terminal from the project root.

```sh
docker compose config --quiet
docker compose ps
docker compose exec nginx nginx -t
docker compose exec nginx wget -qO- http://app:3000/
curl -i http://127.0.0.1:8080/
curl -I http://127.0.0.1:8080/style.css
curl -I http://127.0.0.1:8080/.env
docker compose exec db pg_isready -h db -p 5432 -U postgres -d camagru
docker inspect --format '{{range .Mounts}}{{.Type}} {{.Name}} {{.Destination}}{{end}}' "$(docker compose ps -q db)"
```

Expect three healthy services and db-init exited with status 0 (docker compose ps -a). Only Nginx should show a host port mapping with an arrow.
The page and stylesheet should return 200 and the private path should return 404.
PostgreSQL should accept connections and show a named volume at /var/lib/postgresql/data.

## How it works

Compose provides a shared network and resolves service names. Nginx serves /style.css and the css, js, images and overlays directories
directly and forwards other requests to app:3000. Node returns the welcome HTML at /.
PostgreSQL listens internally at db:5432. After database readiness, db-init runs
database/bootstrap.sql, applying schema.sql and granting camagru_app row access
on the six tables. Node starts only after setup succeeds. It receives the application
credentials but does not run SQL yet.

Remove containers and the network while keeping the database volume with
`docker compose down`. Avoid the -v option if you want to keep the data.

## PostgreSQL foundation

### Setup and verification

After configuring the local environment, run these commands from the project root.

```sh
docker compose exec -T db psql -X -U postgres -d camagru -c '\dt public.*'
sh database/test.sh
```

[init.sh](database/init.sh) starts only the database if needed, waits for health and
feeds [schema.sql](database/schema.sql) to the container's psql over its local socket.
This optional schema-only step works with an existing volume as well as a fresh installation.
Keep the existing .env and pgdata. No database password goes into arguments or source.
The administrative role is for local setup and tests.

The schema runs in one transaction. A SQL error stops psql and rolls back unfinished
work. A five-second lock timeout limits waiting. Repeating the script skips existing
names with expected NOTICE messages. It never drops tables or resets rows.
It cannot detect or repair every incompatible definition. Review future changes as
separate migrations and back up data first.

### Tables and relationships

Each row has a required `created_at timestamptz DEFAULT now()`. All fields are
required except verified_at. Generated IDs are bigint identity primary keys.
Hashes, names, email, paths, purposes and comment bodies use text.

| Table | Key and fields | Reason |
| --- | --- | --- |
| users | id, username, email, password_hash, verified_at (timestamptz), notify_comments (boolean, default true) | Unique indexes on lower(username) and lower(email) reject case variants. An empty verification date means unverified. |
| sessions | token_hash primary key, user_id, expires_at (timestamptz) | Multiple sessions can belong to one user. |
| user_tokens | token_hash primary key, user_id, purpose, expires_at (timestamptz) | Only verify_email and reset_password are valid purposes. |
| photos | id, user_id, unique file_path | One owner per photo. Only the path is stored. |
| likes | primary key (user_id, photo_id) | A user can like many photos, once each, even under concurrent inserts. |
| comments | id, user_id, photo_id, body | Repeated comments are allowed. Whitespace alone is rejected. |

Every user_id references users.id and every photo_id references photos.id.
All foreign keys use ON DELETE CASCADE. Removing a user removes their sessions,
tokens, photos and reactions. Removing a photo removes everyone's likes and comments
on it. File deletion and ownership checks remain application responsibilities.

The primary key on likes already indexes user_id first. A separate photo_id index
supports counting likes. Other indexes support foreign key lookups, expiry scans,
photo lists globally and per owner, and chronological comments per photo.
For example, the unique ID breaks ties when creation times match.

```sql
SELECT id, user_id, file_path FROM photos
ORDER BY created_at DESC, id DESC LIMIT 5;

SELECT photo_id, count(*) AS like_count FROM likes GROUP BY photo_id;
```

Both expiry checks require expires_at > created_at. Future code must still check
expiry at use time and consume single-use tokens atomically. Store only password
hashes and token digests. SQL cannot verify that a string is a real hash.
Validate inputs, bind values separately from SQL and escape comments on display.

### Driver decision

Camagru v4.1 chapters IV and V.5 require PHP standard-library equivalents.
The [pg Client API](https://node-postgres.com/apis/client) has functional matches
in [PHP PostgreSQL functions](https://www.php.net/manual/en/ref.pgsql.php).
Connection and shutdown correspond to pg_connect and pg_close, result rows to
pg_fetch_all, and query(text, values) to [pg_query_params](https://www.php.net/manual/en/function.pg-query-params.php).
[PHP installation instructions](https://www.php.net/manual/en/pgsql.installation.php)
describe optional extension support. The subject leaves its eligibility unclear.
Approval is pending. No pg installation, Node connection layer or Node parameter
binding test was performed. Pooling and other driver features are outside this review.

### Observed results

- Initialization committed on the existing database, whose public schema initially had zero tables.
- [test.sh](database/test.sh) created a disposable database, applied the schema twice
  and preserved both fixture users across connections. [test.sql](database/test.sql)
  finished with DO. The shell removed the test database on exit.
- Defaults passed. PostgreSQL accepted two distinct likes and rejected a duplicate,
  case variants of both account identifiers, an orphan comment, blank text,
  a session expiring at creation and an unknown token purpose.
- Photo deletion cleared likes and comments. Owner deletion cleared a second photo,
  session and token while preserving the other user.
- A separate Compose project with a fresh volume retained exactly one matching
  fixture user after forced database container recreation. Only that temporary
  project and its volume were removed. The regular test script skips recreation.
