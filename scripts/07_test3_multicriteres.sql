-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- TEST 3 : Requêtes multi-critères (AND / OR)
-- ============================================================

/*
OBJECTIF : Étudier les plans d'exécution de requêtes multi-critères 
           en présence d'index secondaires sur les attributs utilisés.
           
HYPOTHÈSE : 
- Avec OR : Oracle utilise CONCATENATION ou BITMAP OR
- Avec AND : Oracle utilise AND-EQUAL, BITMAP AND ou un seul index
*/

-- Configuration
SET AUTOTRACE ON EXPLAIN;
SET TIMING ON;
SET LINESIZE 200;

-- ============================================================
-- Vérification des index disponibles
-- ============================================================
SELECT index_name, index_type, column_name
FROM user_indexes i
JOIN user_ind_columns ic USING (index_name)
WHERE i.table_name = 'FILM'
ORDER BY column_name;

-- ============================================================
-- PARTIE A : Requêtes avec OR
-- ============================================================

-- Vider les caches
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

-- ============================================================
-- Test 3.1 : OR avec deux conditions sur des colonnes indexées
-- ============================================================
/*
Requête : SELECT * FROM FILM WHERE annee = 1999 OR titre = 'La piscine'
Index disponibles : idx_film_annee sur annee, idx_film_titre sur titre

Comportement attendu : CONCATENATION de deux INDEX RANGE SCAN
ou BITMAP OR si les index bitmap sont utilisés
*/

EXPLAIN PLAN FOR
SELECT * FROM FILM
WHERE annee = 1999 OR titre = 'FILM_000001_20251227';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- Test 3.2 : OR avec != (négation)
-- ============================================================
/*
Requête de l'énoncé : SELECT * FROM FILM WHERE annee != 1999 OR titre = 'La piscine'
La négation != rend l'utilisation de l'index sur annee moins efficace
*/

ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

EXPLAIN PLAN FOR
SELECT * FROM FILM
WHERE annee != 1999 OR titre = 'FILM_000001_20251227';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- Test 3.3 : OR avec une condition très sélective et une peu sélective
-- ============================================================
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

EXPLAIN PLAN FOR
SELECT * FROM FILM
WHERE genre = 'Action' OR titre = 'FILM_000001_20251227';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE B : Requêtes avec AND
-- ============================================================

-- ============================================================
-- Test 3.4 : AND avec deux conditions sur des colonnes indexées
-- ============================================================
/*
Requête : SELECT * FROM FILM WHERE annee = 1999 AND titre = 'La piscine'
Comportement attendu : AND-EQUAL ou utilisation d'un seul index
(le plus sélectif) suivi d'un filtre
*/

ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

EXPLAIN PLAN FOR
SELECT * FROM FILM
WHERE annee = 1999 AND titre = 'FILM_000001_20251227';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- Test 3.5 : AND avec != (négation)
-- ============================================================
/*
Requête de l'énoncé : SELECT * FROM FILM WHERE annee != 1999 AND titre = 'La piscine'
*/

ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

EXPLAIN PLAN FOR
SELECT * FROM FILM
WHERE annee != 1999 AND titre = 'FILM_000001_20251227';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- Test 3.6 : AND avec conditions sur genre et annee
-- ============================================================
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

EXPLAIN PLAN FOR
SELECT * FROM FILM
WHERE genre = 'Action' AND annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE C : Comparaison avec hints
-- ============================================================

-- ============================================================
-- Test 3.7 : Forcer l'utilisation de différents index
-- ============================================================

-- Utiliser uniquement l'index sur annee
EXPLAIN PLAN FOR
SELECT /*+ INDEX(FILM idx_film_annee) */ * 
FROM FILM
WHERE annee = 1999 AND genre = 'Action';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Utiliser uniquement l'index sur genre
EXPLAIN PLAN FOR
SELECT /*+ INDEX(FILM idx_film_genre) */ * 
FROM FILM
WHERE annee = 1999 AND genre = 'Action';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Forcer le full scan
EXPLAIN PLAN FOR
SELECT /*+ FULL(FILM) */ * 
FROM FILM
WHERE annee = 1999 AND genre = 'Action';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE D : Requêtes complexes avec plusieurs AND et OR
-- ============================================================

-- Test 3.8 : Combinaison complexe
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

EXPLAIN PLAN FOR
SELECT * FROM FILM
WHERE (annee = 1999 OR annee = 2000) AND genre = 'Action';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 3.9 : IN avec index
EXPLAIN PLAN FOR
SELECT * FROM FILM
WHERE annee IN (1999, 2000, 2001);

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test 3.10 : BETWEEN avec AND
EXPLAIN PLAN FOR
SELECT * FROM FILM
WHERE annee BETWEEN 1999 AND 2005 AND genre = 'Comedie';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE E : Statistiques d'exécution
-- ============================================================
SET AUTOTRACE ON STATISTICS;

-- Exécution avec OR
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT COUNT(*) FROM FILM WHERE annee = 1999 OR titre = 'FILM_000001_20251227';

-- Exécution avec AND
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT COUNT(*) FROM FILM WHERE annee = 1999 AND genre = 'Action';

SET AUTOTRACE OFF;
