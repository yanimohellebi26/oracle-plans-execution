-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- TEST 2 CORRIGÉ : Comparaison B-TREE vs BITMAP
-- ============================================================

SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100
SET ECHO OFF
SET FEEDBACK ON

PROMPT ============================================================
PROMPT   TEST 2 : COMPARAISON INDEX B-TREE vs BITMAP
PROMPT ============================================================

-- ============================================================
-- PARTIE A : Préparation - Suppression des anciens index
-- ============================================================

PROMPT
PROMPT === PARTIE A : Suppression des anciens index ===

BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_film_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_film_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_film_titre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_titre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_duree'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_titre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_duree'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

PROMPT Index supprimes.

-- ============================================================
-- PARTIE B : Analyse de la cardinalité des attributs
-- ============================================================

PROMPT
PROMPT === PARTIE B : Analyse de la cardinalite ===

SELECT 'FILM.genre' AS attribut, COUNT(DISTINCT genre) AS cardinalite FROM FILM
UNION ALL
SELECT 'FILM.annee', COUNT(DISTINCT annee) FROM FILM
UNION ALL
SELECT 'FILM.titre', COUNT(DISTINCT titre) FROM FILM
UNION ALL
SELECT 'FILM.duree', COUNT(DISTINCT duree) FROM FILM;

PROMPT
PROMPT --- Distribution de GENRE

SELECT genre, COUNT(*) AS nb FROM FILM GROUP BY genre ORDER BY nb DESC;

-- ============================================================
-- PARTIE C : Création des index B-TREE
-- ============================================================

PROMPT
PROMPT === PARTIE C : Creation des index B-TREE ===

PROMPT
PROMPT --- Creation B-TREE sur GENRE
CREATE INDEX idx_btree_genre ON FILM(genre);

PROMPT
PROMPT --- Creation B-TREE sur ANNEE
CREATE INDEX idx_btree_annee ON FILM(annee);

PROMPT
PROMPT --- Creation B-TREE sur TITRE
CREATE INDEX idx_btree_titre ON FILM(titre);

PROMPT
PROMPT --- Creation B-TREE sur DUREE
CREATE INDEX idx_btree_duree ON FILM(duree);

EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);

PROMPT
PROMPT --- Taille des index B-TREE

SELECT 
    i.index_name,
    i.table_name,
    i.index_type,
    i.distinct_keys AS cardinalite,
    i.num_rows,
    i.leaf_blocks AS blocs_feuilles,
    s.bytes/1024 AS taille_ko
FROM user_indexes i
LEFT JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.index_name LIKE 'IDX_BTREE%'
ORDER BY i.distinct_keys;

-- ============================================================
-- PARTIE D : Création des index BITMAP
-- ============================================================

-- Deux index sur la même colonne : le second doit être INVISIBLE (ORA-01408 sinon).
-- La session accepte les index invisibles, pour que les hints puissent les choisir.
ALTER SESSION SET OPTIMIZER_USE_INVISIBLE_INDEXES = TRUE;

PROMPT
PROMPT === PARTIE D : Creation des index BITMAP ===

PROMPT
PROMPT --- Creation BITMAP sur GENRE
CREATE BITMAP INDEX bmp_genre ON FILM(genre) INVISIBLE;

PROMPT
PROMPT --- Creation BITMAP sur ANNEE
CREATE BITMAP INDEX bmp_annee ON FILM(annee) INVISIBLE;

PROMPT
PROMPT --- Creation BITMAP sur TITRE (forte cardinalite - deconseille)
CREATE BITMAP INDEX bmp_titre ON FILM(titre) INVISIBLE;

PROMPT
PROMPT --- Creation BITMAP sur DUREE
CREATE BITMAP INDEX bmp_duree ON FILM(duree) INVISIBLE;

EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);

PROMPT
PROMPT --- Taille des index BITMAP

SELECT 
    i.index_name,
    i.table_name,
    i.index_type,
    i.distinct_keys AS cardinalite,
    i.num_rows,
    i.leaf_blocks AS blocs_feuilles,
    s.bytes/1024 AS taille_ko
FROM user_indexes i
LEFT JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.index_name LIKE 'BMP%'
ORDER BY i.distinct_keys;

-- ============================================================
-- PARTIE E : Tableau comparatif B-TREE vs BITMAP
-- ============================================================

PROMPT
PROMPT === PARTIE E : Tableau comparatif B-TREE vs BITMAP ===

SELECT 
    SUBSTR(i.index_name, 5) AS index_nom,
    i.index_type,
    i.table_name,
    i.distinct_keys AS cardinalite,
    s.blocks AS blocs,
    s.bytes/1024 AS taille_ko,
    ROUND(s.bytes / NULLIF(i.num_rows, 0), 2) AS octets_par_tuple
