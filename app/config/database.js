async function query(text, values = []) {
  const { PGHOST, PGDATABASE, PGUSER, PGPASSWORD } = process.env;
  if (!PGHOST || !PGDATABASE || PGUSER !== 'camagru_app' || !PGPASSWORD) {
    throw new Error('Invalid application database configuration');
  }

  const { Client } = require('pg');
  const client = new Client({
    host: PGHOST,
    database: PGDATABASE,
    user: PGUSER,
    password: PGPASSWORD,
    connectionTimeoutMillis: 3000,
  });

  try {
    await client.connect();
    return await client.query(text, values);
  } finally {
    await client.end();
  }
}

async function checkDatabase() {
  const { rows } = await query(`
    SELECT current_user AS username, rolsuper, rolcreatedb, rolcreaterole
    FROM pg_roles WHERE rolname = current_user
  `);
  const role = rows[0];
  if (!role || role.username !== 'camagru_app' || role.rolsuper ||
      role.rolcreatedb || role.rolcreaterole) {
    throw new Error('Expected a restricted application role');
  }
  await query('SELECT id FROM public.users LIMIT 0');
}

module.exports = { query, checkDatabase };
