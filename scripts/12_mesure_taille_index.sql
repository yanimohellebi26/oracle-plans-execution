-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- Script 12 : Mesure de la taille des index B-TREE et BITMAP
-- ============================================================

/*
Répond à la question 2 du TP : construit les deux types d'index sur la même
colonne, l'un après l'autre, et relève le nombre de blocs feuilles.

Oracle refuse deux index visibles sur la même colonne (ORA-01408). Les mesures
se font donc sur une copie de la table, qui ne porte aucun index.

Lignes CSV produites :
  <table>,<colonne>,<lignes>,<valeurs distinctes>,<feuilles B-TREE>,<feuilles BITMAP>
*/

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SET FEEDBACK OFF

DECLARE
    v_lignes   NUMBER;
    v_distinct NUMBER;
    v_btree    NUMBER;
    v_bitmap   NUMBER;

    PROCEDURE supprimer_copie IS
    BEGIN
        EXECUTE IMMEDIATE 'DROP TABLE copie PURGE';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE != -942 THEN RAISE; END IF;
    END;

    FUNCTION feuilles(p_type VARCHAR2, p_colonne VARCHAR2) RETURN NUMBER IS
        v NUMBER;
    BEGIN
        EXECUTE IMMEDIATE 'CREATE ' || p_type || ' INDEX idx_copie ON copie(' || p_colonne || ')';
        SELECT leaf_blocks INTO v FROM user_indexes WHERE index_name = 'IDX_COPIE';
        EXECUTE IMMEDIATE 'DROP INDEX idx_copie';
        RETURN v;
    END;
BEGIN
    FOR c IN (SELECT 'FILM' AS t, 'GENRE' AS col FROM dual UNION ALL
              SELECT 'FILM', 'ANNEE' FROM dual UNION ALL
              SELECT 'FILM', 'DUREE' FROM dual UNION ALL
              SELECT 'ROLE', 'ID_ACTEUR' FROM dual UNION ALL
              SELECT 'ACTEUR', 'NOM' FROM dual UNION ALL
              SELECT 'FILM', 'TITRE' FROM dual) LOOP
        supprimer_copie;
        EXECUTE IMMEDIATE 'CREATE TABLE copie AS SELECT * FROM ' || c.t;
        EXECUTE IMMEDIATE 'SELECT COUNT(*), COUNT(DISTINCT ' || c.col || ') FROM copie'
            INTO v_lignes, v_distinct;
        v_btree := feuilles('', c.col);
        v_bitmap := feuilles('BITMAP', c.col);
        DBMS_OUTPUT.PUT_LINE('CSV,' || c.t || ',' || c.col || ',' || v_lignes || ',' || v_distinct
            || ',' || v_btree || ',' || v_bitmap);
    END LOOP;
    supprimer_copie;
END;
/
