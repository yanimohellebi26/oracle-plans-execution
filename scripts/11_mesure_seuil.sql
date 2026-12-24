-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- Script 11 : Mesure du seuil d'utilisation d'un index secondaire
-- ============================================================

/*
Répond à la question 1 du TP : à partir de quelle proportion de tuples
l'optimiseur abandonne-t-il l'index, et comment ce seuil varie-t-il avec
la taille des tuples ?

Table MESURE : 10 000 lignes, deux colonnes qui valent chacune 1..10000.
  - cle_dispersee : ordre aléatoire (facteur de regroupement défavorable)
  - cle_groupee   : ordre d'insertion (facteur de regroupement idéal)
« WHERE cle <= n » sélectionne donc exactement n lignes sur 10 000.

Lignes CSV produites :
  seuil,<commentaire>,<cle>,<blocs>,<facteur>,<dernier n avec index>
  cout,<commentaire>,<cle>,<n>,<cout index>,<cout full scan>,<choix>
*/

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SET FEEDBACK OFF

DECLARE
    TYPE liste IS TABLE OF PLS_INTEGER;
    tailles CONSTANT liste := liste(100, 500, 2000);
    paliers CONSTANT liste := liste(10, 25, 50, 75, 100, 150, 200, 300, 500, 750, 1000,
                                    1500, 2000, 3000, 4000, 5000, 7500, 10000);
    cles    CONSTANT SYS.ODCIVARCHAR2LIST := SYS.ODCIVARCHAR2LIST('cle_dispersee', 'cle_groupee');
    v_blocs   NUMBER;
    v_facteur NUMBER;
    v_bas     PLS_INTEGER;
    v_haut    PLS_INTEGER;
    v_milieu  PLS_INTEGER;

    PROCEDURE supprimer IS
    BEGIN
        EXECUTE IMMEDIATE 'DROP TABLE mesure PURGE';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE != -942 THEN RAISE; END IF;
    END;

    PROCEDURE expliquer(p_cle VARCHAR2, p_n PLS_INTEGER, p_hint VARCHAR2) IS
    BEGIN
        DELETE FROM plan_table WHERE statement_id = 'MESURE';
        EXECUTE IMMEDIATE 'EXPLAIN PLAN SET STATEMENT_ID = ''MESURE'' FOR SELECT '
            || p_hint || ' * FROM mesure WHERE ' || p_cle || ' <= ' || p_n;
    END;

    FUNCTION cout(p_cle VARCHAR2, p_n PLS_INTEGER, p_hint VARCHAR2) RETURN NUMBER IS
        v NUMBER;
    BEGIN
        expliquer(p_cle, p_n, p_hint);
        SELECT cost INTO v FROM plan_table WHERE statement_id = 'MESURE' AND id = 0;
        RETURN v;
    END;

    -- Choix de l'optimiseur, sans aucun hint
    FUNCTION utilise_index(p_cle VARCHAR2, p_n PLS_INTEGER) RETURN BOOLEAN IS
        v PLS_INTEGER;
    BEGIN
        expliquer(p_cle, p_n, '');
        SELECT COUNT(*) INTO v FROM plan_table
        WHERE statement_id = 'MESURE' AND operation = 'INDEX';
        RETURN v > 0;
    END;
BEGIN
    FOR t IN 1 .. tailles.COUNT LOOP
        supprimer;
        EXECUTE IMMEDIATE 'CREATE TABLE mesure (cle_groupee NUMBER(5), cle_dispersee NUMBER(5), '
            || 'commentaire VARCHAR2(2000))';
        DBMS_RANDOM.SEED(2025);
        EXECUTE IMMEDIATE 'INSERT INTO mesure SELECT n, ROW_NUMBER() OVER (ORDER BY alea), '
            || 'RPAD(''X'', :taille, ''X'') FROM (SELECT LEVEL AS n, DBMS_RANDOM.VALUE AS alea '
            || 'FROM dual CONNECT BY LEVEL <= 10000) ORDER BY n' USING tailles(t);
        COMMIT;

        FOR c IN 1 .. cles.COUNT LOOP
            EXECUTE IMMEDIATE 'CREATE INDEX idx_mesure_' || c || ' ON mesure(' || cles(c) || ')';
        END LOOP;
        DBMS_STATS.GATHER_TABLE_STATS(NULL, 'MESURE', estimate_percent => 100, cascade => TRUE,
                                      method_opt => 'FOR ALL COLUMNS SIZE 1');
        SELECT blocks INTO v_blocs FROM user_tables WHERE table_name = 'MESURE';

        FOR c IN 1 .. cles.COUNT LOOP
            SELECT clustering_factor INTO v_facteur FROM user_indexes
            WHERE index_name = 'IDX_MESURE_' || c;

            -- Dichotomie : dernier n pour lequel l'optimiseur garde l'index
            v_bas := 0;
            v_haut := 10001;
            WHILE v_haut - v_bas > 1 LOOP
                v_milieu := TRUNC((v_bas + v_haut) / 2);
                IF utilise_index(cles(c), v_milieu) THEN
                    v_bas := v_milieu;
                ELSE
                    v_haut := v_milieu;
                END IF;
            END LOOP;
            DBMS_OUTPUT.PUT_LINE('CSV,seuil,' || tailles(t) || ',' || cles(c) || ',' || v_blocs
                || ',' || v_facteur || ',' || v_bas);

            FOR p IN 1 .. paliers.COUNT LOOP
                DBMS_OUTPUT.PUT_LINE('CSV,cout,' || tailles(t) || ',' || cles(c) || ',' || paliers(p)
                    || ',' || cout(cles(c), paliers(p), '/*+ INDEX(mesure idx_mesure_' || c || ') */')
                    || ',' || cout(cles(c), paliers(p), '/*+ FULL(mesure) */')
                    || ',' || CASE WHEN utilise_index(cles(c), paliers(p)) THEN 'INDEX' ELSE 'FULL' END);
            END LOOP;
        END LOOP;
    END LOOP;
    supprimer;
    DELETE FROM plan_table WHERE statement_id = 'MESURE';
    COMMIT;
END;
/
