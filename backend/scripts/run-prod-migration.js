const { Pool } = require('pg');
const fs = require('fs');
const path = require('path');

if (!process.env.PROD_DATABASE_URL) {
    console.error('❌ PROD_DATABASE_URL is not set (Supabase connection string).');
    process.exit(1);
}

const prodPool = new Pool({
    connectionString: process.env.PROD_DATABASE_URL,
    ssl: { rejectUnauthorized: false },
    connectionTimeoutMillis: 5000
});

async function runMigration() {
    console.log('🔌 Connecting to PROD DB (Supabase)...');
    const client = await prodPool.connect();
    try {
        await client.query('SELECT 1');
        console.log('✅ Connected to PROD DB');

        const sqlPath = path.join(__dirname, 'migration_prod.sql');
        console.log(`📖 Reading SQL file: ${sqlPath}`);
        const sql = fs.readFileSync(sqlPath, 'utf8');

        console.log('🚀 Executing migration...');
        await client.query(sql);

        console.log('✅ Migration executed successfully!');
    } catch (err) {
        console.error('❌ Migration failed:', err);
    } finally {
        client.release();
        await prodPool.end();
    }
}

runMigration();
