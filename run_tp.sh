#!/usr/bin/env bash
# Rejoue le TP dans une base Oracle XE 21c jetable (Docker), sans client Oracle local.
#
#   ./run_tp.sh                  démarre la base, crée les données, lance tout
#   ./run_tp.sh start            démarre la base et crée les données
#   ./run_tp.sh scripts/X.sql    exécute un script (base déjà démarrée)
#   ./run_tp.sh sqlplus          ouvre une session SQL*Plus interactive
#   ./run_tp.sh stop             supprime la base
#
# Les sorties vont dans sortie/<script>.txt et les mesures dans sortie/*.csv.
set -euo pipefail
cd "$(dirname "$0")"

CONNEXION='tp/tp_local@//localhost/XEPDB1'
SORTIE=${SORTIE:-sortie}
TESTS=(
    05_test1_seuil_index 06_test2_btree_vs_bitmap 07_test3_multicriteres
    08_test_jointures 09_vues_systeme
    test1_complet test2_complet test3_complet
    test1_corrige test2_corrige test3_corrige
    11_mesure_seuil 12_mesure_taille_index
    diagnostic_index correction_finale
)

# Le fichier passe par l'entrée standard : un Docker installé par snap ne lit
# pas les dossiers situés hors de /home.
compose() { cat compose.yaml | docker compose -f - "$@"; }
conteneur() { docker ps -q --filter label=com.docker.compose.project=oracle-plans; }

verifier_docker() {
    docker compose version >/dev/null 2>&1 || {
        echo "Docker avec le plugin Compose est nécessaire." >&2
        exit 1
    }
}

copier_scripts() {
    tar -c scripts | docker exec -i "$(conteneur)" sh -c 'rm -rf /tmp/tp && mkdir /tmp/tp && tar -x -C /tmp/tp'
}

executer() { # executer scripts/x.sql : affiche la sortie, échoue sur une erreur Oracle
    local nom fichier
    nom=$(basename "$1" .sql)
    fichier="$SORTIE/$nom.txt"
    mkdir -p "$SORTIE"
    echo "== $1"
    docker exec -i -w /tmp/tp -e NLS_LANG=.AL32UTF8 "$(conteneur)" \
        sqlplus -s -L "$CONNEXION" "@scripts/$nom.sql" </dev/null >"$fichier"
    if grep -nE '^(ORA|SP2|PLS)-[0-9]+|cannot fetch last explain plan|^Warning: .*compilation' "$fichier"; then
        echo "Erreur Oracle dans $1 (voir $fichier)" >&2
        return 1
    fi
}

attendre_base() {
    # « healthy » arrive avant la création du compte tp : seul ce message
    # garantit que l'initialisation de l'image est finie.
    local i
    for ((i = 0; i < 120; i++)); do
        if docker logs "$(conteneur)" 2>&1 | grep 'DATABASE IS READY TO USE' >/dev/null; then
            return 0
        fi
        sleep 1
    done
    echo "La base n'est pas prête après deux minutes (docker logs $(conteneur))." >&2
    return 1
}

demarrer() {
    compose up -d --wait
    attendre_base
    # Droits nécessaires aux scripts : vider les caches, AUTOTRACE, vues V$.
    docker exec -i "$(conteneur)" sqlplus -s / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT FAILURE
SET FEEDBACK OFF
ALTER SESSION SET CONTAINER = XEPDB1;
GRANT ALTER SYSTEM TO tp;
GRANT ALTER SESSION TO tp;
GRANT SELECT ANY DICTIONARY TO tp;
SQL
    copier_scripts
    executer scripts/00_master_init.sql
}

extraire_csv() { # extraire_csv <script> <préfixe des lignes> <fichier> <en-tête>
    { echo "$4"; sed -n "s/^$2//p" "$SORTIE/$1.txt"; } >"$SORTIE/$3.csv"
}

tout() {
    demarrer
    for t in "${TESTS[@]}"; do executer "scripts/$t.sql"; done
    extraire_csv 11_mesure_seuil 'CSV,seuil,' seuil commentaire,cle,blocs,facteur_regroupement,dernier_n_avec_index
    extraire_csv 11_mesure_seuil 'CSV,cout,' cout commentaire,cle,n,cout_index,cout_full_scan,choix
    extraire_csv 12_mesure_taille_index 'CSV,' taille_index table,colonne,lignes,valeurs_distinctes,feuilles_btree,feuilles_bitmap
    echo "Terminé : résultats dans $SORTIE/. « ./run_tp.sh stop » supprime la base."
}

verifier_docker
case "${1:-tout}" in
    tout) tout ;;
    start) demarrer ;;
    stop) compose down -v ;;
    sqlplus) docker exec -it -w /tmp/tp "$(conteneur)" sqlplus "$CONNEXION" ;;
    *.sql) copier_scripts; executer "$1"; cat "$SORTIE/$(basename "$1" .sql).txt" ;;
    *) sed -n '2,10s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
