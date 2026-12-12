/**
 * Création du premier (et unique) compte administrateur.
 *
 * Aucun mot de passe n'est stocké dans le code : l'administrateur reçoit une
 * invitation Supabase par e-mail et choisit son mot de passe à la première ouverture.
 *
 * Usage :
 *   ADMIN_EMAIL=moi@example.com [ADMIN_TRAINER_NAME=Admin] npm run create-admin
 *
 * Variables requises : DATABASE_URL (ou DB_*), SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY.
 * Optionnel : ADMIN_REDIRECT_URL (page d'acceptation de l'invitation, défaut FRONTEND_URL/reset-password).
 */
const { Pool } = require('pg');
const { createClient } = require('@supabase/supabase-js');

const poolConfig = process.env.DATABASE_URL
    ? {
        connectionString: process.env.DATABASE_URL,
        ssl: process.env.DB_SSL === 'false' ? false : { rejectUnauthorized: false }
    }
    : {
        user: process.env.DB_USER || 'postgres',
        host: process.env.DB_HOST || 'db',
        database: process.env.DB_NAME || 'postgres',
        password: process.env.DB_PASSWORD || 'postgres',
        port: process.env.DB_PORT || 5432,
    };

async function createDefaultAdmin() {
    const email = (process.env.ADMIN_EMAIL || '').trim();
    const trainerName = (process.env.ADMIN_TRAINER_NAME || 'Admin').trim();
    const frontendUrl = (process.env.FRONTEND_URL || 'http://localhost:4200').replace(/\/$/, '');
    const redirectTo = process.env.ADMIN_REDIRECT_URL || `${frontendUrl}/reset-password`;

    if (!email) {
        console.error('[create-admin] ADMIN_EMAIL est requis.');
        process.exit(1);
    }
    if (!process.env.SUPABASE_URL || !process.env.SUPABASE_SERVICE_ROLE_KEY) {
        console.error('[create-admin] SUPABASE_URL et SUPABASE_SERVICE_ROLE_KEY sont requis.');
        process.exit(1);
    }

    const pool = new Pool(poolConfig);
    const supabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_SERVICE_ROLE_KEY);

    try {
        const adminCheck = await pool.query('SELECT id FROM trainers WHERE is_admin = true LIMIT 1');
        if (adminCheck.rows.length > 0) {
            console.log('[create-admin] Un administrateur existe déjà. Rien à faire.');
            return;
        }

        console.log(`[create-admin] Invitation de ${email}...`);
        const { data, error } = await supabase.auth.admin.inviteUserByEmail(email, {
            redirectTo,
            data: { trainer_name: trainerName, is_admin: true }
        });
        if (error) throw new Error(error.message);

        await pool.query(
            `INSERT INTO trainers (email, trainer_name, is_admin, is_active, email_verified, supabase_uid, preferred_language)
             VALUES ($1, $2, true, true, true, $3, 'fr')`,
            [email, trainerName, data.user.id]
        );

        console.log('[create-admin] Administrateur créé. Il choisira son mot de passe via le lien reçu par e-mail.');
    } finally {
        await pool.end();
    }
}

createDefaultAdmin().catch((err) => {
    console.error('[create-admin] Erreur :', err.message);
    process.exit(1);
});
