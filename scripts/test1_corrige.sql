-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- TEST 1 CORRIGÉ : Seuil d'utilisation des index secondaires
-- ============================================================

SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100
SET ECHO OFF
SET FEEDBACK ON

PROMPT ============================================================
PROMPT   TEST 1 : SEUIL D UTILISATION DES INDEX SECONDAIRES
PROMPT ============================================================

-- ============================================================
-- PARTIE A : Distribution des données
-- ============================================================

PROMPT
PROMPT === PARTIE A : Distribution des donnees ===

-- Nombre total de tuples
SELECT COUNT(*) AS nb_total_films FROM FILM;

-- Distribution par année
SELECT annee, COUNT(*) AS nb_films,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM FILM), 2) AS pourcentage
FROM FILM
GROUP BY annee
ORDER BY annee;

-- Distribution par genre
SELECT genre, COUNT(*) AS nb_films,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM FILM), 2) AS pourcentage
FROM FILM
GROUP BY genre
ORDER BY nb_films DESC;

-- Statistiques de la table
SELECT table_name, num_rows, blocks, avg_row_len
FROM user_tables WHERE table_name = 'FILM';

-- Statistiques des index
SELECT index_name, distinct_keys, clustering_factor, num_rows, leaf_blocks
FROM user_indexes WHERE table_name = 'FILM';

-- ============================================================
-- PARTIE B : Tests progressifs du seuil (1% à 100%)
-- ============================================================

PROMPT
PROMPT === PARTIE B : Tests progressifs du seuil ===

-- Vider les caches
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

