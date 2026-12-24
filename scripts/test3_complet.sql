-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- TEST 3 COMPLET : Requêtes Multi-critères (AND, OR)
-- ============================================================

SET SERVEROUTPUT ON;
SET LINESIZE 200;
SET PAGESIZE 100;

PROMPT ============================================================
PROMPT   TEST 3 : REQUÊTES MULTI-CRITÈRES
PROMPT ============================================================

-- ============================================================
-- PARTIE A : Analyse des index disponibles
-- ============================================================
PROMPT
PROMPT === PARTIE A : Index disponibles ===
PROMPT

SELECT index_name, table_name, column_name, index_type
FROM user_ind_columns NATURAL JOIN user_indexes
ORDER BY table_name, index_name;

-- ============================================================
-- PARTIE B : Requêtes avec AND simples
-- ============================================================
PROMPT
PROMPT === PARTIE B : Requêtes AND simples ===
PROMPT

-- Test B.1 : AND sur deux colonnes indexées - faible cardinalité
PROMPT
PROMPT --- Test B.1 : genre = 'Action' AND annee = 2000
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.2 : AND sur deux colonnes indexées - cardinalités différentes
PROMPT
PROMPT --- Test B.2 : annee = 2000 AND titre LIKE 'FILM_0001%'
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee = 2000 AND titre LIKE 'FILM_0001%';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.3 : AND sur colonne indexée + non indexée
PROMPT
PROMPT --- Test B.3 : genre = 'Action' AND duree > 100
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND duree > 100;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.4 : AND avec trois conditions
PROMPT
PROMPT --- Test B.4 : genre = 'Action' AND annee = 2000 AND duree > 100
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2000 AND duree > 100;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test B.5 : AND avec condition très sélective
PROMPT
PROMPT --- Test B.5 : titre = 'FILM_000001_20251227' AND genre = 'Action'
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE titre = 'FILM_000001_20251227' AND genre = 'Action';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE C : Requêtes avec OR simples
-- ============================================================
PROMPT
PROMPT === PARTIE C : Requêtes OR simples ===
PROMPT

-- Test C.1 : OR sur même colonne
PROMPT
PROMPT --- Test C.1 : genre = 'Action' OR genre = 'Comedie'
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' OR genre = 'Comedie';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test C.2 : OR sur colonnes différentes (toutes indexées)
PROMPT
PROMPT --- Test C.2 : genre = 'Action' OR annee = 2000
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' OR annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test C.3 : OR avec colonne non indexée
PROMPT
PROMPT --- Test C.3 : genre = 'Action' OR duree = 90
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' OR duree = 90;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test C.4 : OR avec trois conditions
PROMPT
PROMPT --- Test C.4 : genre = 'Action' OR annee = 2020 OR titre LIKE 'FILM_0001%'
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' OR annee = 2020 OR titre LIKE 'FILM_0001%';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test C.5 : OR sur valeurs multiples d'une colonne
PROMPT
PROMPT --- Test C.5 : annee = 2000 OR annee = 2010 OR annee = 2020
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee = 2000 OR annee = 2010 OR annee = 2020;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE D : Combinaisons AND et OR
-- ============================================================
PROMPT
PROMPT === PARTIE D : Combinaisons AND et OR ===
PROMPT

-- Test D.1 : (A OR B) AND C
PROMPT
PROMPT --- Test D.1 : (genre = 'Action' OR genre = 'Comedie') AND annee = 2000
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE (genre = 'Action' OR genre = 'Comedie') AND annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.2 : A AND (B OR C)
PROMPT
PROMPT --- Test D.2 : genre = 'Action' AND (annee = 2000 OR annee = 2010)
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND (annee = 2000 OR annee = 2010);
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.3 : (A AND B) OR (C AND D)
PROMPT
PROMPT --- Test D.3 : (genre = 'Action' AND annee = 2000) OR (genre = 'Comedie' AND annee = 2010)
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE (genre = 'Action' AND annee = 2000) OR (genre = 'Comedie' AND annee = 2010);
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.4 : A OR (B AND C)
PROMPT
PROMPT --- Test D.4 : titre LIKE 'FILM_000001%' OR (genre = 'Action' AND annee = 2000)
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE titre LIKE 'FILM_000001%' OR (genre = 'Action' AND annee = 2000);
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test D.5 : Combinaison complexe
PROMPT
PROMPT --- Test D.5 : ((genre = 'Action' OR genre = 'Thriller') AND annee BETWEEN 2000 AND 2010) OR titre LIKE 'FILM_0001%'
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE ((genre = 'Action' OR genre = 'Thriller') AND annee BETWEEN 2000 AND 2010) OR titre LIKE 'FILM_0001%';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE E : Requêtes avec NOT
-- ============================================================
PROMPT
PROMPT === PARTIE E : Requêtes avec NOT ===
PROMPT

