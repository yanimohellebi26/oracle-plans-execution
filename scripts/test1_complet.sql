-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- TEST 1 COMPLET : Seuil d'utilisation des index secondaires
-- ============================================================

SET SERVEROUTPUT ON;
SET LINESIZE 200;
SET PAGESIZE 100;

PROMPT ============================================================
PROMPT   TEST 1 : SEUIL D'UTILISATION DES INDEX SECONDAIRES
PROMPT ============================================================

-- ============================================================
-- PARTIE A : Distribution des données
-- ============================================================
PROMPT
PROMPT === PARTIE A : Distribution des données ===
PROMPT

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

-- ============================================================
-- PARTIE B : Tests progressifs du seuil (1% à 100%)
-- ============================================================
PROMPT
PROMPT === PARTIE B : Tests progressifs du seuil ===
PROMPT

-- Vider les caches
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

-- Test 1.1 : 1 seule année (~1.8%)
PROMPT
PROMPT --- Test 1.1 : 1 année (~1.8%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 1.2 : 2 années (~3.6%)
PROMPT
PROMPT --- Test 1.2 : 2 années (~3.6%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee IN (2000, 2001);
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 1.3 : 3 années (~5.4%)
PROMPT
PROMPT --- Test 1.3 : 3 années (~5.4%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee IN (2000, 2001, 2002);
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 1.4 : 5 années (~9%)
PROMPT
PROMPT --- Test 1.4 : 5 années (~9%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2004;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 1.5 : 10 années (~18%)
PROMPT
PROMPT --- Test 1.5 : 10 années (~18%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2009;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 1.6 : 15 années (~28%)
PROMPT
PROMPT --- Test 1.6 : 15 années (~28%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2014;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 1.7 : 20 années (~37%)
PROMPT
PROMPT --- Test 1.7 : 20 années (~37%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee BETWEEN 1995 AND 2014;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 1.8 : 30 années (~56%)
PROMPT
PROMPT --- Test 1.8 : 30 années (~56%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee BETWEEN 1985 AND 2014;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 1.9 : 40 années (~74%)
PROMPT
PROMPT --- Test 1.9 : 40 années (~74%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee BETWEEN 1975 AND 2014;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 1.10 : Toutes les années (100%)
PROMPT
PROMPT --- Test 1.10 : Toutes les années (100%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee BETWEEN 1970 AND 2023;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE C : Comparaison avec HINTS (forcer l'index ou le full scan)
-- ============================================================
PROMPT
PROMPT === PARTIE C : Comparaison avec HINTS ===
PROMPT

-- Test C.1 : Forcer l'INDEX pour 1 année
PROMPT
PROMPT --- Test C.1 : INDEX forcé pour 1 année
EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM idx_film_annee) */ * FROM FILM WHERE annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test C.2 : Forcer FULL SCAN pour 1 année
PROMPT
PROMPT --- Test C.2 : FULL SCAN forcé pour 1 année
EXPLAIN PLAN FOR 
SELECT /*+ FULL(FILM) */ * FROM FILM WHERE annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test C.3 : Forcer l'INDEX pour 10 années
PROMPT
PROMPT --- Test C.3 : INDEX forcé pour 10 années
EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM idx_film_annee) */ * FROM FILM WHERE annee BETWEEN 2000 AND 2009;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test C.4 : Forcer FULL SCAN pour 10 années
PROMPT
PROMPT --- Test C.4 : FULL SCAN forcé pour 10 années
EXPLAIN PLAN FOR 
SELECT /*+ FULL(FILM) */ * FROM FILM WHERE annee BETWEEN 2000 AND 2009;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test C.5 : Forcer l'INDEX pour 30 années
PROMPT
PROMPT --- Test C.5 : INDEX forcé pour 30 années
EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM idx_film_annee) */ * FROM FILM WHERE annee BETWEEN 1985 AND 2014;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE D : Tests avec différents types de conditions
-- ============================================================
PROMPT
PROMPT === PARTIE D : Différents types de conditions ===
PROMPT

-- Test D.1 : Égalité
PROMPT
PROMPT --- Test D.1 : Égalité (=)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.2 : Différent
PROMPT
PROMPT --- Test D.2 : Différent (<>)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee <> 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.3 : Supérieur
PROMPT
PROMPT --- Test D.3 : Supérieur (>)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee > 2010;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.4 : Inférieur
PROMPT
PROMPT --- Test D.4 : Inférieur (<)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee < 1980;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.5 : BETWEEN
PROMPT
PROMPT --- Test D.5 : BETWEEN
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2005;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.6 : IN (liste)
PROMPT
PROMPT --- Test D.6 : IN (liste)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee IN (1990, 2000, 2010, 2020);
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.7 : LIKE (sans wildcard au début)
PROMPT
PROMPT --- Test D.7 : LIKE sur titre (sans % au début)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE titre LIKE 'FILM_0001%';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.8 : LIKE (avec wildcard au début)
PROMPT
PROMPT --- Test D.8 : LIKE sur titre (avec % au début)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE titre LIKE '%0001';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.9 : IS NULL
PROMPT
PROMPT --- Test D.9 : IS NULL
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE commentaire IS NULL;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.10 : IS NOT NULL
PROMPT
PROMPT --- Test D.10 : IS NOT NULL
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE commentaire IS NOT NULL;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE E : Tests avec fonctions sur la colonne indexée
-- ============================================================
PROMPT
PROMPT === PARTIE E : Fonctions sur colonnes indexées ===
PROMPT

-- Test E.1 : Fonction UPPER sur colonne indexée
PROMPT
PROMPT --- Test E.1 : UPPER(titre) - Index NON utilisé
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE UPPER(titre) = 'FILM_000001_20251227';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test E.2 : Fonction TO_CHAR sur année
PROMPT
PROMPT --- Test E.2 : TO_CHAR(annee) - Index NON utilisé
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE TO_CHAR(annee) = '2000';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test E.3 : Opération arithmétique
PROMPT
PROMPT --- Test E.3 : annee + 0 - Index NON utilisé
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee + 0 = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test E.4 : Sans fonction (comparaison)
PROMPT
PROMPT --- Test E.4 : Sans fonction (comparaison)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE titre = 'FILM_000001_20251227';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE F : Tests avec SELECT partiel (couverture d'index)
-- ============================================================
PROMPT
PROMPT === PARTIE F : Couverture d'index (SELECT partiel) ===
PROMPT

-- Test F.1 : SELECT * (tous les attributs)
PROMPT
PROMPT --- Test F.1 : SELECT *
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.2 : SELECT uniquement la colonne indexée
PROMPT
PROMPT --- Test F.2 : SELECT annee (colonne indexée uniquement)
EXPLAIN PLAN FOR SELECT annee FROM FILM WHERE annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.3 : SELECT COUNT(*)
PROMPT
PROMPT --- Test F.3 : SELECT COUNT(*)
EXPLAIN PLAN FOR SELECT COUNT(*) FROM FILM WHERE annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.4 : SELECT id_film, annee (index covering possible)
PROMPT
PROMPT --- Test F.4 : SELECT id_film, annee
EXPLAIN PLAN FOR SELECT id_film, annee FROM FILM WHERE annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.5 : SELECT avec ORDER BY sur colonne indexée
PROMPT
PROMPT --- Test F.5 : SELECT avec ORDER BY annee
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2005 ORDER BY annee;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE G : Statistiques d'exécution réelles
-- ============================================================
PROMPT
PROMPT === PARTIE G : Statistiques d'exécution réelles ===
PROMPT

SET AUTOTRACE ON STATISTICS;

-- Test G.1 : 1 année sans hint
PROMPT
PROMPT --- Test G.1 : 1 année sans hint
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT COUNT(*) FROM FILM WHERE annee = 2000;

-- Test G.2 : 1 année avec INDEX forcé
PROMPT
PROMPT --- Test G.2 : 1 année avec INDEX forcé
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ INDEX(FILM idx_film_annee) */ COUNT(*) FROM FILM WHERE annee = 2000;

-- Test G.3 : 1 année avec FULL SCAN forcé
PROMPT
PROMPT --- Test G.3 : 1 année avec FULL SCAN forcé
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ FULL(FILM) */ COUNT(*) FROM FILM WHERE annee = 2000;

-- Test G.4 : 10 années sans hint
PROMPT
PROMPT --- Test G.4 : 10 années sans hint
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT COUNT(*) FROM FILM WHERE annee BETWEEN 2000 AND 2009;

-- Test G.5 : 10 années avec INDEX forcé
PROMPT
PROMPT --- Test G.5 : 10 années avec INDEX forcé
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ INDEX(FILM idx_film_annee) */ COUNT(*) FROM FILM WHERE annee BETWEEN 2000 AND 2009;

-- Test G.6 : 30 années sans hint
PROMPT
PROMPT --- Test G.6 : 30 années sans hint
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT COUNT(*) FROM FILM WHERE annee BETWEEN 1985 AND 2014;

-- Test G.7 : 30 années avec INDEX forcé
PROMPT
PROMPT --- Test G.7 : 30 années avec INDEX forcé
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ INDEX(FILM idx_film_annee) */ COUNT(*) FROM FILM WHERE annee BETWEEN 1985 AND 2014;

SET AUTOTRACE OFF;

-- ============================================================
-- PARTIE H : Test sur l'attribut GENRE (faible cardinalité)
-- ============================================================
PROMPT
PROMPT === PARTIE H : Tests sur GENRE (faible cardinalité = 10 valeurs) ===
PROMPT

-- Test H.1 : 1 genre (~10%)
PROMPT
PROMPT --- Test H.1 : 1 genre (~10%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE genre = 'Action';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test H.2 : 2 genres (~20%)
PROMPT
PROMPT --- Test H.2 : 2 genres (~20%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE genre IN ('Action', 'Comedie');
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test H.3 : 5 genres (~50%)
PROMPT
PROMPT --- Test H.3 : 5 genres (~50%)
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE genre IN ('Action', 'Comedie', 'Drame', 'Horreur', 'Romance');
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test H.4 : Forcer l'index sur genre
PROMPT
PROMPT --- Test H.4 : INDEX forcé sur genre pour 1 genre
EXPLAIN PLAN FOR SELECT /*+ INDEX(FILM idx_film_genre) */ * FROM FILM WHERE genre = 'Action';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE I : Test sur l'attribut TITRE (forte cardinalité)
-- ============================================================
PROMPT
PROMPT === PARTIE I : Tests sur TITRE (forte cardinalité = 10000 valeurs) ===
PROMPT

-- Test I.1 : 1 titre exact
PROMPT
PROMPT --- Test I.1 : 1 titre exact
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE titre = 'FILM_000001_20251227';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test I.2 : LIKE avec préfixe
PROMPT
PROMPT --- Test I.2 : LIKE 'FILM_0001%'
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE titre LIKE 'FILM_0001%';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test I.3 : LIKE avec préfixe plus court
PROMPT
PROMPT --- Test I.3 : LIKE 'FILM_001%'
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE titre LIKE 'FILM_001%';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test I.4 : LIKE avec préfixe très court
PROMPT
PROMPT --- Test I.4 : LIKE 'FILM_00%'
EXPLAIN PLAN FOR SELECT * FROM FILM WHERE titre LIKE 'FILM_00%';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT
PROMPT ============================================================
PROMPT   FIN DU TEST 1 COMPLET
PROMPT ============================================================
