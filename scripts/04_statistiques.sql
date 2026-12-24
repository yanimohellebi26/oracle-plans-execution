-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- Script 4 : Statistiques des tables et index
-- ============================================================

-- Configuration
SET LINESIZE 200;
SET PAGESIZE 100;
COLUMN table_name FORMAT A20;
COLUMN index_name FORMAT A25;
COLUMN column_name FORMAT A20;

-- ============================================================
-- Statistiques des tables
-- ============================================================
SELECT 
    table_name,
    num_rows AS nb_tuples,
    blocks AS blocs_occupes,
    empty_blocks AS blocs_vides,
    avg_row_len AS taille_moy_tuple,
    ROUND(num_rows * avg_row_len / 1024, 2) AS taille_donnees_ko
FROM user_tables
WHERE table_name IN ('FILM', 'ACTEUR', 'ROLE')
ORDER BY table_name;

-- ============================================================
-- Détail des segments (espace alloué vs occupé)
-- ============================================================
SELECT 
    segment_name,
    segment_type,
    bytes/1024 AS taille_allouee_ko,
    blocks AS blocs_alloues,
    extents AS nb_extents
FROM user_segments
WHERE segment_name IN ('FILM', 'ACTEUR', 'ROLE')
   OR segment_name IN (SELECT index_name FROM user_indexes WHERE table_name IN ('FILM', 'ACTEUR', 'ROLE'))
ORDER BY segment_type, segment_name;

-- ============================================================
-- Statistiques des index
-- ============================================================
SELECT 
    i.index_name,
    i.table_name,
    i.index_type,
    i.uniqueness,
    i.num_rows,
    i.distinct_keys AS nb_valeurs_distinctes,
    i.leaf_blocks AS blocs_feuilles,
    i.blevel AS niveaux
FROM user_indexes i
WHERE i.table_name IN ('FILM', 'ACTEUR', 'ROLE')
ORDER BY i.table_name, i.index_name;

-- ============================================================
-- Colonnes indexées
-- ============================================================
SELECT 
    ic.index_name,
    ic.table_name,
    ic.column_name,
    ic.column_position,
    tc.data_type,
    tc.data_length
FROM user_ind_columns ic
JOIN user_tab_columns tc ON ic.table_name = tc.table_name AND ic.column_name = tc.column_name
WHERE ic.table_name IN ('FILM', 'ACTEUR', 'ROLE')
ORDER BY ic.table_name, ic.index_name, ic.column_position;

-- ============================================================
-- Statistiques des colonnes (pour comprendre la sélectivité)
-- ============================================================
SELECT 
    table_name,
    column_name,
    num_distinct AS nb_valeurs_distinctes,
    density AS densite,
    num_nulls AS nb_nulls,
    avg_col_len AS taille_moy
FROM user_tab_col_statistics
WHERE table_name IN ('FILM', 'ACTEUR', 'ROLE')
ORDER BY table_name, column_name;

-- ============================================================
-- Comparaison taille index B-TREE vs BITMAP
-- ============================================================
SELECT 
    i.index_name,
    i.index_type,
    i.table_name,
    s.bytes/1024 AS taille_ko,
    s.blocks AS blocs,
    i.distinct_keys AS valeurs_distinctes
FROM user_indexes i
JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.table_name = 'FILM'
ORDER BY i.index_type, i.index_name;
