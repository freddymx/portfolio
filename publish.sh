#!/usr/bin/env bash
# Publica el sitio en la rama gh-pages (la que GitHub Pages sirve).
# Uso: ./publish.sh "mensaje del commit"
set -euo pipefail

cd "$(dirname "$0")"

MSG="${1:-site: actualizar}"

if [ -n "$(git status --porcelain site)" ]; then
  echo "Hay cambios sin commitear en site/. Commitea antes de publicar."
  exit 1
fi

git fetch origin gh-pages 2>/dev/null || true

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git worktree add -q -B gh-pages "$TMP" origin/gh-pages 2>/dev/null || \
  git worktree add -q -B gh-pages "$TMP" origin/main

cd "$TMP"
git rm -rq --cached . 2>/dev/null || true
rm -rf ./*
cp -R "$OLDPWD/site/." .
touch .nojekyll

git add -A
git -c user.name="$(git -C "$OLDPWD" config user.name || echo 'Alfredo Pineda')" \
    -c user.email="$(git -C "$OLDPWD" config user.email || echo 'freddy@canariasnetworks.com')" \
    commit -q -m "$MSG"
git push -qf origin gh-pages

cd - >/dev/null
git worktree remove -f "$TMP" 2>/dev/null || true

echo "Publicado. GitHub Pages reconstruye en un par de minutos:"
echo "  https://freddymx.github.io/portfolio/"