-- Test B.1 : 1 seule année (~1.8%)
PROMPT
PROMPT --- Test B.1 : 1 annee (1.8 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.2 : 2 années (~3.6%)
PROMPT
PROMPT --- Test B.2 : 2 annees (3.6 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee IN (2000, 2001);

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.3 : 3 années (~5.4%)
PROMPT
PROMPT --- Test B.3 : 3 annees (5.4 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee IN (2000, 2001, 2002);

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.4 : 5 années (~9%)
PROMPT
PROMPT --- Test B.4 : 5 annees (9 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2004;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.5 : 10 années (~18%)
PROMPT
PROMPT --- Test B.5 : 10 annees (18 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2009;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.6 : 15 années (~28%)
PROMPT
PROMPT --- Test B.6 : 15 annees (28 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2014;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.7 : 20 années (~37%)
PROMPT
PROMPT --- Test B.7 : 20 annees (37 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee BETWEEN 1995 AND 2014;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.8 : 30 années (~56%)
PROMPT
PROMPT --- Test B.8 : 30 annees (56 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee BETWEEN 1985 AND 2014;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.9 : 40 années (~74%)
PROMPT
PROMPT --- Test B.9 : 40 annees (74 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee BETWEEN 1975 AND 2014;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.10 : Toutes les années (100%)
PROMPT
PROMPT --- Test B.10 : Toutes les annees (100 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee BETWEEN 1970 AND 2023;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE C : Comparaison avec HINTS (forcer l'index ou le full scan)
-- ============================================================

PROMPT
PROMPT === PARTIE C : Comparaison avec HINTS ===

-- Test C.1 : Forcer l'INDEX pour 1 année
PROMPT
PROMPT --- Test C.1 : INDEX force pour 1 annee

EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM idx_film_annee) */ * FROM FILM WHERE annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test C.2 : Forcer le FULL SCAN pour 1 année
PROMPT
PROMPT --- Test C.2 : FULL SCAN force pour 1 annee

EXPLAIN PLAN FOR 
SELECT /*+ FULL(FILM) */ * FROM FILM WHERE annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test C.3 : Forcer l'INDEX pour 10 années
PROMPT
PROMPT --- Test C.3 : INDEX force pour 10 annees

EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM idx_film_annee) */ * FROM FILM WHERE annee BETWEEN 2000 AND 2009;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test C.4 : Forcer le FULL SCAN pour 10 années
PROMPT
PROMPT --- Test C.4 : FULL SCAN force pour 10 annees

EXPLAIN PLAN FOR 
SELECT /*+ FULL(FILM) */ * FROM FILM WHERE annee BETWEEN 2000 AND 2009;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE D : Différents types de conditions
-- ============================================================

PROMPT
PROMPT === PARTIE D : Differents types de conditions ===

-- Test D.1 : Égalité (=)
PROMPT
PROMPT --- Test D.1 : Egalite (=)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.2 : Différent (<>)
PROMPT
PROMPT --- Test D.2 : Different (<>)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee <> 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.3 : Supérieur (>)
PROMPT
PROMPT --- Test D.3 : Superieur (>)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee > 2015;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.4 : Inférieur (<)
PROMPT
PROMPT --- Test D.4 : Inferieur (<)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee < 1980;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.5 : BETWEEN
PROMPT
PROMPT --- Test D.5 : BETWEEN

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2005;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.6 : IN
PROMPT
PROMPT --- Test D.6 : IN

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee IN (2000, 2005, 2010, 2015, 2020);

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.7 : LIKE (préfixe)
PROMPT
PROMPT --- Test D.7 : LIKE prefixe sur titre

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE titre LIKE 'FILM_0001%';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.8 : LIKE (suffixe - ne peut pas utiliser index)
PROMPT
PROMPT --- Test D.8 : LIKE suffixe sur titre

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE titre LIKE '%20251227';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE E : Fonctions sur colonnes indexées
-- ============================================================

PROMPT
PROMPT === PARTIE E : Fonctions sur colonnes indexees ===

-- Test E.1 : TO_CHAR sur année
PROMPT
PROMPT --- Test E.1 : TO_CHAR(annee)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE TO_CHAR(annee) = '2000';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test E.2 : Arithmétique sur année
PROMPT
PROMPT --- Test E.2 : annee + 1 = 2001

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee + 1 = 2001;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test E.3 : Sans fonction (comparaison)
PROMPT
PROMPT --- Test E.3 : annee = 2001 - 1

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee = 2001 - 1;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE F : Index covering (éviter l'accès table)
-- ============================================================

PROMPT
PROMPT === PARTIE F : Index covering ===

-- Test F.1 : SELECT * (besoin d'accès table)
PROMPT
PROMPT --- Test F.1 : SELECT *

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.2 : SELECT colonne indexée uniquement
PROMPT
PROMPT --- Test F.2 : SELECT annee (colonne indexee)

EXPLAIN PLAN FOR 
SELECT annee FROM FILM WHERE annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.3 : COUNT(*)
PROMPT
PROMPT --- Test F.3 : COUNT(*)

EXPLAIN PLAN FOR 
SELECT COUNT(*) FROM FILM WHERE annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE G : Statistiques d'exécution réelles (AUTOTRACE)
-- ============================================================

PROMPT
PROMPT === PARTIE G : Statistiques reelles avec AUTOTRACE ===

SET AUTOTRACE ON STATISTICS

-- Test G.1 : 1 année avec index
PROMPT
PROMPT --- Test G.1 : 1 annee
SELECT COUNT(*) FROM FILM WHERE annee = 2000;

-- Test G.2 : 10 années
PROMPT
PROMPT --- Test G.2 : 10 annees
SELECT COUNT(*) FROM FILM WHERE annee BETWEEN 2000 AND 2009;

-- Test G.3 : 30 années
PROMPT
PROMPT --- Test G.3 : 30 annees
SELECT COUNT(*) FROM FILM WHERE annee BETWEEN 1985 AND 2014;

-- Test G.4 : Toutes les années
PROMPT
PROMPT --- Test G.4 : Toutes les annees
SELECT COUNT(*) FROM FILM WHERE annee >= 1970;

SET AUTOTRACE OFF

-- ============================================================
-- PARTIE H : Tests sur GENRE (faible cardinalité = 10)
-- ============================================================

PROMPT
PROMPT === PARTIE H : Tests sur GENRE (cardinalite 10) ===

-- Test H.1 : 1 genre (10%)
PROMPT
PROMPT --- Test H.1 : genre = Action (10 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test H.2 : 2 genres (20%)
PROMPT
PROMPT --- Test H.2 : 2 genres (20 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre IN ('Action', 'Comedie');

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test H.3 : 5 genres (50%)
PROMPT
PROMPT --- Test H.3 : 5 genres (50 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre IN ('Action', 'Comedie', 'Drame', 'Thriller', 'Horreur');

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE I : Tests sur TITRE (forte cardinalité = 10000)
-- ============================================================

PROMPT
PROMPT === PARTIE I : Tests sur TITRE (cardinalite 10000) ===

-- Test I.1 : 1 titre (0.01%)
PROMPT
PROMPT --- Test I.1 : titre = X (0.01 pourcent)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE titre = 'FILM_000001_20251227';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test I.2 : LIKE préfixe court
PROMPT
PROMPT --- Test I.2 : LIKE prefixe court

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE titre LIKE 'FILM_0%';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT
PROMPT ============================================================
PROMPT   FIN DU TEST 1 CORRIGE
PROMPT ============================================================
