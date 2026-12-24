-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- TEST 2 COMPLET : Comparaison B-TREE vs BITMAP
-- ============================================================

SET SERVEROUTPUT ON;
SET LINESIZE 200;
SET PAGESIZE 100;

PROMPT ============================================================
PROMPT   TEST 2 : COMPARAISON INDEX B-TREE vs BITMAP
PROMPT ============================================================

-- ============================================================
-- PARTIE A : Préparation - Suppression des anciens index
-- ============================================================
PROMPT
PROMPT === PARTIE A : Suppression des anciens index ===
PROMPT

-- Supprimer les index existants (sauf PK)
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_film_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_film_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_film_titre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_film_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_film_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_film_titre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_acteur_nom'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_acteur_nationalite'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_acteur_nationalite'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

PROMPT Index supprimés.

-- ============================================================
-- PARTIE B : Analyse de la cardinalité des attributs
-- ============================================================
PROMPT
PROMPT === PARTIE B : Analyse de la cardinalité ===
PROMPT

-- Cardinalité de chaque attribut
SELECT 'FILM.genre' AS attribut, COUNT(DISTINCT genre) AS cardinalite FROM FILM
UNION ALL
SELECT 'FILM.annee', COUNT(DISTINCT annee) FROM FILM
UNION ALL
SELECT 'FILM.titre', COUNT(DISTINCT titre) FROM FILM
UNION ALL
SELECT 'FILM.duree', COUNT(DISTINCT duree) FROM FILM
UNION ALL
SELECT 'ACTEUR.nationalite', COUNT(DISTINCT nationalite) FROM ACTEUR
UNION ALL
SELECT 'ACTEUR.nom', COUNT(DISTINCT nom) FROM ACTEUR
ORDER BY 2;

-- Distribution des valeurs pour les attributs à faible cardinalité
PROMPT
PROMPT --- Distribution de GENRE
SELECT genre, COUNT(*) AS nb FROM FILM GROUP BY genre ORDER BY nb DESC;

PROMPT
PROMPT --- Distribution de NATIONALITE
SELECT nationalite, COUNT(*) AS nb FROM ACTEUR GROUP BY nationalite ORDER BY nb DESC;

-- ============================================================
-- PARTIE C : Création et mesure des index B-TREE
-- ============================================================
PROMPT
PROMPT === PARTIE C : Création des index B-TREE ===
PROMPT

-- B-TREE sur GENRE (cardinalité = 10)
PROMPT
PROMPT --- Création B-TREE sur GENRE
CREATE INDEX idx_btree_genre ON FILM(genre);

-- B-TREE sur ANNEE (cardinalité = 54)
PROMPT
PROMPT --- Création B-TREE sur ANNEE
CREATE INDEX idx_btree_annee ON FILM(annee);

-- B-TREE sur TITRE (cardinalité = 10000)
PROMPT
PROMPT --- Création B-TREE sur TITRE
CREATE INDEX idx_btree_titre ON FILM(titre);

-- B-TREE sur DUREE (cardinalité moyenne)
PROMPT
PROMPT --- Création B-TREE sur DUREE
CREATE INDEX idx_btree_duree ON FILM(duree);

-- B-TREE sur NATIONALITE (cardinalité = 10)
PROMPT
PROMPT --- Création B-TREE sur NATIONALITE
CREATE INDEX idx_btree_nationalite ON ACTEUR(nationalite);

-- B-TREE sur NOM (cardinalité = 10000)
PROMPT
PROMPT --- Création B-TREE sur NOM
CREATE INDEX idx_btree_nom ON ACTEUR(nom);

-- Calculer les statistiques
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'ACTEUR', CASCADE => TRUE);

-- Mesurer la taille des index B-TREE
PROMPT
PROMPT --- Taille des index B-TREE
SELECT 
    i.index_name,
    i.table_name,
    i.distinct_keys AS cardinalite,
    i.num_rows,
    i.leaf_blocks AS blocs_feuilles,
    s.blocks AS blocs_totaux,
    s.bytes/1024 AS taille_ko
FROM user_indexes i
JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.index_name LIKE 'IDX_BTREE%'
ORDER BY i.distinct_keys;

