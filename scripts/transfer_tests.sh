#!/usr/bin/env bash
# Copie les scripts SQL vers un serveur Oracle distant accessible en SSH :
#   SERVEUR=utilisateur@machine scripts/transfer_tests.sh
set -euo pipefail
cd "$(dirname "$0")/.."

: "${SERVEUR:?définir SERVEUR, par exemple utilisateur@machine}"
DOSSIER=${DOSSIER:-tp_oracle}

ssh "$SERVEUR" mkdir -p "$DOSSIER/scripts" "$DOSSIER/sortie"
scp scripts/*.sql scripts/run_tests_corrige.sh "$SERVEUR:$DOSSIER/scripts/"
echo "Copié dans $SERVEUR:$DOSSIER/scripts/"
