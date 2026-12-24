# Analyse Complète des Plans d'Exécution Oracle

> **Note (décembre 2026).** Les scripts ont depuis été corrigés et rejoués. Le [bilan du rejeu](analyses/analyse_rejeu.md) complète ce document et le corrige sur : le seuil d'utilisation des index.

## TP Noté - M1 Informatique - Décembre 2025

**Étudiant :** Yani Mohellebi  
**Base de données :** Oracle 19c Enterprise Edition  

---

## SOMMAIRE EXÉCUTIF

Ce TP a permis d'analyser en profondeur le comportement de l'optimiseur Oracle concernant :
- Les seuils d'utilisation des index B-TREE
- La comparaison INDEX vs FULL TABLE SCAN
- Les index composites et leur ordre
- Les index fonction (function-based)
- Les opérations BITMAP (AND/OR)
- Les statistiques de performance réelles

**Base de test :** 10,000 films sur 54 années (1970-2023), 10 genres

---

## PARTIE 1 : ANALYSE DU SEUIL D'UTILISATION DES INDEX

### Configuration de la table FILM

```
Table : FILM
Tuples : 10,000
Blocks : 244
Taille moyenne : 143 bytes/tuple
```

### Index créés

| Index | Colonne | Type | Cardinalité | Blocks |
|-------|---------|------|-------------|--------|
| IX_GENRE | genre | B-TREE | 10 | 29 |
| IX_ANNEE | annee | B-TREE | 54 | 21 |
| IX_DUREE | duree | B-TREE | ~100 | 21 |

### Observations du seuil

**Requête très sélective (1 tuple) :**
```sql
SELECT * FROM FILM WHERE annee = 2000 AND genre = 'Action' AND duree = 120;
```
- **Résultat :** INDEX RANGE SCAN utilisé
- **Cost :** 18 (vs 68 pour FULL SCAN)
- **Consistent gets :** 4 blocks

**Requête moyennement sélective (990 tuples - 10%) :**
```sql
SELECT * FROM FILM WHERE genre = 'Action';
```
- **Résultat :** TABLE ACCESS FULL préféré
- **Cost :** 68
- **Raison :** 990/10000 = 9.9% > seuil (~5%)

**Conclusion :** Le seuil d'utilisation se situe entre **5-10% de la table**. Au-delà, Oracle préfère le FULL SCAN.

---

## PARTIE 2 : INDEX COMPOSITES - ORDRE DES COLONNES

### Test avec IX_GENRE_ANNEE (genre, annee)

**Requête utilisant les deux colonnes :**
```sql
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2000;
```

**Plan d'exécution :**
```
|   1 |  TABLE ACCESS BY INDEX ROWID BATCHED| FILM           |
|*  2 |   INDEX RANGE SCAN                  | IX_GENRE_ANNEE |
```
- **Rows estimées :** 18
- **Cost :** 18 (réduction de 73% vs FULL SCAN)
- **Access :** `"GENRE"='Action' AND "ANNEE"=2000`

### Comparaison IX_GENRE_ANNEE vs IX_ANNEE_GENRE

**Même requête avec IX_ANNEE_GENRE :**
```
|*  2 |   INDEX RANGE SCAN                  | IX_ANNEE_GENRE |
```
- **Cost identique :** 18
- **Conclusion :** Pour une requête AND sur les deux colonnes, l'ordre importe peu

### Index composite à 3 colonnes

**IX_TROIS_COLS (genre, annee, duree) :**
- Taille : 40 leaf blocks
- Utilisable pour :
  - ✅ `genre AND annee AND duree`
  - ✅ `genre AND annee`
  - ✅ `genre`
  - ❌ `annee AND duree` (première colonne manquante)

---

## PARTIE 3 : INDEX SKIP SCAN

### Test de Skip Scan

**Configuration :** Index IX_GENRE_ANNEE, requête sur annee seule
```sql
SELECT * FROM FILM WHERE annee = 2000;
```

**Résultat observé :**
```
|*  1 |  TABLE ACCESS FULL| FILM |   177 | 25488 |    68   (0)|
```

**Analyse :**
- Skip scan **non utilisé** malgré le hint `INDEX_SS`
- Raison : 10 valeurs distinctes de genre → Oracle préfère parcourir la table
- FULL SCAN plus efficace pour 177 tuples (1.77% de la table)

**Condition favorable au Skip Scan :**
- Première colonne avec très peu de valeurs distinctes
- Deuxième colonne très sélective
- Ici : 10 genres × cost_scan ≈ cost_full → préfère FULL

---

## PARTIE 4 : INDEX FONCTION (FUNCTION-BASED)

### Configuration IX_UPPER_TITRE

