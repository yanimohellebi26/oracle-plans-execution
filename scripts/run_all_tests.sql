-- ============================================================
-- Exécute tous les tests du TP et enregistre les résultats
-- ============================================================
-- À lancer depuis la racine du dépôt, après @scripts/00_master_init.sql :
--   SQL> @scripts/run_all_tests.sql
-- Le dossier sortie/ doit exister. Avec Docker, ./run_tp.sh fait tout cela seul.

SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100
SET TIMING ON

PROMPT === Test 1 : seuil d'utilisation des index ===
SPOOL sortie/test1_corrige.txt
@scripts/test1_corrige.sql
SPOOL OFF

PROMPT === Test 2 : B-TREE et BITMAP ===
SPOOL sortie/test2_corrige.txt
@scripts/test2_corrige.sql
SPOOL OFF

PROMPT === Test 3 : requêtes multi-critères (AND/OR) ===
SPOOL sortie/test3_corrige.txt
@scripts/test3_corrige.sql
SPOOL OFF

PROMPT === Mesure du seuil et de la taille des index ===
SPOOL sortie/11_mesure_seuil.txt
@scripts/11_mesure_seuil.sql
SPOOL OFF
SPOOL sortie/12_mesure_taille_index.txt
@scripts/12_mesure_taille_index.sql
SPOOL OFF

PROMPT Terminé : résultats dans sortie/
