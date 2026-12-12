# PokedEC - Configuration

## 🔧 Configuration Rapide

Ce projet utilise des fichiers `.env` pour gérer les configurations sensibles. La production est entièrement hébergée dans le cloud (Vercel + Render + Supabase).

### Première Installation (DEV local)

1. **Copier le template de configuration** :
   ```bash
   cp .env.example .env.local
   ```

2. **Éditer `.env.local`** avec vos valeurs :
   - Clés Supabase (`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`)
   - `PROD_DATABASE_URL` (chaîne de connexion Supabase, pour la synchro DEV ← PROD)
   - Secrets JWT et SMTP

3. **Démarrer l'application** :
   ```bash
   docker-compose up -d
   ```

### Mise en production (CLOUD)

```bash
./deploy/deploy.sh cloud
```

Le script crée une branche `release/<version>` + tag sur GitHub. Fusionnez-la dans `main` pour déployer (voir [`deploy/README.md`](./deploy/README.md)).

Les variables de production sont configurées directement sur **Vercel** (frontend) et **Render** (backend).

## 📖 Documentation Complète

Voir [`CONFIGURATION_WALKTHROUGH.md`](./CONFIGURATION_WALKTHROUGH.md) pour la documentation détaillée du système de configuration.

## ⚠️ Sécurité

> **IMPORTANT** : Ne JAMAIS committer les fichiers `.env`, `.env.local`, `.env.render` ou `.env.supabase` dans Git !

Ces fichiers contiennent des informations sensibles et sont automatiquement ignorés par `.gitignore`.
