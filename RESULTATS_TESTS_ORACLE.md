# Résultats des Tests - TP Analyse de Plans d'Exécution Oracle

> **Note (décembre 2026).** Les scripts ont depuis été corrigés et rejoués. Le [bilan du rejeu](analyses/analyse_rejeu.md) complète ce document et le corrige sur : le seuil (il existe, sous 1,8 %) et la taille des index bitmap.

**Date :** 27 décembre 2025  
**Base de données :** Oracle 19c sur serveur butor  
**Auteur :** Yani Mohellebi

---

## 📊 Configuration de la Base de Données

### Tables créées

| Table | Nb Tuples | Blocs Occupés | Taille Moyenne Tuple |
|-------|-----------|---------------|----------------------|
| **ACTEUR** | 10 000 | 80 | 46 octets |
| **FILM** | 10 000 | 256 | 143 octets (avec commentaire VARCHAR2(500)) |
| **ROLE** | 49 995 | 256 | 25 octets |

### Index créés

| Index | Type | Table | Colonne(s) | Blocs | Cardinalité |
|-------|------|-------|------------|-------|-------------|
| IDX_FILM_ANNEE | B-TREE | FILM | annee | 32 | 54 valeurs distinctes |
| IDX_FILM_GENRE | B-TREE | FILM | genre | 40 | 10 valeurs distinctes |
| IDX_FILM_TITRE | B-TREE | FILM | titre | 56 | 10 000 valeurs distinctes |
| IDX_ACTEUR_NOM | B-TREE | ACTEUR | nom | 40 | 10 000 valeurs distinctes |
| IDX_ROLE_ACTEUR | B-TREE | ROLE | id_acteur | 120 | 9 922 valeurs distinctes |

---

## 🧪 TEST 1 : Seuil d'Utilisation des Index Secondaires

### Objectif
Déterminer à partir de quelle proportion de tuples sélectionnés Oracle abandonne l'utilisation d'un index secondaire au profit d'un parcours séquentiel (Full Table Scan).

### Hypothèse
Oracle utilise un index tant que la proportion de tuples sélectionnés reste inférieure à un seuil (estimé entre 5% et 15%).

### Résultats

| Requête | % Tuples | Rows Estimées | Opération Choisie | Coût |
|---------|----------|---------------|-------------------|------|
| `WHERE annee = 2000` | ~1.8% | 185 | **TABLE ACCESS FULL** | 68 |
| `WHERE annee BETWEEN 2000 AND 2004` | ~11% | 1 125 | **TABLE ACCESS FULL** | 68 |
| `WHERE annee BETWEEN 2000 AND 2010` | ~22% | 2 257 | **TABLE ACCESS FULL** | 68 |
| `WHERE annee BETWEEN 1990 AND 2010` | ~41% | 4 144 | **TABLE ACCESS FULL** | 68 |
| `WHERE annee BETWEEN 1970 AND 2015` | ~86% | 8 676 | **TABLE ACCESS FULL** | 68 |

### Plan d'exécution typique (annee = 2000)

```
Plan hash value: 1232367652

--------------------------------------------------------------------------
| Id  | Operation         | Name | Rows  | Bytes | Cost (%CPU)| Time     |
--------------------------------------------------------------------------
|   0 | SELECT STATEMENT  |      |   185 | 26455 |    68   (0)| 00:00:01 |
|*  1 |  TABLE ACCESS FULL| FILM |   185 | 26455 |    68   (0)| 00:00:01 |
--------------------------------------------------------------------------

Predicate Information (identified by operation id):
   1 - filter("ANNEE"=2000)
```

### Test avec HINT pour forcer l'index (annee BETWEEN 1990 AND 2010)

```
Plan hash value: 2879142528

------------------------------------------------------------------------------------------------------
| Id  | Operation                           | Name           | Rows  | Bytes | Cost (%CPU)| Time     |
------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT                    |                |  4144 |   578K| 2760   (1)| 00:00:01 |
|   1 |  TABLE ACCESS BY INDEX ROWID BATCHED| FILM           |  4144 |   578K| 2760   (1)| 00:00:01 |
|*  2 |   INDEX RANGE SCAN                  | IDX_FILM_ANNEE |  4144 |       |   10   (0)| 00:00:01 |
------------------------------------------------------------------------------------------------------
```

**Coût avec index forcé : 2760 vs 68 avec FULL SCAN !**

### Statistiques d'exécution réelles (WHERE annee = 2000)