-- Test E.1 : NOT sur colonne indexée
PROMPT
PROMPT --- Test E.1 : genre <> 'Action'
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre <> 'Action';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test E.2 : NOT IN
PROMPT
PROMPT --- Test E.2 : genre NOT IN ('Action', 'Comedie')
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre NOT IN ('Action', 'Comedie');
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test E.3 : NOT avec AND
PROMPT
PROMPT --- Test E.3 : genre <> 'Action' AND annee = 2000
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre <> 'Action' AND annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test E.4 : NOT avec OR
PROMPT
PROMPT --- Test E.4 : genre <> 'Action' OR annee = 2000
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre <> 'Action' OR annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test E.5 : NOT LIKE
PROMPT
PROMPT --- Test E.5 : titre NOT LIKE 'FILM_0001%'
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE titre NOT LIKE 'FILM_0001%';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE F : Requêtes avec IN et BETWEEN
-- ============================================================
PROMPT
PROMPT === PARTIE F : Requêtes IN et BETWEEN ===
PROMPT

-- Test F.1 : IN sur colonne faible cardinalité
PROMPT
PROMPT --- Test F.1 : genre IN ('Action', 'Comedie', 'Thriller')
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre IN ('Action', 'Comedie', 'Thriller');
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.2 : IN sur colonne forte cardinalité
PROMPT
PROMPT --- Test F.2 : annee IN (2000, 2005, 2010, 2015, 2020)
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee IN (2000, 2005, 2010, 2015, 2020);
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.3 : BETWEEN sur colonne indexée
PROMPT
PROMPT --- Test F.3 : annee BETWEEN 2000 AND 2010
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee BETWEEN 2000 AND 2010;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.4 : IN + AND
PROMPT
PROMPT --- Test F.4 : genre IN ('Action', 'Comedie') AND annee = 2000
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre IN ('Action', 'Comedie') AND annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test F.5 : BETWEEN + OR
PROMPT
PROMPT --- Test F.5 : (annee BETWEEN 2000 AND 2005) OR (annee BETWEEN 2015 AND 2020)
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE (annee BETWEEN 2000 AND 2005) OR (annee BETWEEN 2015 AND 2020);
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE G : Jointures avec conditions multiples
-- ============================================================
PROMPT
PROMPT === PARTIE G : Jointures avec conditions multiples ===
PROMPT

-- Test G.1 : Jointure simple avec AND
PROMPT
PROMPT --- Test G.1 : Jointure FILM-ROLE avec genre = 'Action' AND annee = 2000
EXPLAIN PLAN FOR 
SELECT F.titre, R.nom_role 
FROM FILM F 
JOIN ROLE R ON F.id_film = R.id_film 
WHERE F.genre = 'Action' AND F.annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.2 : Jointure avec OR
PROMPT
PROMPT --- Test G.2 : Jointure FILM-ROLE avec genre = 'Action' OR annee = 2020
EXPLAIN PLAN FOR 
SELECT F.titre, R.nom_role 
FROM FILM F 
JOIN ROLE R ON F.id_film = R.id_film 
WHERE F.genre = 'Action' OR F.annee = 2020;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.3 : Triple jointure avec conditions multiples
PROMPT
PROMPT --- Test G.3 : Triple jointure FILM-ROLE-ACTEUR avec conditions
EXPLAIN PLAN FOR 
SELECT F.titre, A.nom, R.nom_role 
FROM FILM F 
JOIN ROLE R ON F.id_film = R.id_film 
JOIN ACTEUR A ON R.id_acteur = A.id_acteur
WHERE F.genre = 'Action' AND A.nationalite = 'Francaise';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test G.4 : Jointure avec IN sur les deux tables
PROMPT
PROMPT --- Test G.4 : Jointure avec conditions IN sur deux tables
EXPLAIN PLAN FOR 
SELECT F.titre, A.nom 
FROM FILM F 
JOIN ROLE R ON F.id_film = R.id_film 
JOIN ACTEUR A ON R.id_acteur = A.id_acteur
WHERE F.genre IN ('Action', 'Thriller') AND A.nationalite IN ('Francaise', 'Americaine');
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE H : Forçage des plans avec HINTs
-- ============================================================
PROMPT
PROMPT === PARTIE H : Forçage des plans avec HINTs ===
PROMPT

