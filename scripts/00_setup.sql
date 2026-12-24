-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- Script 0 : Configuration initiale
-- ============================================================

-- Activer l'affichage du temps d'exécution
SET TIMING ON;

-- Calculer les statistiques sur toutes les tables et index du schéma courant
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(NULL, CASCADE => TRUE);

-- Mode d'optimisation basé sur le coût
ALTER SESSION SET OPTIMIZER_MODE = CHOOSE;

-- ============================================================
-- Commandes AUTOTRACE
-- ============================================================
-- SET AUTOTRACE OFF              -- Aucun rapport (défaut)
-- SET AUTOTRACE TRACEONLY        -- Plan sans résultat de requête
-- SET AUTOTRACE ON EXPLAIN       -- Plan d'exécution sans statistiques
-- SET AUTOTRACE ON STATISTICS    -- Statistiques sans plan
-- SET AUTOTRACE ON               -- Plan + Statistiques + Résultat

-- ============================================================
-- Vider les caches (à exécuter avant chaque test)
-- ============================================================
-- ALTER SYSTEM FLUSH BUFFER_CACHE;
-- ALTER SYSTEM FLUSH SHARED_POOL;
