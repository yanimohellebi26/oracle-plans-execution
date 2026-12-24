-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- Script 2 : Insertion des données (génération massive)
-- ============================================================

-- Configuration
SET SERVEROUTPUT ON;

-- ============================================================
-- Procédure pour générer des acteurs
-- ============================================================
CREATE OR REPLACE PROCEDURE generer_acteurs(nb_acteurs IN NUMBER) AS
    v_nom VARCHAR2(100);
    v_prenom VARCHAR2(100);
    v_nationalites CONSTANT VARCHAR2(500) := 'Francais,Americain,Anglais,Allemand,Italien,Espagnol,Japonais,Chinois,Indien,Bresilien';
BEGIN
    FOR i IN 1..nb_acteurs LOOP
        v_nom := 'NOM_' || LPAD(i, 6, '0');
        v_prenom := 'PRENOM_' || LPAD(i, 6, '0');
        
        INSERT INTO ACTEUR (id_acteur, nom, prenom, date_naissance, nationalite)
        VALUES (
            i,
            v_nom,
            v_prenom,
            DATE '1950-01-01' + TRUNC(DBMS_RANDOM.VALUE(0, 20000)),
            TRIM(REGEXP_SUBSTR(v_nationalites, '[^,]+', 1, MOD(i, 10) + 1))
        );
        
        IF MOD(i, 10000) = 0 THEN
            COMMIT;
            DBMS_OUTPUT.PUT_LINE('Acteurs insérés: ' || i);
        END IF;
    END LOOP;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Total acteurs insérés: ' || nb_acteurs);
END;
/

-- ============================================================
-- Procédure pour générer des films
-- ============================================================
CREATE OR REPLACE PROCEDURE generer_films(nb_films IN NUMBER, taille_commentaire IN NUMBER DEFAULT 100) AS
    v_titre VARCHAR2(200);
    v_genres CONSTANT VARCHAR2(300) := 'Action,Comedie,Drame,Horreur,Science-Fiction,Romance,Thriller,Animation,Documentaire,Western';
    v_commentaire VARCHAR2(2000);
BEGIN
    FOR i IN 1..nb_films LOOP
        v_titre := 'FILM_' || LPAD(i, 6, '0') || '_' || '20251227';
        
        -- Générer un commentaire de la taille spécifiée
        v_commentaire := RPAD('Commentaire du film ' || i || ' ', LEAST(taille_commentaire, 2000), 'X');
        
        INSERT INTO FILM (id_film, titre, annee, genre, duree, commentaire)
        VALUES (
            i,
            v_titre,
            TRUNC(DBMS_RANDOM.VALUE(1970, 2024)),
            TRIM(REGEXP_SUBSTR(v_genres, '[^,]+', 1, MOD(i, 10) + 1)),
            TRUNC(DBMS_RANDOM.VALUE(60, 240)),
            v_commentaire
        );
        
        IF MOD(i, 10000) = 0 THEN
            COMMIT;
            DBMS_OUTPUT.PUT_LINE('Films insérés: ' || i);
        END IF;
    END LOOP;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Total films insérés: ' || nb_films);
END;
/

-- ============================================================
-- Procédure pour générer des rôles
-- ============================================================
CREATE OR REPLACE PROCEDURE generer_roles(nb_films IN NUMBER, nb_acteurs IN NUMBER, roles_par_film IN NUMBER DEFAULT 5) AS
    v_acteur_id NUMBER;
    v_compteur NUMBER := 0;
BEGIN
    FOR i IN 1..nb_films LOOP
        FOR j IN 1..roles_par_film LOOP
            v_acteur_id := TRUNC(DBMS_RANDOM.VALUE(1, nb_acteurs + 1));
            
            BEGIN
                INSERT INTO ROLE (id_film, id_acteur, nom_role)
                VALUES (i, v_acteur_id, 'Role_' || j || '_Film_' || i);
                v_compteur := v_compteur + 1;
            EXCEPTION
                WHEN DUP_VAL_ON_INDEX THEN
                    NULL; -- Ignorer les doublons
            END;
        END LOOP;
        
        IF MOD(i, 10000) = 0 THEN
            COMMIT;
            DBMS_OUTPUT.PUT_LINE('Rôles générés pour films: ' || i);
        END IF;
    END LOOP;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Total rôles insérés: ' || v_compteur);
END;
/

-- ============================================================
-- Exécution : Générer les données
-- ============================================================
-- Paramètres recommandés pour les tests:
-- - Petite base : 1000 acteurs, 1000 films
-- - Base moyenne : 10000 acteurs, 10000 films
-- - Grande base : 100000 acteurs, 50000 films

-- Graine fixe : deux exécutions donnent les mêmes données.
EXEC DBMS_RANDOM.SEED(2025);
EXEC generer_acteurs(10000);
-- 100 = taille du commentaire. Pas de commentaire en fin de ligne EXEC :
-- SQL*Plus l'inclut dans le bloc PL/SQL, qui ne compile plus (PLS-00103).
EXEC generer_films(10000, 100);
EXEC generer_roles(10000, 10000, 5);

-- ============================================================
-- Calcul des statistiques
-- ============================================================
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'ACTEUR');
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM');
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'ROLE');
