-- ============================================================
-- DIAGNOSTIC : Pourquoi les index ne sont pas utilisés ?
-- ============================================================

SET LINESIZE 200
SET PAGESIZE 100

PROMPT ========== DIAGNOSTIC INDEX ==========

-- 1. Vérifier quels index existent
PROMPT === INDEX EXISTANTS ===
SELECT 
    index_name,
    table_name,
    index_type,
    status,
    visibility,
    num_rows,
    distinct_keys,
    leaf_blocks
FROM user_indexes 
WHERE table_name = 'FILM'
ORDER BY index_name;

-- 2. Colonnes des index
PROMPT === COLONNES DES INDEX ===
SELECT 
    i.index_name,
    ic.column_name,
    ic.column_position
FROM user_indexes i
JOIN user_ind_columns ic ON i.index_name = ic.index_name
WHERE i.table_name = 'FILM'
ORDER BY i.index_name, ic.column_position;

-- 3. Statistiques de la table
PROMPT === STATISTIQUES TABLE FILM ===
SELECT 
    table_name,
    num_rows,
    blocks,
    avg_row_len,
    last_analyzed
FROM user_tables 
WHERE table_name = 'FILM';

-- 4. Test simple avec trace
PROMPT === TEST AVEC TRACE ===
ALTER SESSION SET EVENTS '10053 trace name context forever, level 1';

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

ALTER SESSION SET EVENTS '10053 trace name context off';

-- 5. Forcer l'utilisation des statistiques
PROMPT === MISE A JOUR STATISTIQUES ===
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE, METHOD_OPT => 'FOR ALL COLUMNS SIZE 254');

-- 6. Test après statistiques
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT ========== FIN DIAGNOSTIC ==========
