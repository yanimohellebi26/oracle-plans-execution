# TP Noté : Analyse de Plans d'Exécution Oracle
## Guide d'exécution des tests complets

### Résumé des scripts créés

| Script | Contenu | Nombre de tests |
|--------|---------|-----------------|
| `test1_complet.sql` | Seuil d'utilisation des index | ~40 tests |
| `test2_complet.sql` | B-TREE vs BITMAP | ~25 tests |
| `test3_complet.sql` | Requêtes multi-critères (AND/OR) | ~50 tests |
| `test4_avance.sql` | Index composites et avancés | ~25 tests |
| `test5_jointures.sql` | Types de jointures | ~30 tests |
| `test6_aggregations.sql` | GROUP BY et agrégations | ~25 tests |
| `test7_sousrequetes.sql` | Sous-requêtes et vues | ~30 tests |
| `test8_cas_limites.sql` | Cas pathologiques | ~40 tests |

**Total : environ 265 tests**

---

### Exécution

Avec Docker, `./run_tp.sh` lance tout (voir le [README](README.md)).

Sur un serveur Oracle accessible en SSH :

```bash
SERVEUR=utilisateur@machine scripts/transfer_tests.sh
ssh utilisateur@machine
cd tp_oracle
sqlplus utilisateur@base @scripts/00_master_init.sql
ORACLE_CONNEXION=utilisateur@base scripts/run_tests_corrige.sh
```

Les résultats sont dans `tp_oracle/sortie/`. Les scripts des tests 4 à 8 décrits plus bas ne sont pas dans le dépôt.

---

### Contenu détaillé des tests

#### TEST 1 : Seuil d'utilisation des index
- **Partie A** : Distribution des données
- **Partie B** : Tests progressifs (1 an → tous les ans)
- **Partie C** : Comparaison HINT INDEX vs FULL
- **Partie D** : Types de conditions (=, <>, >, <, BETWEEN, IN, LIKE, IS NULL)
- **Partie E** : Fonctions sur colonnes indexées (UPPER, TO_CHAR, calculs)
- **Partie F** : Index covering (SELECT colonne vs SELECT *)
- **Partie G** : Statistiques AUTOTRACE
- **Partie H** : Faible cardinalité (genre - 10 valeurs)
- **Partie I** : Forte cardinalité (titre - 10000 valeurs)

#### TEST 2 : B-TREE vs BITMAP
- **Partie A-B** : Préparation et analyse cardinalité
- **Partie C** : Création index B-TREE
- **Partie D** : Création index BITMAP
- **Partie E** : Tableau comparatif des tailles
- **Partie F** : Comparaison des plans
- **Partie G** : Opérations BITMAP AND/OR
- **Partie H** : Statistiques réelles

#### TEST 3 : Multi-critères (AND/OR)
- **Partie B** : AND simples (5 tests)
- **Partie C** : OR simples (5 tests)
- **Partie D** : Combinaisons AND/OR (5 tests)
- **Partie E** : NOT et négations (5 tests)
- **Partie F** : IN et BETWEEN (5 tests)
- **Partie G** : Jointures avec conditions multiples
- **Partie H** : Forçage avec HINTs
- **Partie I** : Statistiques réelles
- **Partie J** : Cas pathologiques

#### TEST 4 : Index avancés
- Index composites (genre, annee)
- Index Skip Scan
- Index Function-Based
- Index covering
- Index invisible

#### TEST 5 : Jointures
- Nested Loops
- Hash Join
- Sort Merge
- Ordre de jointure (LEADING, ORDERED)
- Types SQL (INNER, LEFT, RIGHT, FULL, CROSS)
- Semi/Anti jointures (EXISTS, NOT EXISTS)

#### TEST 6 : Agrégations
- COUNT, SUM, AVG, MIN, MAX
- GROUP BY simple et multiple
- HAVING
- Méthodes (HASH vs SORT)
- DISTINCT vs GROUP BY

#### TEST 7 : Sous-requêtes
- Scalaires
- IN / NOT IN
- EXISTS / NOT EXISTS
- ANY / ALL
- Inline views
- Vues stockées
- WITH (CTE)

#### TEST 8 : Cas limites
- Valeurs NULL
- Conversions de types
- Expressions arithmétiques
- Patterns LIKE
- ORDER BY et LIMIT
- UNION/INTERSECT/MINUS
- Conditions toujours vraies/fausses
- CASE et DECODE

---

### Points clés à observer

1. **Coût (Cost)** : Plus le coût est bas, plus l'opération est efficace
2. **Opération** : TABLE ACCESS FULL vs INDEX RANGE SCAN vs INDEX FULL SCAN
3. **Cardinalité** : Estimation du nombre de lignes
4. **Bytes** : Estimation de la taille des données
5. **Consistent gets** : Nombre de blocs lus (AUTOTRACE)

### Questions à analyser pour le rapport

1. À partir de quel pourcentage de sélectivité Oracle bascule-t-il vers un FULL SCAN ?
2. Quelle est la différence de taille entre index B-TREE et BITMAP selon la cardinalité ?
3. Comment Oracle combine-t-il les index avec AND et OR ?
4. Quel type de jointure est privilégié selon la taille des tables ?
5. Les index composites sont-ils plus efficaces que les index simples ?
6. Quand Oracle utilise-t-il le Skip Scan ?
7. Pourquoi les fonctions sur colonnes indexées empêchent l'utilisation de l'index ?
