const fs = require('node:fs');
const path = require('node:path');
const db = require('../db');
const logger = require('../logger');

async function main() {
  const sqlPath = path.join(__dirname, '..', '..', '..', 'db', 'init.sql');
  const sql = fs.readFileSync(sqlPath, 'utf8');
  await db.query(sql);
  logger.info('migrate', 'schema applied', { file: sqlPath });
  await db.close();
}

main().catch((err) => {
  logger.error('migrate', 'migration failed', { error: err.message });
  process.exit(1);
});
