-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- TEST 4 : Plans d'exécution des jointures
-- ============================================================

/*
OBJECTIF : Étudier les différents algorithmes de jointure utilisés
           par Oracle : NESTED LOOPS, MERGE JOIN, HASH JOIN
*/

-- Configuration
SET AUTOTRACE ON EXPLAIN;
SET TIMING ON;
SET LINESIZE 200;

-- ============================================================
-- PARTIE A : NESTED LOOPS
-- ============================================================

/*
NESTED LOOPS est utilisé quand :
- Une table est petite et l'autre a un index sur la colonne de jointure
- Accès par index efficace sur la table interne
*/

-- Vider les caches
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

-- Test 4.1 : Jointure simple entre ACTEUR et ROLE
EXPLAIN PLAN FOR
SELECT A.nom, A.prenom, R.nom_role
FROM ACTEUR A, ROLE R
WHERE A.id_acteur = R.id_acteur
AND A.id_acteur = 100;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 4.2 : Forcer NESTED LOOPS
EXPLAIN PLAN FOR
SELECT /*+ USE_NL(A R) */ A.nom, A.prenom, R.nom_role
FROM ACTEUR A, ROLE R
WHERE A.id_acteur = R.id_acteur;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE B : HASH JOIN
-- ============================================================

/*
HASH JOIN est utilisé quand :
- Les deux tables sont volumineuses
- Pas d'index sur les colonnes de jointure
- Jointure d'équi-jointure (=)
*/

ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

-- Test 4.3 : Jointure sans restriction (favorise HASH JOIN)
EXPLAIN PLAN FOR
SELECT F.titre, R.nom_role
FROM FILM F, ROLE R
WHERE F.id_film = R.id_film;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 4.4 : Forcer HASH JOIN
EXPLAIN PLAN FOR
SELECT /*+ USE_HASH(A R) */ A.nom, R.nom_role
FROM ACTEUR A, ROLE R
WHERE A.id_acteur = R.id_acteur;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE C : MERGE JOIN (SORT-MERGE)
-- ============================================================

/*
MERGE JOIN est utilisé quand :
- Les données sont déjà triées
- Jointure sur des plages de valeurs
- Efficace sur de grandes tables avec index cluster
*/

ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

-- Test 4.5 : Forcer MERGE JOIN
EXPLAIN PLAN FOR
SELECT /*+ USE_MERGE(A R) */ A.nom, R.nom_role
FROM ACTEUR A, ROLE R
WHERE A.id_acteur = R.id_acteur;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE D : Jointure à 3 tables
-- ============================================================

ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

-- Test 4.6 : Jointure FILM - ROLE - ACTEUR
EXPLAIN PLAN FOR
SELECT F.titre, A.nom, R.nom_role
FROM FILM F, ROLE R, ACTEUR A
WHERE F.id_film = R.id_film
AND R.id_acteur = A.id_acteur
AND F.annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 4.7 : Forcer l'ordre de jointure avec ORDERED
EXPLAIN PLAN FOR
SELECT /*+ ORDERED */ F.titre, A.nom, R.nom_role
FROM FILM F, ROLE R, ACTEUR A
WHERE F.id_film = R.id_film
AND R.id_acteur = A.id_acteur
AND F.annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 4.8 : Ordre de jointure différent
EXPLAIN PLAN FOR
SELECT /*+ ORDERED */ A.nom, R.nom_role, F.titre
FROM ACTEUR A, ROLE R, FILM F
WHERE A.id_acteur = R.id_acteur
AND R.id_film = F.id_film
AND A.nom = 'NOM_000100';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE E : Comparaison des coûts
-- ============================================================

SET AUTOTRACE ON STATISTICS;

-- Avec NESTED LOOPS
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ USE_NL(A R) */ COUNT(*)
FROM ACTEUR A, ROLE R
WHERE A.id_acteur = R.id_acteur;

-- Avec HASH JOIN
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ USE_HASH(A R) */ COUNT(*)
FROM ACTEUR A, ROLE R
WHERE A.id_acteur = R.id_acteur;

-- Avec MERGE JOIN
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ USE_MERGE(A R) */ COUNT(*)
FROM ACTEUR A, ROLE R
WHERE A.id_acteur = R.id_acteur;

SET AUTOTRACE OFF;

-- ============================================================
-- PARTIE F : Jointure avec sous-requête
-- ============================================================

EXPLAIN PLAN FOR
SELECT F.titre, F.annee
FROM FILM F
WHERE F.id_film IN (
    SELECT R.id_film
    FROM ROLE R
    WHERE R.id_acteur = 100
);

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Équivalent avec jointure
EXPLAIN PLAN FOR
SELECT DISTINCT F.titre, F.annee
FROM FILM F, ROLE R
WHERE F.id_film = R.id_film
AND R.id_acteur = 100;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);
