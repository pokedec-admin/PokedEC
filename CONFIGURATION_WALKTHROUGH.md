# 🛠️ Walkthrough : Configuration de Poked'EC

Ce guide détaille comment configurer les environnements du projet (DEV local et CLOUD).

## 📁 Fichiers de Configuration

1.  **`.env`** (à la racine) : Utilisé pour le développement local (DEV) avec Docker.
2.  **`.env.local`** : Configuration du backend DEV (chargé par `docker-compose.yml`).
3.  **Variables d'Environnement CLOUD** : Configurées sur Vercel (Frontend) et Render (Backend).

## 🚀 Étapes de Configuration

### 1. Environnement de Développement (DEV)
- Copiez `.env.example` en `.env`.
- Les valeurs par défaut fonctionnent généralement avec `docker-compose up`.

- Assurez-vous que `DATABASE_URL` pointe vers votre instance PostgreSQL locale.
- Renseignez `PROD_DATABASE_URL` (Supabase) pour pouvoir importer les données de production via la page admin **Import Données**.

### 2. Production (CLOUD)
- Frontend sur **Vercel**, backend sur **Render**, base de données / auth sur **Supabase**.
- **Déploiement** : `./deploy/deploy.sh cloud` automatise la montée en version, le tagging Git et la création de la branche de release sur GitHub.
- Consultez `SUPABASE_CONFIG_GUIDE.md` pour obtenir les clés Supabase.

## 📡 Nouvelles Fonctionnalités Performance

### Observabilité (Winston & Morgan)
Le backend utilise désormais Winston pour une journalisation structurée. En développement, les logs sont colorés et lisibles ; en production, ils sont optimisés pour l'analyse. Morgan enregistre tous les appels HTTP pour faciliter le debugging.

### Service Worker (PWA)
L'application est installable sur mobile et bureau. Elle met en cache les données critiques pour permettre une consultation rapide même sans réseau.

---
*Dernière mise à jour : 11 Décembre 2026*