| Méthode | Consistent Gets | Physical Reads | Temps |
|---------|-----------------|----------------|-------|
| **Avec index forcé** | 2 | 16 | Plus rapide |
| **FULL TABLE SCAN** | 247 | 245 | Légèrement plus lent |

### Interprétation

1. **Oracle préfère systématiquement le FULL TABLE SCAN** pour toutes les proportions testées (1.8% à 86%)
2. **Raisons :**
   - La table FILM est relativement petite (256 blocs)
   - Le coût estimé du FULL SCAN (68) est bien inférieur au coût d'utilisation de l'index (2760)
   - Avec un index, Oracle doit :
     1. Lire l'index (INDEX RANGE SCAN)
     2. Faire des accès aléatoires à la table (TABLE ACCESS BY INDEX ROWID)
   - Le FULL SCAN lit les blocs séquentiellement, ce qui est plus efficace pour cette taille de table

3. **Le seuil n'est jamais atteint** car même pour 1.8% des tuples, le FULL SCAN reste plus économique

4. **Variation selon la taille des tuples :**
   - Taille moyenne actuelle : 137 octets (avec commentaire VARCHAR2(500))
   - Plus les tuples sont grands, plus le FULL SCAN devient coûteux
   - Le seuil d'utilisation de l'index augmenterait avec des tuples plus petits

---

## 🧪 TEST 2 : Comparaison Index B-TREE vs BITMAP

### Objectif
Comparer la taille (en nombre de blocs) des index B-TREE et BITMAP en fonction de la cardinalité des attributs.

### Hypothèse
Les index BITMAP sont plus compacts pour les attributs à faible cardinalité.

### Résultats

**Note :** Les index BITMAP n'ont pas pu être créés car Oracle a détecté que les colonnes étaient déjà indexées avec des index B-TREE.

#### Index B-TREE existants sur FILM

| Attribut | Cardinalité | Nb Tuples | Type Index | Blocs Feuilles | Blocs Totaux |
|----------|-------------|-----------|------------|----------------|--------------|
| **genre** | 10 (faible) | 10 000 | B-TREE | 29 | 40 |
| **annee** | 54 (moyenne) | 10 000 | B-TREE | 21 | 32 |
| **titre** | 10 000 (forte) | 10 000 | B-TREE | 45 | 56 |
| **id_film** | 10 000 (forte, unique) | 10 000 | B-TREE | 18 | 32 |

#### Distribution des données (genre)

Chaque genre contient exactement **1 000 films** :

```
GENRE               NB_FILMS
------------------- --------
Action              1000
Animation           1000
Comedie             1000
Documentaire        1000
Drame               1000
Horreur             1000
Romance             1000
Science-Fiction     1000
Thriller            1000
Western             1000
```

### Analyse

1. **Relation Cardinalité / Taille :**
   - **Faible cardinalité (genre, 10 valeurs)** : 40 blocs
   - **Moyenne cardinalité (annee, 54 valeurs)** : 32 blocs
   - **Forte cardinalité (titre, 10 000 valeurs)** : 56 blocs

2. **Observation surprenante :**
   - L'index sur `annee` (54 valeurs) utilise **MOINS** de blocs (32) que l'index sur `genre` (10 valeurs, 40 blocs)
   - Cela peut s'expliquer par la distribution uniforme des données et la longueur des valeurs

3. **Index B-TREE vs BITMAP (théorique) :**
   - Pour `genre` (10 valeurs, distribution uniforme) :
     - Un index BITMAP utiliserait environ **10 bitmaps** (1 par valeur)
     - Avec 10 000 tuples : 10 000 bits par bitmap = 1 250 octets par bitmap
     - Total théorique : ~12.5 Ko (vs 40 blocs = 320 Ko pour B-TREE)
     - **Ratio attendu : BITMAP ~25 fois plus compact**

4. **Recommandations :**
   - Index BITMAP recommandé pour : `genre` (10 valeurs distinctes)
   - Index B-TREE approprié pour : `annee`, `titre`, `id_film`

---

## 🧪 TEST 3 : Requêtes Multi-Critères (AND / OR)

### Objectif
Étudier comment Oracle combine plusieurs index lors de requêtes avec AND ou OR.

### Hypothèses
- **Avec OR :** Oracle utilise CONCATENATION ou BITMAP OR
- **Avec AND :** Oracle utilise AND-EQUAL ou BITMAP AND

---

### 🔸 Partie A : Requêtes avec OR

#### Test 3.1 : OR simple (annee = 1999 OR titre = 'xxx')

**Requête :**
```sql
WHERE annee = 1999 OR titre = 'FILM_000001_20251227'
```

