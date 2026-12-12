#!/bin/bash
# ============================================================
#  Poked'EC — Script de release / déploiement
#  Cibles :
#    cloud (défaut) : crée une branche release/<version> + tag,
#                     poussés sur GitHub (remote origin).
#                     La production (Vercel + Render + Supabase) est
#                     mise à jour une fois la release fusionnée dans main.
#    dev            : rebuild et démarre la stack locale
#                     (docker-compose.local.yml) pour les tests.
# ============================================================

set -e   # Stop on first error

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
GIT_REMOTE="${GIT_REMOTE:-origin}"   # origin = GitHub pokedec-admin/PokedEC

# --- 1. Validate target environment ---
TARGET_ENV="${1:-cloud}"
TARGET_ENV=$(echo "$TARGET_ENV" | tr '[:upper:]' '[:lower:]')

if [[ "$TARGET_ENV" != "dev" && "$TARGET_ENV" != "cloud" ]]; then
    echo "❌ Erreur: Cible invalide. Utilisez 'cloud' ou 'dev'."
    echo "   Usage: ./deploy/deploy.sh [cloud|dev]"
    exit 1
fi

echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║          Poked'EC — Déploiement Fullstack            ║"
echo "╚══════════════════════════════════════════════════════╝"

cd "$PROJECT_ROOT"

# --- 2. Git sync (cloud only) ---
if [ "$TARGET_ENV" == "cloud" ]; then
    echo "🔄  Synchronisation avec $GIT_REMOTE ($(git remote get-url "$GIT_REMOTE"))..."
    git fetch "$GIT_REMOTE"

    echo "🌿  Passage sur 'main' pour assurer une base propre..."
    git checkout main

    HAS_DIRTY_FILES=$(git status --porcelain)
    if [ -n "$HAS_DIRTY_FILES" ]; then
        echo "📦  Stashing local changes before pull..."
        git stash
    fi

    git pull "$GIT_REMOTE" main --rebase

    if [ -n "$HAS_DIRTY_FILES" ]; then
        echo "📦  Restoring local changes..."
        git stash pop || true
    fi
    echo "☁️   Cible : CLOUD (Vercel + Render + Supabase)"

    # Security gate: nothing is published while it fails
    echo "🔒  Contrôle de sécurité avant publication..."
    for app in backend frontend; do
        (cd "$PROJECT_ROOT/$app" && npm ci --no-audit --no-fund >/dev/null 2>&1) || true
    done
    if ! "$PROJECT_ROOT/scripts/security-check.sh"; then
        echo "⛔  Publication annulée : corriger les vulnérabilités signalées, puis relancer."
        exit 1
    fi
else
    echo "🟠  Cible : DEV   →  localhost:8080"
fi

# --- 3. Auto-Increment Version ---
ENV_FILE="$PROJECT_ROOT/frontend/src/environments/environment.prod.ts"
ENV_DEV_FILE="$PROJECT_ROOT/frontend/src/environments/environment.ts"
DATE=$(date +%Y.%m.%d)

CURRENT_VERSION=$(grep "version:" "$ENV_FILE" | sed "s/.*'V\(.*\)'.*/\1/")
TODAY_PREFIX="${DATE}"

if [[ "$CURRENT_VERSION" == "$TODAY_PREFIX"* ]]; then
    LAST_BUILD=$(echo "$CURRENT_VERSION" | awk -F. '{print $4}')
    NEW_BUILD=$((LAST_BUILD + 1))
    NEW_VERSION="V${TODAY_PREFIX}.${NEW_BUILD}"
else
    NEW_VERSION="V${TODAY_PREFIX}.1"
fi

echo "🔖  Version : ${CURRENT_VERSION} → ${NEW_VERSION}"

if [ "$TARGET_ENV" == "cloud" ]; then
    # Create release branch BEFORE bumping files to keep main protected
    RELEASE_BRANCH="release/${NEW_VERSION}"
    echo "🌿  Création de la branche de release: $RELEASE_BRANCH"
    git checkout -B "$RELEASE_BRANCH"
fi

# Update both environment files
sed -i '' "s/version: '[^']*'/version: '$NEW_VERSION'/" "$ENV_FILE"
sed -i '' "s/version: '[^']*'/version: '$NEW_VERSION'/" "$ENV_DEV_FILE"

# Bump version in package.json files manually (4-part non-semver version)
echo "📦  Mise à jour des package.json..."
sed -i '' "s/\"version\": \".*\"/\"version\": \"$NEW_VERSION\"/" "$PROJECT_ROOT/frontend/package.json"
sed -i '' "s/\"version\": \".*\"/\"version\": \"$NEW_VERSION\"/" "$PROJECT_ROOT/backend/package.json"

# ============================================================
#   CLOUD : commit, tag et push sur le dépôt de référence
# ============================================================
if [ "$TARGET_ENV" == "cloud" ]; then
    git add frontend/package.json backend/package.json
    git add frontend/src/environments/environment.ts frontend/src/environments/environment.prod.ts

    if git diff --cached --quiet; then
        echo "⚠️  Aucun changement détecté pour la version."
    else
        echo "📤  Commit de la nouvelle version et création du tag Git..."
        git commit -m "🔖 Deploy $NEW_VERSION"
        git tag -a "$NEW_VERSION" -m "Déploiement version $NEW_VERSION"

        echo "☁️  Poussée de la branche et du tag vers $GIT_REMOTE..."
        git push -u "$GIT_REMOTE" "$RELEASE_BRANCH"
        git push "$GIT_REMOTE" "$NEW_VERSION"

        echo ""
        echo "✅  $GIT_REMOTE mis à jour avec le nouveau tag : $NEW_VERSION"
    fi

    echo "🚀  Pour mettre la production à jour, fusionnez (Pull Request) la branche '$RELEASE_BRANCH' vers 'main'."
    echo "✅  Release CLOUD prête ! (En attente de la PR)"

# ============================================================
#   DÉPLOIEMENT LOCAL (DEV)
# ============================================================
else
    echo ""
    echo "🚀  Déploiement DEV (localhost)…"

    sed -i '' "s/APP_VERSION=V.*/APP_VERSION=$NEW_VERSION # DEV version/" \
        "$PROJECT_ROOT/docker-compose.yml"

    export APP_VERSION="$NEW_VERSION"
    export APP_ENV="DEV"

    for env_file in .env.supabase .env.local .env; do
        if [ -f "$env_file" ]; then
            echo "📖  Sourcing $env_file..."
            set -a
            source "$env_file"
            set +a
        fi
    done

    echo "🛑  Arrêt des containers locaux…"
    docker-compose -f docker-compose.local.yml down || true

    echo "🏗️   Rebuild et démarrage local (via docker-compose.local.yml)…"
    if docker-compose -f docker-compose.local.yml up -d --build; then
        echo ""
        echo "✅  Déploiement LOCAL terminé !"
        echo "👉  URL : http://localhost:8080"
        echo ""
        docker ps --filter "name=pokedec-local" \
            --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
    else
        echo "❌  Échec du déploiement DEV."
        exit 1
    fi
fi
