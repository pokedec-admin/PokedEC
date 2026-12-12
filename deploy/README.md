# Déploiement Poked'EC

Poked'EC est **100 % cloud** :

| Composant | Hébergement |
|-----------|-------------|
| Frontend (Angular) | Vercel (`frontend/vercel.json` proxifie `/api` vers Render) |
| Backend (Node/Express) | Render (`pokedec-backend.onrender.com`) |
| Base de données / Auth / Storage | Supabase |
| Dépôt Git | GitHub `pokedec-admin/PokedEC` (remote `origin`) |

Il n'y a plus de serveur auto-hébergé ni de bascule automatique (failover) : le frontend appelle uniquement l'API cloud.

## Environnements

1. **DEV (localhost)** : développement local avec Docker Compose (`docker-compose.yml` ou `docker-compose.local.yml`).
2. **CLOUD** : production sur Vercel + Render + Supabase.

## Utilisation

Depuis la racine du projet :

```bash
./deploy/deploy.sh cloud  # Crée une branche release/<version> + tag et les pousse sur GitHub
./deploy/deploy.sh dev    # Rebuild et démarre la stack locale (http://localhost:8080)
```

Le remote utilisé est `origin` (GitHub). Pour en utiliser un autre : `GIT_REMOTE=<remote> ./deploy/deploy.sh cloud`.

## Contrôle de sécurité avant publication

`./deploy/deploy.sh cloud` lance d'abord `./scripts/security-check.sh` et **s'arrête si le contrôle échoue**. Le même contrôle tourne
dans la CI GitHub (chaque PR, chaque push sur `main`, et chaque lundi pour les failles découvertes après coup). Il vérifie :

- aucune vulnérabilité **haute ou critique** dans les dépendances de production (`npm audit --omit=dev`, backend et frontend) ;
- aucun secret dans les fichiers suivis (clé privée, mot de passe de base en clair, clé Supabase `service_role` / `sb_secret_`) ;
- aucun fichier `.env` suivi ;
- toutes les images sont de vraies images, et aucun nom de fichier n'est invalide sous Windows ;
- la vérification des certificats TLS n'est jamais désactivée (`NODE_TLS_REJECT_UNAUTHORIZED` à 0).

À lancer aussi à la main avant d'ouvrir une PR : `./scripts/security-check.sh`. Côté base, consulter aussi les conseillers de sécurité
Supabase (Advisors) avant chaque migration.

## CI/CD et Versioning

Pour protéger la branche `main`, le script n'y pousse pas directement. En mode `cloud`, il génère :
- la montée de version (`frontend/src/environments/*.ts`, `package.json`) ;
- une branche `release/VYYYY.MM.DD.x` ;
- un tag annoté pour la version.

Créez ensuite une Pull Request de cette branche vers `main` sur GitHub. Une fois fusionnée, Vercel et Render déploient automatiquement `main`.

## Synchronisation des données (DEV ← PROD)

La page admin **Import Données** (en DEV uniquement) copie la base Supabase de production vers la base locale. Elle utilise `PROD_DATABASE_URL` (+ `PROD_DB_SSL=true`) défini dans `.env.local`.