-- ============================================================
-- PARTIE D : Création et mesure des index BITMAP
-- ============================================================

-- Deux index sur la même colonne : le second doit être INVISIBLE (ORA-01408 sinon).
-- La session accepte les index invisibles, pour que les hints puissent les choisir.
ALTER SESSION SET OPTIMIZER_USE_INVISIBLE_INDEXES = TRUE;
PROMPT
PROMPT === PARTIE D : Création des index BITMAP ===
PROMPT

-- BITMAP sur GENRE (cardinalité = 10)
PROMPT
PROMPT --- Création BITMAP sur GENRE
CREATE BITMAP INDEX bmp_genre ON FILM(genre) INVISIBLE;

-- BITMAP sur ANNEE (cardinalité = 54)
PROMPT
PROMPT --- Création BITMAP sur ANNEE
CREATE BITMAP INDEX bmp_annee ON FILM(annee) INVISIBLE;

-- BITMAP sur TITRE (cardinalité = 10000) - ATTENTION : déconseillé !
PROMPT
PROMPT --- Création BITMAP sur TITRE (forte cardinalité - déconseillé)
CREATE BITMAP INDEX bmp_titre ON FILM(titre) INVISIBLE;

-- BITMAP sur DUREE
PROMPT
PROMPT --- Création BITMAP sur DUREE
CREATE BITMAP INDEX bmp_duree ON FILM(duree) INVISIBLE;

-- BITMAP sur NATIONALITE (cardinalité = 10)
PROMPT
PROMPT --- Création BITMAP sur NATIONALITE
CREATE BITMAP INDEX bmp_nationalite ON ACTEUR(nationalite) INVISIBLE;

-- BITMAP sur NOM (cardinalité = 10000) - déconseillé !
PROMPT
PROMPT --- Création BITMAP sur NOM (forte cardinalité - déconseillé)
CREATE BITMAP INDEX bmp_nom ON ACTEUR(nom) INVISIBLE;

-- Calculer les statistiques
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'ACTEUR', CASCADE => TRUE);

-- Mesurer la taille des index BITMAP
PROMPT
PROMPT --- Taille des index BITMAP
SELECT 
    i.index_name,
    i.table_name,
    i.distinct_keys AS cardinalite,
    i.num_rows,
    i.leaf_blocks AS blocs_feuilles,
    s.blocks AS blocs_totaux,
    s.bytes/1024 AS taille_ko
FROM user_indexes i
JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.index_name LIKE 'BMP%'
ORDER BY i.distinct_keys;

-- ============================================================
-- PARTIE E : Tableau comparatif B-TREE vs BITMAP
-- ============================================================
PROMPT
PROMPT === PARTIE E : Tableau comparatif B-TREE vs BITMAP ===
PROMPT

SELECT 
    SUBSTR(i.index_name, 5) AS index_nom,
    i.index_type,
    i.table_name,
    i.distinct_keys AS cardinalite,
    s.blocks AS blocs,
    s.bytes/1024 AS taille_ko,
    ROUND(s.bytes / NULLIF(i.num_rows, 0), 2) AS octets_par_tuple
FROM user_indexes i
JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.index_name LIKE 'IDX_BTREE%' OR i.index_name LIKE 'BMP%'
ORDER BY 
    CASE 
        WHEN i.index_name LIKE '%GENRE%' THEN 1
        WHEN i.index_name LIKE '%NATIONALITE%' THEN 2
        WHEN i.index_name LIKE '%ANNEE%' THEN 3
        WHEN i.index_name LIKE '%DUREE%' THEN 4
        WHEN i.index_name LIKE '%TITRE%' THEN 5
        WHEN i.index_name LIKE '%NOM%' THEN 6
    END,
    i.index_type;

-- ============================================================
-- PARTIE F : Comparaison des plans d'exécution
-- ============================================================
PROMPT
PROMPT === PARTIE F : Plans d'exécution avec B-TREE vs BITMAP ===
PROMPT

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

