# Migration 015: Suppression des colonnes redondantes dans la table `pokedex`

## 🎯 Objectif

Normaliser la base de données en supprimant les données dupliquées. Les colonnes suivantes sont supprimées de la table `pokedex` car elles existent déjà dans `pokemon_master` :

- `name` (VARCHAR)
- `name_fr` (VARCHAR)
- `name_en` (VARCHAR)
- `name_de` (VARCHAR)
- `name_it` (VARCHAR)
- `name_pt` (VARCHAR) 
- `image_url` (TEXT)

## 📊 Avantages

### ✅ Économie d'espace
- **Avant** : ~500 bytes par entrée pokedex (noms  + URL d'image)
- **Après** : ~0 bytes (données référencées via JOIN)
- **Économie** : jusqu'à 50% de l'espace disque pour la table pokedex

### ✅ Maintenabilité
- Une seule source de vérité pour les noms et images
- Mise à jour automatique pour tous les utilisateurs lors de corrections
- Pas de synchronisation nécessaire entre tables

### ✅ Intégrité des données
- Impossible d'avoir des noms incohérents entre utilisateurs
- Garantie que tous les utilisateurs voient les dernières données

## 📁 Fichiers modifiés

### Backend
1. **`backend/migrations/015_remove_redundant_pokedex_columns.sql`**
   - Script de migration pour supprimer les colonnes

2. **`backend/src/routes/pokedex.js`**
   - Toutes les requêtes SELECT utilisent maintenant des WHERE avec `pokemon_master`
   - INSERT simplifié (seulement `user_id` et `pokemon_id`)
   - Bulk-fill optimisé

3. **`backend/src/routes/admin-import.js`**
   - Import PROD→DEV adapté (ne copie plus les colonnes supprimées)

### Documentation
4. **`database_schema.md`**
   - Schéma mis à jour
   - Note explicative sur l'architecture normalisée

## 🚀 Exécution de la migration

### Environnement DEV (Local)

```bash
# 1. Se connecter à la DB locale
cd PokedEC  # racine du dépôt
docker ps  # Vérifier que le conteneur tourne

# 2. Exécuter la migration
docker exec -i ng-pokedec-db-1 psql -U postgres postgres < backend/migrations/015_remove_redundant_pokedex_columns.sql

# 3. Vérifier la migration
docker exec -it ng-pokedec-db-1 psql -U postgres postgres -c "\d pokedex"

# 4. Redémarrer le backend pour charger le nouveau code
docker-compose restart backend
```

### Environnement PROD (Supabase)

⚠️ **IMPORTANT : Faire un backup AVANT** ⚠️

```bash
# PROD_DATABASE_URL = chaîne de connexion Supabase (voir .env.local)
# 1. Backup de la DB PROD
pg_dump "$PROD_DATABASE_URL" > backup_prod_before_migration_015_$(date +%Y%m%d).sql

# 2. Exécuter la migration
psql "$PROD_DATABASE_URL" -f backend/migrations/015_remove_redundant_pokedex_columns.sql

# 3. Vérifier
psql "$PROD_DATABASE_URL" -c '\d pokedex'

# 4. Publier le code mis à jour
./deploy/deploy.sh cloud
```

## 🔄 Rollback (si nécessaire)

Si des problèmes surviennent, vous pouvez restaurer le backup :

```bash
# DEV
cat backup_dev_before_migration.sql | docker exec -i ng-pokedec-db-1 psql -U postgres postgres

# PROD
psql "$PROD_DATABASE_URL" < backup_prod_before_migration_015_YYYYMMDD.sql
```

## 📝 Notes techniques

### Compatibilité ascendante

Le code backend est **rétro-compatible** :
- Les anciennes requêtes avec noms dans pokedex ont été migrées
- Toutes les requêtes utilisent maintenant des JOINs avec `pokemon_master`

### Performance

Impact minimal : 
- Les requêtes utilisent déjà des JOINs avec `pokemon_master`
- Index existants sur `pokemon_id` assurent des performances optimales
- La table `pokemon_master` est petite (~1025 lignes max)

### Migrations futures

Pour tout import ou script custom, utiliser uniquement :
```sql
INSERT INTO pokedex (user_id, pokemon_id, ...)
-- Pas de name, name_fr, name_en, name_de, name_it, image_url
```

## 👤 Auteur

Migration créée le 2025-12-06 pour normaliser la structure de la base de données.
