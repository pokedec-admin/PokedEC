const fs = require('fs');
const path = require('path');

const envDirectory = path.join(__dirname, '../src/environments');

if (!fs.existsSync(envDirectory)) {
    fs.mkdirSync(envDirectory, { recursive: true });
}

const targetPath = path.join(envDirectory, 'environment.prod.ts');

let supabaseUrl = process.env.SUPABASE_URL || 'https://fkcktcwtnmuflasiueji.supabase.co';
if (supabaseUrl && !supabaseUrl.startsWith('http')) {
    supabaseUrl = 'https://' + supabaseUrl;
}

// Version shown in the footer: APP_VERSION if set, otherwise the version in package.json
const appVersion = process.env.APP_VERSION || require('../package.json').version;

const envConfigFile = `export const environment = {
    production: true,
    version: '${appVersion}',
    apiUrl: '${process.env.API_URL || '/api'}',
    supabaseUrl: '${supabaseUrl}',
    supabaseKey: '${process.env.SUPABASE_ANON_KEY || 'sb_publishable_x-yC3GJsTNFqVacVzLKl0g_jEWhFOOl'}'
};
`;

console.log('Generating environment.prod.ts...');
fs.writeFileSync(targetPath, envConfigFile);
console.log(`Environment file generated at ${targetPath}`);
