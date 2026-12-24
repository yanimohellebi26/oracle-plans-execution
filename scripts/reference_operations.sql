-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- Référence rapide des opérations de plans d'exécution
-- ============================================================

/*
=============================================================
OPERATIONS D'ACCES AUX TABLES
=============================================================

TABLE ACCESS FULL
    - Balayage séquentiel de toute la table
    - Utilisé quand pas d'index disponible ou non rentable

TABLE ACCESS BY ROWID
    - Accès direct à une ligne via son ROWID
    - Très rapide, utilisé après lecture d'index

TABLE ACCESS CLUSTER
    - Accès via la clé d'un cluster indexé

TABLE ACCESS HASH
    - Accès via la clé d'un cluster par hachage

=============================================================
OPERATIONS SUR LES INDEX
=============================================================

INDEX UNIQUE SCAN
    - Recherche d'une seule valeur dans un index unique
    - Ex: WHERE id = 100

INDEX RANGE SCAN
    - Recherche d'une plage de valeurs
    - Ex: WHERE annee BETWEEN 2000 AND 2010

INDEX FULL SCAN
    - Parcours complet de l'index (ordonné)

INDEX FAST FULL SCAN
    - Parcours complet non ordonné (plus rapide)

INDEX SKIP SCAN
    - Utilisation partielle d'un index composite

AND-EQUAL
    - Intersection de ROWIDs de plusieurs index
    - Ex: WHERE att1 = v1 AND att2 = v2

BITMAP INDEX SINGLE VALUE
    - Lecture d'une entrée bitmap

BITMAP AND / BITMAP OR
    - Opérations logiques sur bitmaps

BITMAP CONVERSION TO ROWIDS
    - Conversion bitmap vers liste de ROWIDs

=============================================================
OPERATIONS DE TRI ET GROUPEMENT
=============================================================

SORT ORDER BY
    - Tri pour ORDER BY

SORT UNIQUE
    - Tri avec élimination des doublons (DISTINCT)

SORT AGGREGATE
    - Calcul de fonction d'agrégat (COUNT, SUM, etc.)

SORT GROUP BY
    - Tri pour GROUP BY

SORT JOIN
    - Tri préparatoire pour MERGE JOIN

=============================================================
OPERATIONS ENSEMBLISTES
=============================================================

UNION-ALL
    - Union sans élimination de doublons

MINUS
    - Différence ensembliste

INTERSECTION
    - Intersection ensembliste

CONCATENATION
    - Union de plusieurs balayages (utilisé avec OR)

=============================================================
OPERATIONS DE JOINTURE
=============================================================

NESTED LOOPS
    - Boucles imbriquées
    - Pour chaque ligne de la table externe, parcours de la table interne
    - Efficace avec index sur la table interne
    - Bon pour petits résultats intermédiaires

HASH JOIN
    - Jointure par hachage
    - Construction d'une table de hachage sur la petite table
    - Parcours de la grande table et correspondance par hachage
    - Efficace pour grandes tables sans index

MERGE JOIN (SORT MERGE)
    - Jointure par tri-fusion
    - Tri des deux tables puis fusion
    - Efficace si données déjà triées
    - Consomme de la mémoire pour le tri

=============================================================
AUTRES OPERATIONS
=============================================================

FILTER
    - Filtrage de lignes (clause WHERE)

VIEW
    - Matérialisation d'une vue

UNION
    - Union avec élimination de doublons

COUNT (STOPKEY)
    - Arrêt après N lignes (ROWNUM, FETCH FIRST)

=============================================================
HINTS (CONSEILS) UTILES
=============================================================

-- Forcer un index
SELECT /*+ INDEX(table nom_index) */ ...

-- Forcer full scan
SELECT /*+ FULL(table) */ ...

-- Forcer nested loops
SELECT /*+ USE_NL(t1 t2) */ ...

-- Forcer hash join
SELECT /*+ USE_HASH(t1 t2) */ ...

-- Forcer merge join
SELECT /*+ USE_MERGE(t1 t2) */ ...

-- Ordre de jointure selon FROM
SELECT /*+ ORDERED */ ...

-- Premier résultat rapide
SELECT /*+ FIRST_ROWS */ ...

-- Tous les résultats
SELECT /*+ ALL_ROWS */ ...

-- Garder en cache
SELECT /*+ CACHE(table) */ ...

-- Ne pas utiliser un index
SELECT /*+ NO_INDEX(table nom_index) */ ...

*/
