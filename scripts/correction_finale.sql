-- ============================================================
-- SCRIPT FINAL : Correction complète des index et re-test
-- ============================================================

SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100

PROMPT ========== CORRECTION COMPLETE DES INDEX ==========

-- 1. Nettoyer tous les index
PROMPT === NETTOYAGE COMPLET ===
BEGIN 
    FOR idx IN (SELECT index_name FROM user_indexes WHERE table_name = 'FILM'
                AND uniqueness = 'NONUNIQUE') LOOP
        BEGIN
            EXECUTE IMMEDIATE 'DROP INDEX ' || idx.index_name;
            DBMS_OUTPUT.PUT_LINE('Index ' || idx.index_name || ' supprimé');
        EXCEPTION
            WHEN OTHERS THEN
                DBMS_OUTPUT.PUT_LINE('Erreur suppression ' || idx.index_name || ': ' || SQLERRM);
        END;
    END LOOP;
END;
/

-- 2. Recréer les index avec noms simples
PROMPT === RECREATION INDEX STANDARDS ===
CREATE INDEX ix_genre ON FILM(genre);
CREATE INDEX ix_annee ON FILM(annee);
CREATE INDEX ix_duree ON FILM(duree);

PROMPT === CREATION INDEX COMPOSITES ===
CREATE INDEX ix_genre_annee ON FILM(genre, annee);
CREATE INDEX ix_annee_genre ON FILM(annee, genre);
CREATE INDEX ix_trois_cols ON FILM(genre, annee, duree);

PROMPT === CREATION INDEX FONCTION ===
CREATE INDEX ix_upper_titre ON FILM(UPPER(titre));

-- 3. Mise à jour forcée des statistiques
PROMPT === MISE A JOUR STATISTIQUES ===
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE, METHOD_OPT => 'FOR ALL COLUMNS SIZE 254');

-- 4. Vérification des index créés
PROMPT === VERIFICATION INDEX ===
SELECT 
    index_name,
    index_type,
    status,
    visibility,
    num_rows,
    leaf_blocks
FROM user_indexes 
WHERE table_name = 'FILM'
ORDER BY index_name;

-- 5. Tests avec nouveaux index
PROMPT === TEST 1 : INDEX SIMPLE ===

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT === TEST 2 : INDEX COMPOSITE ===

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT === TEST 3 : AVEC HINT ===

EXPLAIN PLAN FOR 
SELECT /*+ INDEX(FILM ix_genre_annee) */ * FROM FILM WHERE genre = 'Action' AND annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT === TEST 4 : SKIP SCAN ===

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE annee = 2000;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT === TEST 5 : INDEX FONCTION ===

EXPLAIN PLAN FOR 
SELECT * FROM FILM WHERE UPPER(titre) = 'FILM_000001_20251227';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- 6. Tests de performance réels
PROMPT === TESTS DE PERFORMANCE ===
SET AUTOTRACE ON STATISTICS

SELECT COUNT(*) FROM FILM WHERE genre = 'Action';
SELECT COUNT(*) FROM FILM WHERE genre = 'Action' AND annee = 2000;
SELECT /*+ INDEX(FILM ix_genre_annee) */ COUNT(*) FROM FILM WHERE genre = 'Action' AND annee = 2000;

SET AUTOTRACE OFF

PROMPT ========== TESTS TERMINES ==========
