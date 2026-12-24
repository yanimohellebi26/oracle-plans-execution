-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- Script 3 : Création des index
-- ============================================================

-- ============================================================
-- Suppression des index existants (sauf clés primaires)
-- ============================================================
-- Tous les index sauf ceux des clés primaires.
BEGIN
    FOR i IN (SELECT index_name FROM user_indexes
              WHERE table_name IN ('FILM', 'ACTEUR', 'ROLE')
              AND uniqueness = 'NONUNIQUE') LOOP
        EXECUTE IMMEDIATE 'DROP INDEX ' || i.index_name;
    END LOOP;
END;
/

-- ============================================================
-- INDEX SECONDAIRES (B-TREE)
-- ============================================================

-- Index sur l'année du film (pour Test 1 et 3)
CREATE INDEX idx_film_annee ON FILM(annee);

-- Index sur le titre du film (pour Test 3)
CREATE INDEX idx_film_titre ON FILM(titre);

-- Index sur le genre du film (pour Test 2)
CREATE INDEX idx_film_genre ON FILM(genre);

-- Index sur le nom de l'acteur (pour Test 2)
CREATE INDEX idx_acteur_nom ON ACTEUR(nom);

-- Index sur id_acteur dans ROLE (pour les jointures)
CREATE INDEX idx_role_acteur ON ROLE(id_acteur);

-- ============================================================
-- INDEX BITMAP (pour Test 2)
-- ============================================================

-- Oracle refuse deux index visibles sur la même colonne (ORA-01408) : les
-- index BITMAP sont donc créés dans les scripts qui les étudient
-- (06, 12, test2_corrige, test3_corrige), pas ici.

-- ============================================================
-- Recalcul des statistiques après création des index
-- ============================================================
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'ACTEUR', CASCADE => TRUE);
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'ROLE', CASCADE => TRUE);

-- ============================================================
-- Vérification des index créés
-- ============================================================
SELECT index_name, index_type, table_name, uniqueness
FROM user_indexes
WHERE table_name IN ('FILM', 'ACTEUR', 'ROLE')
ORDER BY table_name, index_name;

-- Vérification de la taille des index
SELECT segment_name, segment_type, bytes/1024 AS taille_ko, blocks
FROM user_segments
WHERE segment_type LIKE '%INDEX%'
AND segment_name IN (
    SELECT index_name 
    FROM user_indexes 
    WHERE table_name IN ('FILM', 'ACTEUR', 'ROLE')
)
ORDER BY bytes DESC;
