-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- TEST 3 CORRIGÉ : Requêtes multi-critères (AND/OR)
-- ============================================================

SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100
SET ECHO OFF
SET FEEDBACK ON

PROMPT ============================================================
PROMPT   TEST 3 : REQUETES MULTI-CRITERES (AND/OR)
PROMPT ============================================================

-- ============================================================
-- PARTIE A : Préparation - Création des index BITMAP
-- ============================================================

PROMPT
PROMPT === PARTIE A : Creation des index BITMAP ===

BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_duree'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_film_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX idx_film_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

CREATE BITMAP INDEX bmp_genre ON FILM(genre);
CREATE BITMAP INDEX bmp_annee ON FILM(annee);
CREATE BITMAP INDEX bmp_duree ON FILM(duree);

EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);

PROMPT
PROMPT Index BITMAP crees avec succes.

-- ============================================================
-- PARTIE B : BITMAP AND - Deux critères
-- ============================================================

PROMPT
PROMPT === PARTIE B : BITMAP AND - Deux criteres ===

-- Test B.1 : Genre AND Annee
PROMPT
PROMPT --- Test B.1 : genre = Action AND annee = 2000

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.2 : Genre AND Duree
PROMPT
PROMPT --- Test B.2 : genre = Action AND duree = 120

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND duree = 120;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.3 : Annee AND Duree
PROMPT
PROMPT --- Test B.3 : annee = 2000 AND duree = 120

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee = 2000 AND duree = 120;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE C : BITMAP AND - Trois critères
-- ============================================================

PROMPT
PROMPT === PARTIE C : BITMAP AND - Trois criteres ===

PROMPT
PROMPT --- Test C.1 : genre AND annee AND duree

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2000 AND duree = 120;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE D : BITMAP OR - Deux critères
-- ============================================================

PROMPT
PROMPT === PARTIE D : BITMAP OR - Deux criteres ===

-- Test D.1 : Genre OR Annee
PROMPT
PROMPT --- Test D.1 : genre = Action OR annee = 2000

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' OR annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.2 : Genre OR Duree
PROMPT
PROMPT --- Test D.2 : genre = Action OR duree = 120

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' OR duree = 120;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE E : BITMAP OR - Trois critères
-- ============================================================

PROMPT
PROMPT === PARTIE E : BITMAP OR - Trois criteres ===

PROMPT
PROMPT --- Test E.1 : genre OR annee OR duree

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' OR annee = 2000 OR duree = 120;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE F : Combinaisons mixtes AND/OR
-- ============================================================

PROMPT
PROMPT === PARTIE F : Combinaisons mixtes AND/OR ===

-- Test F.1 : (A AND B) OR C
PROMPT
PROMPT --- Test F.1 : (genre AND annee) OR duree

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE (genre = 'Action' AND annee = 2000) OR duree > 180;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.2 : A AND (B OR C)
PROMPT
PROMPT --- Test F.2 : genre AND (annee OR duree)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND (annee = 2000 OR duree > 180);

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.3 : (A OR B) AND (C OR D)
PROMPT
PROMPT --- Test F.3 : (genre OR annee) AND (duree OR autre annee)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE (genre = 'Action' OR genre = 'Comedie') AND (annee = 2000 OR annee = 2010);

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE G : Comparaison avec hint INDEX_COMBINE
-- ============================================================

PROMPT
PROMPT === PARTIE G : Comparaison avec hint INDEX_COMBINE ===

-- Test G.1 : Sans hint
PROMPT
PROMPT --- Test G.1 : Sans hint (choix optimiseur)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.2 : Avec hint INDEX_COMBINE
PROMPT
PROMPT --- Test G.2 : Avec hint INDEX_COMBINE

EXPLAIN PLAN FOR 
SELECT /*+ INDEX_COMBINE(FILM bmp_genre bmp_annee) */ * 
FROM FILM WHERE genre = 'Action' AND annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.3 : Forcer un seul index
PROMPT
PROMPT --- Test G.3 : Forcer un seul index

EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM bmp_genre) */ * 
FROM FILM WHERE genre = 'Action' AND annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.4 : Forcer FULL scan
PROMPT
PROMPT --- Test G.4 : Forcer FULL TABLE SCAN

