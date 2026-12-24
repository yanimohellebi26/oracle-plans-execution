#!/usr/bin/env bash
# Exécute les tests sur un serveur Oracle existant (sans Docker).
# À lancer sur le serveur, depuis la racine du projet, une fois sqlplus dans le PATH :
#   ORACLE_CONNEXION=utilisateur@base scripts/run_tests_corrige.sh
# SQL*Plus demande le mot de passe : il n'est écrit nulle part.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${ORACLE_CONNEXION:?définir ORACLE_CONNEXION, par exemple utilisateur@base}"
mkdir -p sortie
sqlplus "$ORACLE_CONNEXION" @scripts/run_all_tests.sql
