# Guide de Configuration DBeaver pour Poked'EC

Ce guide explique comment connecter DBeaver aux bases de données du projet Poked'EC.

## 📋 Environnements

| Environnement | Localisation | Port | Description |
|---------------|--------------|------|-------------|
| **DEV** | localhost (Docker) | 5434 | Développement local |
| **PROD** | Supabase | 5432 (direct) / pooler | Production cloud |

---

## 📝 DEV (localhost)

```
Host:     localhost
Port:     5434
Database: postgres
User:     postgres
Password: postgres
```

1. **Nouvelle connexion** (`Cmd+N`) → **PostgreSQL** → Suivant.
2. Renseigner les paramètres ci-dessus, cocher « Enregistrer le mot de passe localement ».
3. **Tester la connexion** (DBeaver télécharge le driver la première fois).
4. Onglet « Général » : nom `Poked'EC - DEV`, couleur bleu clair.

JDBC : `jdbc:postgresql://localhost:5434/postgres`

---

## ☁️ PROD (Supabase)

Les paramètres se trouvent dans **Supabase Dashboard → Connect** (bouton en haut du projet).

```
Host:     db.<project-ref>.supabase.co   (connexion directe, IPv6)
          ou aws-0-<region>.pooler.supabase.com (Session pooler, IPv4)
Port:     5432
Database: postgres
User:     postgres  (ou postgres.<project-ref> via le pooler)
Password: <mot de passe de la base Supabase — voir le gestionnaire de mots de passe>
SSL:      require
```

> Si votre réseau n'a pas d'IPv6, utilisez le **Session pooler** (IPv4).

1. **Nouvelle connexion** → **PostgreSQL**.
2. Renseigner les paramètres ; onglet **SSL** : cocher « Utiliser SSL », mode `require`.
3. Onglet « Général » : nom `Poked'EC - PROD (Supabase)`, couleur **rouge**, type de connexion « Production » (confirmation des requêtes).

---

## ⚠️ Bonnes pratiques

- ⛔ **Jamais** de `DROP TABLE` / `TRUNCATE` sur PROD sans sauvegarde.
- ✅ Tester d'abord sur DEV, puis appliquer via les scripts de `backend/migrations/`.
- ✅ Sauvegarde avant migration :

```bash
# DEV
docker exec -t pokedec-dev-db pg_dump -U postgres postgres > backup_dev_$(date +%Y%m%d_%H%M%S).sql

# PROD (Supabase) — PROD_DATABASE_URL défini dans .env.local
pg_dump "$PROD_DATABASE_URL" > backup_prod_$(date +%Y%m%d_%H%M%S).sql
```

Supabase réalise aussi des sauvegardes quotidiennes automatiques (Dashboard → Database → Backups).

## 🛠️ Dépannage

- **Connection refused sur DEV** : `docker ps` puis `docker-compose up -d`.
- **Timeout sur PROD** : passer par le Session pooler (IPv4) ; vérifier que le projet Supabase n'est pas en pause.

## 📚 Voir aussi

- [`SUPABASE_CONFIG_GUIDE.md`](./SUPABASE_CONFIG_GUIDE.md)
- [`database_schema.md`](./database_schema.md)
