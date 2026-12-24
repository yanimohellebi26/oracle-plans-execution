-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- Script : Variation de la taille des tuples (Test 1 partie B)
-- ============================================================

/*
Ce script permet de recréer la table FILM avec différentes
tailles de l'attribut commentaire pour étudier la variation
du seuil d'utilisation des index.

INSTRUCTIONS :
1. Modifier la variable v_taille_commentaire ci-dessous
2. Exécuter ce script
3. Refaire les tests du script 05_test1_seuil_index.sql
4. Noter les résultats
5. Répéter avec une autre taille
*/

SET SERVEROUTPUT ON;

-- ============================================================
-- CONFIGURATION : Modifier cette valeur pour chaque test
-- ============================================================
-- Tailles recommandées : 100, 500, 1000, 2000
DEFINE taille_commentaire = 500

-- ============================================================
-- Suppression et recréation de la table FILM
-- ============================================================

-- Sauvegarder le nombre de films
DECLARE
    v_nb_films NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb_films FROM FILM;
    DBMS_OUTPUT.PUT_LINE('Nombre de films à recréer: ' || v_nb_films);
END;
/

-- Supprimer les contraintes et la table
DROP TABLE ROLE CASCADE CONSTRAINTS;
DROP TABLE FILM CASCADE CONSTRAINTS;

-- Recréer la table FILM avec la nouvelle taille de commentaire
CREATE TABLE FILM (
    id_film     NUMBER(10) PRIMARY KEY,
    titre       VARCHAR2(200) NOT NULL,
    annee       NUMBER(4),
    genre       VARCHAR2(50),
    duree       NUMBER(5),
    commentaire VARCHAR2(&taille_commentaire)
);

-- Recréer la table ROLE
CREATE TABLE ROLE (
    id_film     NUMBER(10) NOT NULL,
    id_acteur   NUMBER(10) NOT NULL,
    nom_role    VARCHAR2(100),
    CONSTRAINT pk_role PRIMARY KEY (id_film, id_acteur),
    CONSTRAINT fk_role_film FOREIGN KEY (id_film) REFERENCES FILM(id_film),
    CONSTRAINT fk_role_acteur FOREIGN KEY (id_acteur) REFERENCES ACTEUR(id_acteur)
);

-- ============================================================
-- Regénérer les données avec la nouvelle taille
-- ============================================================
EXEC DBMS_RANDOM.SEED(2025);
DECLARE
    v_taille NUMBER := &taille_commentaire;
    v_titre VARCHAR2(200);
    v_commentaire VARCHAR2(2000);
    v_genres CONSTANT VARCHAR2(300) := 'Action,Comedie,Drame,Horreur,Science-Fiction,Romance,Thriller,Animation,Documentaire,Western';
    v_nb_films NUMBER := 10000;  -- Ajuster selon vos besoins
BEGIN
    DBMS_OUTPUT.PUT_LINE('Génération de ' || v_nb_films || ' films avec commentaire de ' || v_taille || ' caractères...');
    
    FOR i IN 1..v_nb_films LOOP
        v_titre := 'FILM_' || LPAD(i, 6, '0') || '_' || '20251227';
        v_commentaire := RPAD('Commentaire du film ' || i || ' ', LEAST(v_taille, 2000), 'X');
        
        INSERT INTO FILM (id_film, titre, annee, genre, duree, commentaire)
        VALUES (
            i,
            v_titre,
            TRUNC(DBMS_RANDOM.VALUE(1970, 2024)),
            TRIM(REGEXP_SUBSTR(v_genres, '[^,]+', 1, MOD(i, 10) + 1)),
            TRUNC(DBMS_RANDOM.VALUE(60, 240)),
            v_commentaire
        );
        
        IF MOD(i, 5000) = 0 THEN
            COMMIT;
            DBMS_OUTPUT.PUT_LINE('Films insérés: ' || i);
        END IF;
    END LOOP;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Total films insérés: ' || v_nb_films);
END;
/

-- Regénérer les rôles
DECLARE
    v_nb_films NUMBER := 10000;
    v_nb_acteurs NUMBER;
    v_acteur_id NUMBER;
    v_compteur NUMBER := 0;
BEGIN
    SELECT COUNT(*) INTO v_nb_acteurs FROM ACTEUR;
    DBMS_OUTPUT.PUT_LINE('Génération des rôles...');
    
    FOR i IN 1..v_nb_films LOOP
        FOR j IN 1..5 LOOP
            v_acteur_id := TRUNC(DBMS_RANDOM.VALUE(1, v_nb_acteurs + 1));
            BEGIN
                INSERT INTO ROLE (id_film, id_acteur, nom_role)
                VALUES (i, v_acteur_id, 'Role_' || j || '_Film_' || i);
                v_compteur := v_compteur + 1;
            EXCEPTION
                WHEN DUP_VAL_ON_INDEX THEN NULL;
            END;
        END LOOP;
        
        IF MOD(i, 5000) = 0 THEN
            COMMIT;
        END IF;
    END LOOP;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Total rôles insérés: ' || v_compteur);
END;
/

-- ============================================================
-- Recréer l'index sur annee
-- ============================================================
CREATE INDEX idx_film_annee ON FILM(annee);
CREATE INDEX idx_film_titre ON FILM(titre);
CREATE INDEX idx_film_genre ON FILM(genre);

-- ============================================================
-- Recalculer les statistiques
-- ============================================================
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'ROLE', CASCADE => TRUE);

-- ============================================================
-- Afficher les nouvelles statistiques
-- ============================================================
SELECT 
    'FILM' AS table_name,
    num_rows AS nb_tuples,
    blocks AS blocs_occupes,
    avg_row_len AS taille_moy_tuple
FROM user_tables
WHERE table_name = 'FILM';

PROMPT ============================================================
PROMPT Configuration terminée avec taille commentaire = &taille_commentaire
PROMPT Vous pouvez maintenant exécuter @scripts/05_test1_seuil_index.sql
PROMPT ============================================================
