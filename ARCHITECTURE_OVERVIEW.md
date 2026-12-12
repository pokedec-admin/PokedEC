# Architecture Poked'EC — Vue d'ensemble (100 % cloud)

Poked'EC tourne entièrement dans le cloud. Il n'y a plus de serveur auto-hébergé ni de mécanisme de bascule (failover) :
toutes les requêtes du frontend vont vers l'API de production.

```
┌──────────────────────────────┐
│        Utilisateur           │
└──────────────┬───────────────┘
               │ HTTPS (www.pokedec.ch)
┌──────────────▼───────────────┐
│  Frontend Angular (Vercel)   │  PWA / Service Worker (cache)
│  /api/* → rewrite Vercel     │  frontend/vercel.json
└──────────────┬───────────────┘
               │ HTTPS
┌──────────────▼───────────────┐
│ Backend Node/Express (Render)│  pokedec-backend.onrender.com
│ keep-alive GitHub Action     │  .github/workflows/keep-alive.yml
└──────────────┬───────────────┘
               │ PostgreSQL (SSL)
┌──────────────▼───────────────┐
│ Supabase                     │  Base de données, Auth, Storage
└──────────────────────────────┘
```

## Composants

| Composant | Hébergement | Configuration |
|-----------|-------------|---------------|
| Frontend | Vercel | `frontend/vercel.json`, `frontend/scripts/set-env.js` (variables `API_URL`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`) |
| Backend | Render | Variables d'environnement Render (`DATABASE_URL`, `SUPABASE_*`, `JWT_SECRET`, `SMTP_*`, `FRONTEND_URL`) |
| Base / Auth / Storage | Supabase | Voir `SUPABASE_CONFIG_GUIDE.md` |
| Code source | GitHub `pokedec-admin/PokedEC` | Branches `release/*` créées par `deploy/deploy.sh cloud` |

## Résilience

- **Service Worker Angular** : met en cache les ressources et certaines réponses API ; l'indicateur réseau de l'UI signale l'état de la connexion.
- **Keep-alive** : une GitHub Action ping le backend toutes les 14 min pour éviter la mise en veille de Render.
- **Sauvegardes** : assurées par Supabase (sauvegardes quotidiennes du projet).

## Environnement de développement

En local, `docker-compose.yml` (ou `docker-compose.local.yml`) lance frontend + backend + PostgreSQL. La page admin
**Import Données** permet de copier la base Supabase de production vers la base locale (variable `PROD_DATABASE_URL`).
