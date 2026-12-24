-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- TEST 2 : Comparaison taille index B-TREE vs BITMAP
-- ============================================================

/*
OBJECTIF : Comparer la taille (en nombre de blocs) des index 
           secondaires B-TREE et BITMAP.
           
HYPOTHÈSE : Les index BITMAP sont plus compacts pour les attributs
            à faible cardinalité (peu de valeurs distinctes),
            tandis que les index B-TREE sont plus efficaces pour
            les attributs à forte cardinalité.
*/

-- Configuration
SET LINESIZE 200;
SET PAGESIZE 100;
COLUMN index_name FORMAT A25;
COLUMN table_name FORMAT A15;
COLUMN column_name FORMAT A20;

-- ============================================================
-- PARTIE A : Analyse des index existants
-- ============================================================

-- Comparaison de la taille des index sur la table FILM
SELECT 
    i.index_name,
    i.index_type,
    i.table_name,
    ic.column_name,
    i.distinct_keys AS nb_valeurs_distinctes,
    i.num_rows,
    i.leaf_blocks AS blocs_feuilles,
    s.bytes/1024 AS taille_ko,
    s.blocks AS blocs_alloues
FROM user_indexes i
JOIN user_ind_columns ic ON i.index_name = ic.index_name
JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.table_name = 'FILM'
ORDER BY ic.column_name, i.index_type;

-- ============================================================
-- PARTIE B : Création d'index de test sur différentes colonnes
-- ============================================================

-- Deux index sur la même colonne : le second doit être INVISIBLE (ORA-01408 sinon).
-- La session accepte les index invisibles, pour que les hints puissent les choisir.
ALTER SESSION SET OPTIMIZER_USE_INVISIBLE_INDEXES = TRUE;

-- Les index standards occupent les mêmes colonnes : ils sont recréés à la fin.
BEGIN
    FOR i IN (SELECT index_name FROM user_indexes
              WHERE index_name IN ('IDX_FILM_ANNEE', 'IDX_FILM_GENRE', 'IDX_FILM_TITRE', 'IDX_ACTEUR_NOM')) LOOP
        EXECUTE IMMEDIATE 'DROP INDEX ' || i.index_name;
    END LOOP;
END;
/

-- Supprimer les index de test s'ils existent
BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX idx_test_btree_genre';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX idx_test_bitmap_genre';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX idx_test_btree_annee';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX idx_test_bitmap_annee';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX idx_test_btree_titre';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX idx_test_bitmap_titre';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- ============================================================
-- Test 2.1 : Index sur GENRE (faible cardinalité ~10 valeurs)
-- ============================================================
-- Afficher la cardinalité
SELECT genre, COUNT(*) AS nb_films
FROM FILM
GROUP BY genre
ORDER BY nb_films DESC;

-- Créer index B-TREE sur genre
CREATE INDEX idx_test_btree_genre ON FILM(genre);

-- Créer index BITMAP sur genre
CREATE BITMAP INDEX idx_test_bitmap_genre ON FILM(genre) INVISIBLE;

-- Comparer les tailles
SELECT 
    i.index_name,
    i.index_type,
    i.distinct_keys,
    s.bytes/1024 AS taille_ko,
    s.blocks AS blocs
FROM user_indexes i
JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.index_name LIKE 'IDX_TEST%GENRE'
ORDER BY i.index_type;

-- ============================================================
-- Test 2.2 : Index sur ANNEE (cardinalité moyenne ~50 valeurs)
-- ============================================================
-- Afficher la cardinalité
SELECT COUNT(DISTINCT annee) AS nb_annees_distinctes FROM FILM;

-- Créer index B-TREE sur annee
CREATE INDEX idx_test_btree_annee ON FILM(annee);

-- Créer index BITMAP sur annee
CREATE BITMAP INDEX idx_test_bitmap_annee ON FILM(annee) INVISIBLE;