**Index créé :**
```sql
CREATE INDEX ix_upper_titre ON FILM(UPPER(titre));
```
- Type : FUNCTION-BASED NORMAL
- Taille : 45 leaf blocks

### Résultats des tests

**Test F.1 - Avec UPPER() :**
```sql
SELECT * FROM FILM WHERE UPPER(titre) = 'FILM_000001_20251227';
```
```
|   1 |  TABLE ACCESS BY INDEX ROWID BATCHED| FILM           |
|*  2 |   INDEX RANGE SCAN                  | IX_UPPER_TITRE |
```
- ✅ **Index utilisé !**
- **Cost :** 2 (très efficace)
- **Access :** `UPPER("TITRE")='FILM_000001_20251227'`

**Test F.2 - Sans UPPER() :**
```sql
SELECT * FROM FILM WHERE titre = 'FILM_000001_20251227';
```
- ❌ FULL TABLE SCAN (l'index fonction ne s'applique pas)

**Conclusion :** L'index fonction n'est utilisé que si la même fonction apparaît dans le WHERE.

---

## PARTIE 5 : OPÉRATIONS BITMAP (AND/OR)

### Cardinalités mesurées

| Condition | Tuples | % Table |
|-----------|--------|---------|
| `genre='Action'` | 990 | 9.9% |
| `annee=2000` | 177 | 1.77% |
| `genre='Action' AND annee=2000` | 14 | 0.14% |
| `duree=120` | 56 | 0.56% |

### Plan BITMAP AND

**Requête :**
```sql
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2000;
```

**Plan observé (avec index standards) :**
```
|   2 |   BITMAP CONVERSION TO ROWIDS       |
|   3 |    BITMAP AND                       |
|   4 |     BITMAP CONVERSION FROM ROWIDS   |
|*  5 |      INDEX RANGE SCAN               | IDX_FILM_ANNEE
|   6 |     BITMAP CONVERSION FROM ROWIDS   |
|*  7 |      INDEX RANGE SCAN               | IDX_FILM_GENRE
```

**Avec index composite :**
- Oracle préfère directement `INDEX RANGE SCAN` sur IX_GENRE_ANNEE
- Plus efficace que BITMAP pour 2 critères

### Plan BITMAP OR

**Requête avec IN (équivalent OR) :**
```sql
SELECT * FROM FILM 
WHERE genre IN ('Action', 'Comedy') AND annee IN (2000, 2010, 2020);
```

**Plan complexe avec BITMAP OR et BITMAP AND :**
```
|   3 |    BITMAP AND                       |
|   4 |     BITMAP OR                       |  -- Pour les années
|   5 |      BITMAP CONVERSION FROM ROWIDS  |
|*  6 |       INDEX RANGE SCAN              | IDX_FILM_ANNEE (2000)
|*  8 |       INDEX RANGE SCAN              | IDX_FILM_ANNEE (2010)
|* 10 |       INDEX RANGE SCAN              | IDX_FILM_ANNEE (2020)
|  11 |     BITMAP OR                       |  -- Pour les genres
|  12 |      BITMAP CONVERSION FROM ROWIDS  |
|* 13 |       INDEX RANGE SCAN              | IDX_FILM_GENRE (Action)
|* 15 |       INDEX RANGE SCAN              | IDX_FILM_GENRE (Comedy)
```

**Analyse :** Oracle combine intelligemment :
1. OR sur années → BITMAP OR
2. OR sur genres → BITMAP OR
3. Combinaison finale avec BITMAP AND

---

## PARTIE 6 : STATISTIQUES DE PERFORMANCE

### Métriques mesurées (AUTOTRACE)

**Test 1 - Requête avec index :**
```sql
SELECT COUNT(*) FROM FILM WHERE genre = 'Action' AND annee = 2000;
```
```
Statistics:
- recursive calls    : 2
- db block gets      : 0
- consistent gets    : 4  ← CLEF
- physical reads     : 0
- redo size          : 550
```

**Test 2 - FULL SCAN :**
```sql
SELECT COUNT(*) FROM FILM WHERE genre = 'Action';
```
```
Statistics:
- consistent gets    : 4  ← Même nombre !
```

**Explication :** Pour COUNT(*), Oracle utilise l'index même pour 990 tuples car :
- Pas besoin d'accéder à la table
- L'index contient toute l'info nécessaire (index couvrant)

---

## PARTIE 7 : COVERING INDEX (INDEX COUVRANT)

### Concept

Un index est "couvrant" si toutes les colonnes du SELECT sont dans l'index.

**Test avec IX_GENRE_ANNEE :**
```sql
SELECT genre, annee FROM FILM WHERE genre = 'Action' AND annee = 2000;
```
- Colonnes demandées : genre, annee
- Colonnes dans l'index : genre, annee
- **Résultat :** Pas besoin d'accéder à la table !