**Plan d'exécution :**
```
Plan hash value: 3781423060

------------------------------------------------------------------------------------------------------
| Id  | Operation                           | Name           | Rows  | Bytes | Cost |
------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT                    |                |   186 | 26598 |   35 |
|   1 |  TABLE ACCESS BY INDEX ROWID BATCHED| FILM           |   186 | 26598 |   35 |
|   2 |   BITMAP CONVERSION TO ROWIDS       |                |       |       |      |
|   3 |    BITMAP OR                        |                |       |       |      |
|   4 |     BITMAP CONVERSION FROM ROWIDS   |                |       |       |      |
|*  5 |      INDEX RANGE SCAN               | IDX_FILM_ANNEE |       |       |    1 |
|   6 |     BITMAP CONVERSION FROM ROWIDS   |                |       |       |      |
|*  7 |      INDEX RANGE SCAN               | IDX_FILM_TITRE |       |       |    1 |
------------------------------------------------------------------------------------------------------
```

**Observation :** ✅ Oracle utilise **BITMAP OR** en convertissant les résultats des deux index B-TREE en bitmaps, puis fait un OR logique.

#### Test 3.2 : OR avec négation (annee != 1999 OR titre = 'xxx')

**Plan d'exécution :**
```
Plan hash value: 1232367652

--------------------------------------------------------------------------
| Id  | Operation         | Name | Rows  | Bytes | Cost (%CPU)| Time     |
--------------------------------------------------------------------------
|   0 | SELECT STATEMENT  |      |  9815 |  1370K|    68   (0)| 00:00:01 |
|*  1 |  TABLE ACCESS FULL| FILM |  9815 |  1370K|    68   (0)| 00:00:01 |
--------------------------------------------------------------------------

Predicate Information:
   1 - filter("ANNEE"<>1999 OR "TITRE"='FILM_000001_20251227')
```

**Observation :** La négation (`!=`) rend l'index inefficace → **FULL TABLE SCAN**

#### Test 3.3 : OR avec faible cardinalité (genre = 'Action' OR titre = 'xxx')

**Plan d'exécution :** **TABLE ACCESS FULL** (coût 68)

**Observation :** Même avec un attribut à faible cardinalité, Oracle préfère le FULL SCAN

---

### 🔸 Partie B : Requêtes avec AND

#### Test 3.4 : AND simple (annee = 1999 AND titre = 'xxx')

**Plan d'exécution :**
```
Plan hash value: 3784151777

------------------------------------------------------------------------------------------------------
| Id  | Operation                           | Name           | Rows  | Bytes | Cost |
------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT                    |                |     1 |   143 |    2 |
|   1 |  TABLE ACCESS BY INDEX ROWID BATCHED| FILM           |     1 |   143 |    2 |
|*  2 |   INDEX RANGE SCAN                  | IDX_FILM_TITRE |     1 |       |    1 |
------------------------------------------------------------------------------------------------------

Predicate Information:
   1 - filter("ANNEE"=1999)
   2 - access("TITRE"='FILM_000001_20251227')
```

**Observation :** Oracle utilise **UN SEUL INDEX** (le plus sélectif : `titre`) puis filtre sur `annee`.

#### Test 3.5 : AND avec négation (annee != 1999 AND titre = 'xxx')

**Plan d'exécution :** Identique au test 3.4

**Observation :** Oracle utilise toujours l'index sur `titre` et filtre la négation après.

#### Test 3.6 : AND sur deux index (genre = 'Action' AND annee = 2000)

**Plan d'exécution :**
```
Plan hash value: 3766759508

------------------------------------------------------------------------------------------------------
| Id  | Operation                           | Name           | Rows  | Bytes | Cost |
------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT                    |                |    19 |  2717 |    8 |
|   1 |  TABLE ACCESS BY INDEX ROWID BATCHED| FILM           |    19 |  2717 |    8 |
|   2 |   BITMAP CONVERSION TO ROWIDS       |                |       |       |      |
|   3 |    BITMAP AND                       |                |       |       |      |
|   4 |     BITMAP CONVERSION FROM ROWIDS   |                |       |       |      |
|*  5 |      INDEX RANGE SCAN               | IDX_FILM_ANNEE |       |       |    1 |
|   6 |     BITMAP CONVERSION FROM ROWIDS   |                |       |       |      |
|*  7 |      INDEX RANGE SCAN               | IDX_FILM_GENRE |       |       |    3 |
------------------------------------------------------------------------------------------------------
```