-- Test H.1 : FULL SCAN forcé malgré conditions sélectives
PROMPT
PROMPT --- Test H.1 : FULL SCAN forcé pour genre = 'Action' AND annee = 2000
EXPLAIN PLAN FOR 
SELECT /*+ FULL(FILM) */ * FROM FILM WHERE genre = 'Action' AND annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test H.2 : INDEX forcé pour OR (normalement FULL SCAN)
PROMPT
PROMPT --- Test H.2 : INDEX_COMBINE forcé pour OR
EXPLAIN PLAN FOR 
SELECT /*+ INDEX_COMBINE(FILM idx_film_genre idx_film_annee) */ * 
FROM FILM WHERE genre = 'Action' OR annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test H.3 : USE_CONCAT pour transformer OR en UNION ALL
PROMPT
PROMPT --- Test H.3 : USE_CONCAT pour genre = 'Action' OR annee = 2000
EXPLAIN PLAN FOR 
SELECT /*+ USE_CONCAT */ * FROM FILM WHERE genre = 'Action' OR annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test H.4 : NO_EXPAND pour éviter la transformation OR
PROMPT
PROMPT --- Test H.4 : NO_EXPAND pour IN
EXPLAIN PLAN FOR 
SELECT /*+ NO_EXPAND */ * FROM FILM WHERE genre IN ('Action', 'Comedie', 'Thriller');
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- PARTIE I : Statistiques d'exécution réelles
-- ============================================================
PROMPT
PROMPT === PARTIE I : Statistiques d'exécution réelles ===
PROMPT

SET AUTOTRACE ON STATISTICS;

-- Test I.1 : AND simple
PROMPT
PROMPT --- Test I.1 : AND - consistent gets
SELECT COUNT(*) FROM FILM WHERE genre = 'Action' AND annee = 2000;

-- Test I.2 : OR simple
PROMPT
PROMPT --- Test I.2 : OR - consistent gets
SELECT COUNT(*) FROM FILM WHERE genre = 'Action' OR annee = 2000;

-- Test I.3 : Combinaison complexe
PROMPT
PROMPT --- Test I.3 : Combinaison complexe - consistent gets
SELECT COUNT(*) FROM FILM WHERE (genre = 'Action' OR genre = 'Comedie') AND annee BETWEEN 2000 AND 2010;

-- Test I.4 : NOT
PROMPT
PROMPT --- Test I.4 : NOT - consistent gets
SELECT COUNT(*) FROM FILM WHERE genre <> 'Action';

-- Test I.5 : Jointure avec AND
PROMPT
PROMPT --- Test I.5 : Jointure avec AND - consistent gets
SELECT COUNT(*) FROM FILM F 
JOIN ROLE R ON F.id_film = R.id_film 
WHERE F.genre = 'Action' AND F.annee = 2000;

SET AUTOTRACE OFF;

-- ============================================================
-- PARTIE J : Cas pathologiques et limites
-- ============================================================
PROMPT
PROMPT === PARTIE J : Cas pathologiques ===
PROMPT

-- Test J.1 : Condition toujours vraie
PROMPT
PROMPT --- Test J.1 : Condition toujours vraie (1=1)
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' OR 1=1;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test J.2 : Condition toujours fausse
PROMPT
PROMPT --- Test J.2 : Condition toujours fausse (1=0)
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND 1=0;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test J.3 : Condition redondante
PROMPT
PROMPT --- Test J.3 : Condition redondante genre = 'Action' AND genre = 'Action'
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND genre = 'Action';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test J.4 : Condition contradictoire
PROMPT
PROMPT --- Test J.4 : Condition contradictoire genre = 'Action' AND genre = 'Comedie'
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND genre = 'Comedie';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test J.5 : OR avec beaucoup de valeurs
PROMPT
PROMPT --- Test J.5 : OR avec 10 valeurs
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee = 1970 OR annee = 1975 OR annee = 1980 OR annee = 1985 OR annee = 1990 
                      OR annee = 1995 OR annee = 2000 OR annee = 2005 OR annee = 2010 OR annee = 2015;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Test J.6 : IN équivalent
PROMPT
PROMPT --- Test J.6 : IN équivalent à J.5
EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee IN (1970, 1975, 1980, 1985, 1990, 1995, 2000, 2005, 2010, 2015);
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT
PROMPT ============================================================
PROMPT   FIN DU TEST 3 COMPLET
PROMPT ============================================================
