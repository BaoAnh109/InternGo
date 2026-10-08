import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { PGlite } from '@electric-sql/pglite';

const currentDirectory = fileURLToPath(new URL('.', import.meta.url));
const migrationPath = resolve(currentDirectory, '../prisma/migrations/20261007130000_foundation/migration.sql');
const sql = await readFile(migrationPath, 'utf8');
const database = new PGlite();

try {
  await database.exec(sql);
  const result = await database.query(`
    SELECT count(*)::integer AS table_count
    FROM information_schema.tables
    WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
  `);
  const tableCount = result.rows[0]?.table_count;
  if (typeof tableCount !== 'number' || tableCount < 30) {
    throw new Error('Foundation migration did not create the expected relational schema.');
  }
  console.log(`Foundation migration applied successfully (${tableCount} tables).`);
} finally {
  await database.close();
}