-- Comparer les tailles
SELECT 
    i.index_name,
    i.index_type,
    i.distinct_keys,
    s.bytes/1024 AS taille_ko,
    s.blocks AS blocs
FROM user_indexes i
JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.index_name LIKE 'IDX_TEST%ANNEE'
ORDER BY i.index_type;

-- ============================================================
-- Test 2.3 : Index sur TITRE (forte cardinalité = nb de films)
-- ============================================================
-- Afficher la cardinalité
SELECT COUNT(DISTINCT titre) AS nb_titres_distincts FROM FILM;

-- Créer index B-TREE sur titre
CREATE INDEX idx_test_btree_titre ON FILM(titre);

-- Créer index BITMAP sur titre (NE PAS FAIRE EN PRODUCTION!)
CREATE BITMAP INDEX idx_test_bitmap_titre ON FILM(titre) INVISIBLE;

-- Comparer les tailles
SELECT 
    i.index_name,
    i.index_type,
    i.distinct_keys,
    s.bytes/1024 AS taille_ko,
    s.blocks AS blocs
FROM user_indexes i
JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.index_name LIKE 'IDX_TEST%TITRE'
ORDER BY i.index_type;

-- ============================================================
-- PARTIE C : Tableau récapitulatif
-- ============================================================
SELECT 
    SUBSTR(i.index_name, INSTR(i.index_name, '_', 1, 3) + 1) AS attribut,
    i.index_type,
    i.distinct_keys AS cardinalite,
    s.bytes/1024 AS taille_ko,
    s.blocks AS blocs,
    ROUND(s.bytes / NULLIF(i.distinct_keys, 0), 2) AS octets_par_valeur
FROM user_indexes i
JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.index_name LIKE 'IDX_TEST%'
ORDER BY 
    CASE SUBSTR(i.index_name, INSTR(i.index_name, '_', 1, 3) + 1)
        WHEN 'GENRE' THEN 1
        WHEN 'ANNEE' THEN 2
        WHEN 'TITRE' THEN 3
    END,
    i.index_type;

-- ============================================================
-- PARTIE D : Test sur ACTEUR (nom avec cardinalité élevée)
-- ============================================================
BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX idx_test_btree_nom';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX idx_test_bitmap_nom';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Cardinalité
SELECT COUNT(DISTINCT nom) AS nb_noms_distincts FROM ACTEUR;

-- Créer les index
CREATE INDEX idx_test_btree_nom ON ACTEUR(nom);
CREATE BITMAP INDEX idx_test_bitmap_nom ON ACTEUR(nom) INVISIBLE;

-- Comparer
SELECT 
    i.index_name,
    i.index_type,
    i.distinct_keys,
    s.bytes/1024 AS taille_ko,
    s.blocks AS blocs
FROM user_indexes i
JOIN user_segments s ON i.index_name = s.segment_name
WHERE i.index_name LIKE 'IDX_TEST%NOM'
ORDER BY i.index_type;

-- ============================================================
-- Nettoyage des index de test
-- ============================================================
DROP INDEX idx_test_btree_genre;
DROP INDEX idx_test_bitmap_genre;
DROP INDEX idx_test_btree_annee;
DROP INDEX idx_test_bitmap_annee;
DROP INDEX idx_test_btree_titre;
DROP INDEX idx_test_bitmap_titre;
DROP INDEX idx_test_btree_nom;
DROP INDEX idx_test_bitmap_nom;

-- Recréer les index standards
CREATE INDEX idx_film_annee ON FILM(annee);
CREATE INDEX idx_film_genre ON FILM(genre);
CREATE INDEX idx_film_titre ON FILM(titre);
CREATE INDEX idx_acteur_nom ON ACTEUR(nom);
ALTER SESSION SET OPTIMIZER_USE_INVISIBLE_INDEXES = FALSE;
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'ACTEUR', CASCADE => TRUE);