**Observation :** ✅ Oracle utilise **BITMAP AND** ! Les deux index sont convertis en bitmaps et combinés.

---

### 🔸 Partie C : Comparaison avec HINTS

#### Forcer l'utilisation de l'index sur annee

```sql
SELECT /*+ INDEX(FILM idx_film_annee) */ * 
FROM FILM WHERE annee = 1999 AND genre = 'Action';
```

**Coût : 124** (vs 8 avec BITMAP AND)

#### Forcer l'utilisation de l'index sur genre

**Coût : 208** (vs 8 avec BITMAP AND)

#### Forcer FULL SCAN

**Coût : 68**

**Conclusion :** Oracle fait le meilleur choix automatiquement avec BITMAP AND (coût 8).

---

### 🔸 Partie D : Requêtes Complexes

#### Test 3.8 : (annee = 1999 OR annee = 2000) AND genre = 'Action'

**Plan d'exécution :** Utilise **BITMAP AND** avec **BITMAP OR** imbriqué

```
BITMAP AND
 ├─ BITMAP OR
 │   ├─ INDEX RANGE SCAN (annee = 1999)
 │   └─ INDEX RANGE SCAN (annee = 2000)
 └─ INDEX RANGE SCAN (genre = 'Action')
```

**Coût : 13**

#### Test 3.9 : IN (annee IN (1999, 2000, 2001))

**Plan d'exécution :** **TABLE ACCESS FULL** (coût 68)

**Observation :** Pour 3 valeurs distinctes (~5.5% des tuples), Oracle préfère le FULL SCAN.

#### Test 3.10 : BETWEEN avec AND

```sql
WHERE annee BETWEEN 1999 AND 2005 AND genre = 'Comedie'
```

**Plan d'exécution :** **BITMAP AND** avec **SORT ORDER BY** pour le BETWEEN

**Coût : 37**

---

### 🔸 Partie E : Statistiques d'Exécution Réelles

#### Test avec OR (annee = 1999 OR titre = 'xxx')

```
Statistics:
  1 recursive calls
  0 db block gets
  4 consistent gets
  24 physical reads
```

#### Test avec AND (annee = 1999 AND genre = 'Action')

```
Statistics:
  5 recursive calls
  0 db block gets
  8 consistent gets
  26 physical reads
```

**Observation :** Nombre de lectures similaire, performance comparable.

---

## 📊 Synthèse des Résultats

### Test 1 : Seuil d'utilisation des index

| Observation | Valeur |
|-------------|--------|
| **Seuil observé** | Jamais atteint (FULL SCAN préféré même à 1.8%) |
| **Raison** | Table petite (256 blocs), coût FULL SCAN < coût index |
| **Coût FULL SCAN** | 68 |
| **Coût avec index forcé** | 2 760 (40x plus élevé !) |

### Test 2 : B-TREE vs BITMAP

| Attribut | Cardinalité | Blocs B-TREE | Ratio théorique BITMAP |
|----------|-------------|--------------|------------------------|
| genre | 10 | 40 | ~25x plus compact |
| annee | 54 | 32 | ~10x plus compact |
| titre | 10 000 | 56 | ~équivalent |

### Test 3 : Requêtes multi-critères

| Type | Opération Oracle | Coût Typique |
|------|------------------|--------------|
| **OR simple** | BITMAP OR | 35 |
| **OR avec !=** | FULL TABLE SCAN | 68 |
| **AND simple (1 sélectif)** | 1 INDEX + FILTER | 2 |
| **AND (2 index utiles)** | BITMAP AND | 8 |
| **AND complexe** | BITMAP AND + BITMAP OR | 13-37 |

---

## 🎓 Conclusions Générales

1. **Pour les petites tables** : Oracle préfère systématiquement le FULL TABLE SCAN, même avec des index disponibles et des requêtes très sélectives.

2. **Index BITMAP** : Recommandés pour les attributs à faible cardinalité (< 100 valeurs distinctes) avec tables volumineuses.

3. **Requêtes OR** : Oracle convertit intelligemment les index B-TREE en bitmaps pour faire des opérations OR/AND efficaces.

4. **Requêtes AND** : 
   - Si un critère très sélectif : utilise cet index + filtre
   - Si deux critères moyennement sélectifs : BITMAP AND

5. **Négations (!=)** : Rendent souvent l'index inefficace → FULL SCAN

6. **Hints** : L'optimiseur Oracle fait généralement de meilleurs choix que les hints forcés.

---

**Fin des tests - 27 décembre 2025**
