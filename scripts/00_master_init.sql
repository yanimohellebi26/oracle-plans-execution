-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- Script MASTER : Exécution complète de l'environnement
-- ============================================================

/*
Ce script exécute tous les scripts de configuration dans l'ordre.
À utiliser pour initialiser rapidement l'environnement de test.

ATTENTION : Ce script supprime et recrée toutes les tables !
*/

PROMPT ============================================================
PROMPT     INITIALISATION DE L'ENVIRONNEMENT DE TEST
PROMPT ============================================================
PROMPT

-- ============================================================
-- Étape 1 : Configuration initiale
-- ============================================================
PROMPT [1/5] Configuration initiale...
SET TIMING ON;
SET SERVEROUTPUT ON;
SET LINESIZE 200;
SET PAGESIZE 100;

-- Mode d'optimisation
ALTER SESSION SET OPTIMIZER_MODE = CHOOSE;

PROMPT      ✓ Configuration terminée
PROMPT

-- ============================================================
-- Étape 2 : Création des tables
-- ============================================================
PROMPT [2/5] Création des tables...
@scripts/01_creation_tables.sql
PROMPT      ✓ Tables créées
PROMPT

-- ============================================================
-- Étape 3 : Insertion des données
-- ============================================================
PROMPT [3/5] Génération des données (peut prendre quelques minutes)...
@scripts/02_insertion_donnees.sql
PROMPT      ✓ Données générées
PROMPT

-- ============================================================
-- Étape 4 : Création des index
-- ============================================================
PROMPT [4/5] Création des index...
@scripts/03_creation_index.sql
PROMPT      ✓ Index créés
PROMPT

-- ============================================================
-- Étape 5 : Calcul des statistiques
-- ============================================================
PROMPT [5/5] Calcul des statistiques...
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(NULL, CASCADE => TRUE);
PROMPT      ✓ Statistiques calculées
PROMPT

-- ============================================================
-- Résumé de l'environnement
-- ============================================================
PROMPT ============================================================
PROMPT     RÉSUMÉ DE L'ENVIRONNEMENT
PROMPT ============================================================
PROMPT

-- Statistiques des tables
SELECT 
    table_name AS "Table",
    num_rows AS "Tuples",
    blocks AS "Blocs",
    avg_row_len AS "Taille Moy"
FROM user_tables
WHERE table_name IN ('FILM', 'ACTEUR', 'ROLE')
ORDER BY table_name;

-- Liste des index
SELECT 
    i.table_name AS "Table",
    i.index_name AS "Index",
    i.index_type AS "Type",
    s.blocks AS "Blocs"
FROM user_indexes i
LEFT JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.table_name IN ('FILM', 'ACTEUR', 'ROLE')
ORDER BY i.table_name, i.index_name;

PROMPT
PROMPT ============================================================
PROMPT     INITIALISATION TERMINÉE
PROMPT ============================================================
PROMPT
PROMPT Vous pouvez maintenant exécuter les tests :
PROMPT   @scripts/05_test1_seuil_index.sql      - Test 1
PROMPT   @scripts/06_test2_btree_vs_bitmap.sql  - Test 2
PROMPT   @scripts/07_test3_multicriteres.sql    - Test 3
PROMPT
PROMPT N'oubliez pas de vider les caches avant chaque test :
PROMPT   ALTER SYSTEM FLUSH BUFFER_CACHE;
PROMPT   ALTER SYSTEM FLUSH SHARED_POOL;
PROMPT ============================================================