EXPLAIN PLAN FOR 
SELECT /*+ FULL(FILM) */ * 
FROM FILM WHERE genre = 'Action' AND annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE H : Analyse des cardinalités estimées vs réelles
-- ============================================================

PROMPT
PROMPT === PARTIE H : Cardinalites estimees vs reelles ===

-- Test H.1 : Cardinalité réelle pour AND
PROMPT
PROMPT --- Test H.1 : Cardinalite reelle pour AND

SELECT 'genre=Action' AS condition, COUNT(*) AS nb_tuples FROM FILM WHERE genre = 'Action'
UNION ALL
SELECT 'annee=2000', COUNT(*) FROM FILM WHERE annee = 2000
UNION ALL
SELECT 'genre=Action AND annee=2000', COUNT(*) FROM FILM WHERE genre = 'Action' AND annee = 2000
UNION ALL
SELECT 'duree=120', COUNT(*) FROM FILM WHERE duree = 120
UNION ALL
SELECT 'genre AND annee AND duree=120', COUNT(*) FROM FILM WHERE genre = 'Action' AND annee = 2000 AND duree = 120;

-- Test H.2 : Cardinalité réelle pour OR
PROMPT
PROMPT --- Test H.2 : Cardinalite reelle pour OR

SELECT 'genre=Action OR annee=2000' AS condition, COUNT(*) AS nb_tuples FROM FILM WHERE genre = 'Action' OR annee = 2000
UNION ALL
SELECT 'genre=Action OR genre=Comedie', COUNT(*) FROM FILM WHERE genre = 'Action' OR genre = 'Comedie';

-- ============================================================
-- PARTIE I : Statistiques d'exécution réelles
-- ============================================================

PROMPT
PROMPT === PARTIE I : Statistiques execution reelles ===

SET AUTOTRACE ON STATISTICS

PROMPT
PROMPT --- Test I.1 : BITMAP AND deux criteres
SELECT COUNT(*) FROM FILM WHERE genre = 'Action' AND annee = 2000;

PROMPT
PROMPT --- Test I.2 : BITMAP AND trois criteres
SELECT COUNT(*) FROM FILM WHERE genre = 'Action' AND annee = 2000 AND duree = 120;

PROMPT
PROMPT --- Test I.3 : BITMAP OR deux criteres
SELECT COUNT(*) FROM FILM WHERE genre = 'Action' OR annee = 2000;

PROMPT
PROMPT --- Test I.4 : Combinaison mixte
SELECT COUNT(*) FROM FILM WHERE (genre = 'Action' AND annee = 2000) OR duree > 180;

SET AUTOTRACE OFF

-- ============================================================
-- PARTIE J : Sélectivité et choix de l'optimiseur
-- ============================================================

PROMPT
PROMPT === PARTIE J : Selectivite et choix optimiseur ===

-- Test J.1 : Très sélectif
PROMPT
PROMPT --- Test J.1 : Tres selectif (peu de resultats)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2020 AND duree = 150;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test J.2 : Peu sélectif
PROMPT
PROMPT --- Test J.2 : Peu selectif (beaucoup de resultats)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' OR annee BETWEEN 2000 AND 2020;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test J.3 : NOT - négation
PROMPT
PROMPT --- Test J.3 : NOT (negation)

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND NOT (annee = 2000);

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE K : Requêtes avec IN
-- ============================================================

PROMPT
PROMPT === PARTIE K : Requetes avec IN ===

-- Test K.1 : IN équivalent à OR
PROMPT
PROMPT --- Test K.1 : IN sur genre

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre IN ('Action', 'Comedie', 'Drame');

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test K.2 : IN sur plusieurs colonnes
PROMPT
PROMPT --- Test K.2 : IN sur genre et annee

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre IN ('Action', 'Comedie') AND annee IN (2000, 2010, 2020);

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE L : Nettoyage
-- ============================================================

PROMPT
PROMPT === PARTIE L : Nettoyage ===

BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_genre'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_annee'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP INDEX bmp_duree'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- Recréer les index standards
CREATE INDEX idx_film_annee ON FILM(annee);
CREATE INDEX idx_film_genre ON FILM(genre);

EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);

PROMPT
PROMPT ============================================================
PROMPT   FIN DU TEST 3 CORRIGE
PROMPT ============================================================
