-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- Script : Vues système et statistiques détaillées
-- ============================================================

-- Configuration
SET LINESIZE 200;
SET PAGESIZE 100;

-- ============================================================
-- V$SQL : Requêtes en cache
-- ============================================================

-- Dernières requêtes exécutées sur la table FILM
SELECT sql_id, executions, elapsed_time/1000000 AS temps_sec, 
       cpu_time/1000000 AS cpu_sec, disk_reads, buffer_gets,
       SUBSTR(sql_text, 1, 100) AS requete
FROM v$sql
WHERE UPPER(sql_text) LIKE '%FILM%'
AND sql_text NOT LIKE '%v$sql%'
ORDER BY last_active_time DESC
FETCH FIRST 20 ROWS ONLY;

-- ============================================================
-- V$SQLAREA : Statistiques agrégées
-- ============================================================
SELECT sql_id, executions, 
       ROUND(elapsed_time/executions/1000, 2) AS temps_moy_ms,
       disk_reads, buffer_gets,
       SUBSTR(sql_fulltext, 1, 80) AS requete
FROM v$sqlarea
WHERE UPPER(sql_fulltext) LIKE '%FILM%'
AND sql_fulltext NOT LIKE '%v$sqlarea%'
ORDER BY elapsed_time DESC
FETCH FIRST 10 ROWS ONLY;

-- ============================================================
-- V$BH : Buffer cache - objets en mémoire
-- ============================================================
SELECT o.object_name, o.object_type, COUNT(*) AS blocs_en_cache
FROM v$bh b
JOIN user_objects o ON b.objd = o.data_object_id
WHERE o.object_name IN ('FILM', 'ACTEUR', 'ROLE')
   OR o.object_name IN (SELECT index_name FROM user_indexes WHERE table_name IN ('FILM', 'ACTEUR', 'ROLE'))
GROUP BY o.object_name, o.object_type
ORDER BY blocs_en_cache DESC;

-- ============================================================
-- V$DB_OBJECT_CACHE : Objets en shared pool
-- ============================================================
SELECT name, type, loads, executions, kept
FROM v$db_object_cache
WHERE owner = USER
AND name IN ('FILM', 'ACTEUR', 'ROLE')
ORDER BY executions DESC;

-- ============================================================
-- V$PGASTAT : Statistiques PGA
-- ============================================================
SELECT name, value, unit
FROM v$pgastat
WHERE name IN (
    'aggregate PGA target parameter',
    'aggregate PGA auto target',
    'total PGA inuse',
    'total PGA allocated',
    'maximum PGA allocated',
    'total freeable PGA memory',
    'PGA memory freed back to OS',
    'over allocation count'
);

-- ============================================================
-- Paramètres de l'optimiseur
-- ============================================================
SELECT name, value, description
FROM v$parameter
WHERE name LIKE '%optim%'
   OR name LIKE '%index%cost%'
   OR name LIKE '%db_file_multiblock%'
ORDER BY name;

-- ============================================================
-- Statistiques d'attente (pour analyser les I/O)
-- ============================================================
SELECT event, total_waits, time_waited_micro/1000000 AS temps_sec
FROM v$system_event
WHERE event LIKE '%db file%'
   OR event LIKE '%log file%'
ORDER BY time_waited_micro DESC
FETCH FIRST 10 ROWS ONLY;