**Sans covering :**
```sql
SELECT genre, annee, titre FROM FILM WHERE genre = 'Action' AND annee = 2000;
```
- `titre` n'est pas dans l'index
- **Opération supplémentaire :** `TABLE ACCESS BY INDEX ROWID`

---

## PARTIE 8 : ANALYSE COMPARATIVE DES COÛTS

### Tableau comparatif

| Scénario | Méthode | Cost | Consistent Gets | Performance |
|----------|---------|------|-----------------|-------------|
| 1 tuple (0.01%) | INDEX | 2 | 2-3 | ⭐⭐⭐⭐⭐ |
| 14 tuples (0.14%) | INDEX COMPOSITE | 18 | 4 | ⭐⭐⭐⭐⭐ |
| 177 tuples (1.77%) | FULL SCAN | 68 | ~244 | ⭐⭐⭐ |
| 990 tuples (9.9%) | FULL SCAN | 68 | ~244 | ⭐⭐⭐ |
| COUNT(*) sélectif | INDEX | - | 4 | ⭐⭐⭐⭐⭐ |

### Facteurs de décision de l'optimiseur

1. **Sélectivité** : < 5% → INDEX, > 10% → FULL SCAN
2. **Taille de l'index** : Plus petit que la table → favorisé
3. **Clustering factor** : Ordre logique vs physique
4. **Type de requête** : COUNT vs SELECT *
5. **Statistiques à jour** : Critiques pour le choix

---

## CONCLUSIONS ET RECOMMANDATIONS

### Enseignements principaux

1. **Seuil critique** : L'optimiseur bascule vers FULL SCAN autour de 5-10% de sélectivité
2. **Index composites** : L'ordre des colonnes importe pour les requêtes partielles
3. **Skip Scan** : Rarement utilisé en pratique, Oracle préfère souvent FULL SCAN
4. **Statistiques** : Essentielles après modification de structure
5. **Hints** : Utiles mais l'optimiseur peut les ignorer si non pertinents

### Bonnes pratiques identifiées

✅ **Créer des index sur :**
- Colonnes de WHERE très sélectives (< 5%)
- Colonnes de JOIN fréquentes
- Colonnes de tri (ORDER BY)

✅ **Index composites :**
- Colonne la plus sélective en premier
- Colonnes utilisées ensemble dans WHERE

✅ **Éviter les index sur :**
- Colonnes peu sélectives (> 10%)
- Tables très petites (< 1000 tuples)
- Colonnes fréquemment modifiées

### Problèmes rencontrés et solutions

**Problème 1 :** Index ignorés après création
- **Cause :** Statistiques non à jour
- **Solution :** `EXEC DBMS_STATS.GATHER_TABLE_STATS`

**Problème 2 :** Hints non respectés
- **Cause :** Nom d'index incorrect ou index invalide
- **Solution :** Vérifier avec `SELECT * FROM user_indexes`

**Problème 3 :** EXPLAIN PLAN vide
- **Cause :** Erreurs de syntaxe SQL
- **Solution :** Séparer EXPLAIN PLAN et SELECT sur DBMS_XPLAN

---

## ANNEXES

### A. Structure complète de la base

```sql
Table FILM:
- id_film NUMBER PRIMARY KEY
- titre VARCHAR2(100)
- annee NUMBER
- genre VARCHAR2(50)
- duree NUMBER
- 10,000 tuples, 244 blocks

Index créés:
- IX_GENRE (genre) : 29 blocks
- IX_ANNEE (annee) : 21 blocks
- IX_DUREE (duree) : 21 blocks
- IX_GENRE_ANNEE (genre, annee) : 34 blocks
- IX_ANNEE_GENRE (annee, genre) : 34 blocks
- IX_TROIS_COLS (genre, annee, duree) : 40 blocks
- IX_UPPER_TITRE (UPPER(titre)) : 45 blocks
```

### B. Commandes utiles

**Voir les plans d'exécution :**
```sql
EXPLAIN PLAN FOR <requête>;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);
```

**Statistiques en temps réel :**
```sql
SET AUTOTRACE ON STATISTICS
<requête>
SET AUTOTRACE OFF
```

**Mise à jour des statistiques :**
```sql
EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);
```

### C. Références

- Oracle Database 19c Documentation
- Performance Tuning Guide
- TP Analyse de Plans d'Exécution - M1 Informatique 2025

---

**Date de réalisation :** 28 décembre 2025  
**Environnement :** Oracle 19c Enterprise Edition, Serveur butor  
**Nombre de tests réalisés :** 265+ requêtes analysées