-- Test F.5 : Sélection sur TITRE avec B-TREE
PROMPT
PROMPT --- Test F.5 : TITRE avec B-TREE
EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM idx_btree_titre) */ * FROM FILM WHERE titre = 'FILM_000001_20251227';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.6 : Sélection sur TITRE avec BITMAP
PROMPT
PROMPT --- Test F.6 : TITRE avec BITMAP
EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM bmp_titre) */ * FROM FILM WHERE titre = 'FILM_000001_20251227';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE G : Opérations combinées (BITMAP AND / OR)
-- ============================================================
PROMPT
PROMPT === PARTIE G : Opérations combinées ===
PROMPT

-- Test G.1 : AND avec BITMAP
PROMPT
PROMPT --- Test G.1 : genre = 'Action' AND annee = 2000 avec BITMAP
EXPLAIN PLAN FOR 
SELECT /*+ INDEX_COMBINE(FILM bmp_genre bmp_annee) */ * 
FROM FILM WHERE genre = 'Action' AND annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.2 : OR avec BITMAP
PROMPT
PROMPT --- Test G.2 : genre = 'Action' OR annee = 2000 avec BITMAP
EXPLAIN PLAN FOR 
SELECT /*+ INDEX_COMBINE(FILM bmp_genre bmp_annee) */ * 
FROM FILM WHERE genre = 'Action' OR annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.3 : AND avec B-TREE
PROMPT
PROMPT --- Test G.3 : genre = 'Action' AND annee = 2000 avec B-TREE
EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM idx_btree_genre) INDEX(FILM idx_btree_annee) */ * 
FROM FILM WHERE genre = 'Action' AND annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.4 : Combinaison complexe avec BITMAP
PROMPT
PROMPT --- Test G.4 : (genre = 'Action' OR genre = 'Comedie') AND annee BETWEEN 2000 AND 2010
EXPLAIN PLAN FOR 
SELECT * FROM FILM 
WHERE (genre = 'Action' OR genre = 'Comedie') AND annee BETWEEN 2000 AND 2010;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE H : Statistiques d'exécution réelles
-- ============================================================
PROMPT
PROMPT === PARTIE H : Statistiques d'exécution réelles ===
PROMPT

SET AUTOTRACE ON STATISTICS;

-- Test H.1 : GENRE avec B-TREE
PROMPT
PROMPT --- Test H.1 : GENRE avec B-TREE
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ INDEX(FILM idx_btree_genre) */ COUNT(*) FROM FILM WHERE genre = 'Action';

-- Test H.2 : GENRE avec BITMAP
PROMPT
PROMPT --- Test H.2 : GENRE avec BITMAP
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ INDEX(FILM bmp_genre) */ COUNT(*) FROM FILM WHERE genre = 'Action';

-- Test H.3 : AND avec B-TREE
PROMPT
PROMPT --- Test H.3 : AND avec B-TREE
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ INDEX(FILM idx_btree_annee) */ COUNT(*) FROM FILM WHERE genre = 'Action' AND annee = 2000;

-- Test H.4 : AND avec BITMAP
PROMPT
PROMPT --- Test H.4 : AND avec BITMAP
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ INDEX_COMBINE(FILM bmp_genre bmp_annee) */ COUNT(*) FROM FILM WHERE genre = 'Action' AND annee = 2000;

SET AUTOTRACE OFF;

-- ============================================================
-- PARTIE I : Nettoyage et recréation des index standards
-- ============================================================
PROMPT
PROMPT === PARTIE I : Nettoyage ===
PROMPT

-- Supprimer les index de test
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_titre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_duree'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_nationalite'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_btree_nom'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_titre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_duree'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_nationalite'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_nom'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

ALTER SESSION SET OPTIMIZER_USE_INVISIBLE_INDEXES = FALSE;

-- Recréer les index standards
CREATE INDEX idx_film_annee ON FILM(annee);
CREATE INDEX idx_film_genre ON FILM(genre);
CREATE INDEX idx_film_titre ON FILM(titre);
CREATE INDEX idx_acteur_nom ON ACTEUR(nom);

EXEC DBMS_STATS.GATHER_SCHEMA_STATS(NULL, CASCADE => TRUE);

PROMPT
PROMPT ============================================================
PROMPT   FIN DU TEST 2 COMPLET
PROMPT ============================================================