FROM user_indexes i
LEFT JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.index_name LIKE 'IDX_BTREE%' OR i.index_name LIKE 'BMP%'
ORDER BY 
    CASE 
        WHEN i.index_name LIKE '%GENRE%' THEN 1
        WHEN i.index_name LIKE '%ANNEE%' THEN 2
        WHEN i.index_name LIKE '%DUREE%' THEN 3
        WHEN i.index_name LIKE '%TITRE%' THEN 4
    END,
    i.index_type;

-- ============================================================
-- PARTIE F : Comparaison des plans d'exécution
-- ============================================================

PROMPT
PROMPT === PARTIE F : Plans execution avec B-TREE vs BITMAP ===

-- Test F.1 : Sélection sur GENRE avec B-TREE
PROMPT
PROMPT --- Test F.1 : GENRE avec B-TREE

EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM idx_btree_genre) */ * FROM FILM WHERE genre = 'Action';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.2 : Sélection sur GENRE avec BITMAP
PROMPT
PROMPT --- Test F.2 : GENRE avec BITMAP

EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM bmp_genre) */ * FROM FILM WHERE genre = 'Action';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.3 : Sélection sur ANNEE avec B-TREE
PROMPT
PROMPT --- Test F.3 : ANNEE avec B-TREE

EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM idx_btree_annee) */ * FROM FILM WHERE annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.4 : Sélection sur ANNEE avec BITMAP
PROMPT
PROMPT --- Test F.4 : ANNEE avec BITMAP

EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM bmp_annee) */ * FROM FILM WHERE annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.5 : Sélection sur TITRE avec B-TREE (haute cardinalité)
PROMPT
PROMPT --- Test F.5 : TITRE avec B-TREE

EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM idx_btree_titre) */ * FROM FILM WHERE titre = 'FILM_000001_20251227';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.6 : Sélection sur TITRE avec BITMAP (haute cardinalité)
PROMPT
PROMPT --- Test F.6 : TITRE avec BITMAP

EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM bmp_titre) */ * FROM FILM WHERE titre = 'FILM_000001_20251227';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE G : Opérations BITMAP AND/OR
-- ============================================================

PROMPT
PROMPT === PARTIE G : Operations BITMAP AND/OR ===

-- Test G.1 : BITMAP AND
PROMPT
PROMPT --- Test G.1 : BITMAP AND (genre AND annee)

EXPLAIN PLAN FOR 
SELECT /*+ INDEX_COMBINE(FILM bmp_genre bmp_annee) */ * 
FROM FILM WHERE genre = 'Action' AND annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.2 : BITMAP OR
PROMPT
PROMPT --- Test G.2 : BITMAP OR (genre OR annee)

EXPLAIN PLAN FOR 
SELECT /*+ INDEX_COMBINE(FILM bmp_genre bmp_annee) */ * 
FROM FILM WHERE genre = 'Action' OR annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.3 : Sans hint - choix automatique pour AND
PROMPT
PROMPT --- Test G.3 : AND sans hint

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.4 : Sans hint - choix automatique pour OR
PROMPT
PROMPT --- Test G.4 : OR sans hint

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' OR annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE H : Statistiques d'exécution réelles
-- ============================================================

PROMPT
PROMPT === PARTIE H : Statistiques reelles ===

SET AUTOTRACE ON STATISTICS

PROMPT
PROMPT --- Test H.1 : B-TREE sur genre
SELECT /*+ INDEX(FILM idx_btree_genre) */ COUNT(*) FROM FILM WHERE genre = 'Action';

PROMPT
PROMPT --- Test H.2 : BITMAP sur genre
SELECT /*+ INDEX(FILM bmp_genre) */ COUNT(*) FROM FILM WHERE genre = 'Action';

PROMPT
PROMPT --- Test H.3 : BITMAP AND
SELECT /*+ INDEX_COMBINE(FILM bmp_genre bmp_annee) */ COUNT(*) 
FROM FILM WHERE genre = 'Action' AND annee = 2000;

SET AUTOTRACE OFF

-- ============================================================
-- PARTIE I : Nettoyage - Rétablir les index standards
-- ============================================================

PROMPT
PROMPT === PARTIE I : Nettoyage ===

BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_titre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_duree'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_titre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_duree'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

ALTER SESSION SET OPTIMIZER_USE_INVISIBLE_INDEXES = FALSE;

-- Recréer les index standards
CREATE INDEX idx_film_annee ON FILM(annee);
CREATE INDEX idx_film_genre ON FILM(genre);
CREATE INDEX idx_film_titre ON FILM(titre);

EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);

PROMPT
PROMPT ============================================================
PROMPT   FIN DU TEST 2 CORRIGE
PROMPT ============================================================
