-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- TEST 1 : Seuil d'utilisation des index secondaires
-- ============================================================

/*
OBJECTIF : Rechercher le seuil d'utilisation des index secondaires 
           en fonction de la proportion de tuples cherchés.
           
HYPOTHÈSE : Oracle utilise un index secondaire uniquement si la 
            proportion de tuples sélectionnés est inférieure à un 
            certain seuil (généralement entre 5% et 15%).
            Au-delà, un full table scan est plus efficace.
*/

-- Configuration
SET AUTOTRACE ON EXPLAIN;
SET TIMING ON;

-- ============================================================
-- PARTIE A : Détermination du seuil
-- ============================================================

-- Vider les caches avant chaque test
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

-- Compter le nombre total de films et d'années distinctes
SELECT COUNT(*) AS nb_total_films FROM FILM;
SELECT annee, COUNT(*) AS nb_films, 
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM FILM), 2) AS pourcentage
FROM FILM 
GROUP BY annee 
ORDER BY annee;

-- ============================================================
-- Test 1.1 : Sélection d'une seule année (~2% des tuples)
-- Attendu : Utilisation de l'index
-- ============================================================
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

EXPLAIN PLAN FOR
SELECT * FROM FILM WHERE annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- Test 1.2 : Sélection d'une plage d'années (~10% des tuples)
-- ============================================================
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

EXPLAIN PLAN FOR
SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2004;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- Test 1.3 : Sélection d'une plage d'années (~20% des tuples)
-- ============================================================
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

EXPLAIN PLAN FOR
SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2010;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- Test 1.4 : Sélection d'une grande plage (~40% des tuples)
-- Attendu : Full Table Scan
-- ============================================================
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

EXPLAIN PLAN FOR
SELECT * FROM FILM WHERE annee BETWEEN 1990 AND 2010;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- Test 1.5 : Sélection de presque tous les tuples (~80%)
-- Attendu : Full Table Scan
-- ============================================================
ALTER SYSTEM FLUSH BUFFER_CACHE;
ALTER SYSTEM FLUSH SHARED_POOL;

EXPLAIN PLAN FOR
SELECT * FROM FILM WHERE annee BETWEEN 1970 AND 2015;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE B : Variation en fonction de la taille des tuples
-- ============================================================

/*
Pour cette partie, il faut :
1. Modifier la taille du champ commentaire dans 01_creation_tables.sql
2. Recréer la table avec des tailles différentes :
   - VARCHAR2(100)  -> petits tuples
   - VARCHAR2(500)  -> tuples moyens
   - VARCHAR2(2000) -> grands tuples
3. Regénérer les données avec 02_insertion_donnees.sql
4. Recréer les index avec 03_creation_index.sql
5. Refaire les tests ci-dessus
*/

-- Script pour tester avec différentes tailles de commentaire
-- Exécuter ce bloc pour chaque taille testée

-- Afficher la taille moyenne actuelle des tuples
SELECT 
    'FILM' AS table_name,
    AVG(VSIZE(id_film) + VSIZE(titre) + VSIZE(annee) + 
        VSIZE(genre) + VSIZE(duree) + NVL(VSIZE(commentaire), 0)) AS taille_moy_tuple
FROM FILM
WHERE ROWNUM <= 1000;

-- ============================================================
-- Forcer l'utilisation ou non de l'index (hints)
-- ============================================================

-- Forcer l'utilisation de l'index
EXPLAIN PLAN FOR
SELECT /*+ INDEX(FILM idx_film_annee) */ * 
FROM FILM 
WHERE annee BETWEEN 1990 AND 2010;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Forcer le full table scan
EXPLAIN PLAN FOR
SELECT /*+ FULL(FILM) */ * 
FROM FILM 
WHERE annee = 2000;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- Comparaison des coûts
-- ============================================================
SET AUTOTRACE ON STATISTICS;

-- Avec index
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ INDEX(FILM idx_film_annee) */ COUNT(*) FROM FILM WHERE annee = 2000;

-- Sans index (full scan)
ALTER SYSTEM FLUSH BUFFER_CACHE;
SELECT /*+ FULL(FILM) */ COUNT(*) FROM FILM WHERE annee = 2000;

SET AUTOTRACE OFF;
