const assert = require('node:assert/strict');
const test = require('node:test');
const { query, checkDatabase } = require('../app/config/database');

test('restricted role can access the six application tables', async () => {
  await checkDatabase();
  const { rows } = await query(`
    SELECT current_user AS username, count(*)::int AS accessible
    FROM information_schema.tables
    WHERE table_schema = 'public'
      AND table_name IN ('users','sessions','user_tokens','photos','likes','comments')
      AND has_table_privilege(format('%I.%I', table_schema, table_name), 'SELECT')
      AND has_table_privilege(format('%I.%I', table_schema, table_name), 'INSERT')
      AND has_table_privilege(format('%I.%I', table_schema, table_name), 'UPDATE')
      AND has_table_privilege(format('%I.%I', table_schema, table_name), 'DELETE')
  `);
  assert.deepEqual(rows, [{ username: 'camagru_app', accessible: 6 }]);
  await assert.rejects(query('SELECT rolpassword FROM pg_authid LIMIT 0'), { code: '42501' });
  const result = await query("SELECT has_schema_privilege('public', 'CREATE') AS allowed");
  assert.equal(result.rows[0].allowed, false);
});

test('values are bound separately and query errors do not break later queries', async () => {
  await assert.rejects(query('SELECT $1::integer', ['invalid']), { code: '22P02' });
  const value = "O'Brien; $2";
  const { rows } = await query('SELECT $1::text AS value', [value]);
  assert.equal(rows[0].value, value);
});

test('bad credentials fail and valid credentials recover', async () => {
  const password = process.env.PGPASSWORD;
  try {
    process.env.PGPASSWORD = 'incorrect-' + password;
    await assert.rejects(checkDatabase(), { code: '28P01' });
  } finally {
    process.env.PGPASSWORD = password;
  }
  await checkDatabase();
});
