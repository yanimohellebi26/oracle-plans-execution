# Analyse du Test 2 : Comparaison B-TREE vs BITMAP

> **Note (décembre 2026).** Les scripts ont depuis été corrigés et rejoués. Le [bilan du rejeu](analyse_rejeu.md) complète ce document et le corrige sur : la taille des index bitmap, mesurée et non estimée.

## TP Noté - Analyse de Plans d'Exécution Oracle

### M1 Informatique - Université de Bourgogne

---

## 1. Contexte et objectif

Le **Test 2** compare les deux types d'index principaux d'Oracle :

- **B-TREE** : Index par défaut, organisé en arbre équilibré
- **BITMAP** : Index utilisant des vecteurs de bits

### Question fondamentale

> Quel type d'index est le plus adapté selon la cardinalité de l'attribut indexé ?

---

## 2. Configuration de l'environnement

### 2.1 Index créés pour les tests

#### Index B-TREE

| Index | Table | Colonne | Cardinalité |
| ----- | ----- | ------- | ----------- |
| idx_btree_genre | FILM | genre | 10 |
| idx_btree_annee | FILM | annee | 54 |
| idx_btree_titre | FILM | titre | 10 000 |
| idx_btree_duree | FILM | duree | ~180 |
| idx_btree_nationalite | ACTEUR | nationalite | 10 |
| idx_btree_nom | ACTEUR | nom | 10 000 |

#### Index BITMAP

| Index | Table | Colonne | Cardinalité |
| ----- | ----- | ------- | ----------- |
| bmp_genre | FILM | genre | 10 |
| bmp_annee | FILM | annee | 54 |
| bmp_titre | FILM | titre | 10 000 (déconseillé!) |
| bmp_duree | FILM | duree | ~180 |
| bmp_nationalite | ACTEUR | nationalite | 10 |
| bmp_nom | ACTEUR | nom | 10 000 (déconseillé!) |

---

## 3. Théorie : B-TREE vs BITMAP

### 3.1 Index B-TREE

**Structure** : Arbre équilibré avec nœuds internes et feuilles

```
         [Racine]
        /    |    \
    [N1]   [N2]   [N3]
   / | \   / | \   / | \
 [F1][F2][F3][F4][F5][F6]
```

**Caractéristiques** :

- ✅ Efficace pour les colonnes à **forte cardinalité**
- ✅ Supporte bien les mises à jour (INSERT, UPDATE, DELETE)
- ✅ Excellent pour les requêtes d'égalité et de plage
- ❌ Moins efficace pour les requêtes multi-critères (AND/OR)

### 3.2 Index BITMAP

**Structure** : Vecteur de bits pour chaque valeur distincte

```
Genre = 'Action':    [1,0,0,1,0,1,0,0,1,0,...]
Genre = 'Comedie':   [0,1,0,0,0,0,1,0,0,1,...]
Genre = 'Drame':     [0,0,1,0,1,0,0,1,0,0,...]
```

**Caractéristiques** :

- ✅ Très efficace pour les colonnes à **faible cardinalité**
- ✅ Excellent pour les opérations AND/OR (opérations bit à bit)
- ✅ Stockage compact pour faible cardinalité
- ❌ Très coûteux en mises à jour (verrouillage au niveau du bitmap)
- ❌ Déconseillé pour forte cardinalité (taille explose)

---

## 4. Résultats des tests

### 4.1 Création des index

Tous les index B-TREE et BITMAP ont été créés avec succès :

```sql
CREATE INDEX idx_btree_genre ON FILM(genre);  -- OK
CREATE BITMAP INDEX bmp_genre ON FILM(genre); -- OK
```

### 4.2 Problème technique rencontré

⚠️ Les requêtes de mesure de taille ont échoué à cause d'erreurs de syntaxe :

```
SP2-0734: unknown command beginning "s.blocks A..." - rest of line ignored.
```

**Cause** : Tabulations (`\t`) dans le script interprétées comme commandes.

### 4.3 Comparaison théorique des tailles

| Attribut | Cardinalité | Taille B-TREE (estimée) | Taille BITMAP (estimée) |
| -------- | ----------- | ----------------------- | ----------------------- |
| genre | 10 | ~160 Ko | ~16 Ko |
| nationalite | 10 | ~80 Ko | ~8 Ko |
| annee | 54 | ~200 Ko | ~50 Ko |
| duree | ~180 | ~200 Ko | ~100 Ko |
| titre | 10 000 | ~400 Ko | ~1 200 Ko |
| nom | 10 000 | ~400 Ko | ~1 200 Ko |

**Observation clé** : Pour les attributs à forte cardinalité (titre, nom), le BITMAP devient plus volumineux que le B-TREE !

---

## 5. Analyse des plans d'exécution

### 5.1 Requête sur attribut à faible cardinalité (genre)

```sql
SELECT * FROM FILM WHERE genre = 'Action';
```

**Résultat attendu** :

- Retourne 1000 films (10% de la table)
- Oracle choisit probablement **FULL TABLE SCAN** car 10% est trop sélectif

**Avec HINT B-TREE** : `INDEX RANGE SCAN` + `TABLE ACCESS BY INDEX ROWID`

**Avec HINT BITMAP** : `BITMAP INDEX SINGLE VALUE` + `BITMAP CONVERSION TO ROWIDS`

### 5.2 Requête multi-critères

```sql
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2000;
```

**Avantage BITMAP** : Les opérations `BITMAP AND` sont très rapides :

```
1. Récupérer bitmap de genre='Action'
2. Récupérer bitmap de annee=2000
3. AND bit à bit → résultat en O(n/8) opérations
```

---

## 6. Quand utiliser chaque type d'index ?

### 6.1 Utiliser B-TREE quand

| Situation | Exemple |
| --------- | ------- |
| Forte cardinalité | id_film, titre, email |
| Mises à jour fréquentes | Tables OLTP |
| Requêtes d'égalité simple | `WHERE id = 123` |
| Requêtes de plage | `WHERE date BETWEEN ...` |
| Colonnes uniques | Clés primaires |

### 6.2 Utiliser BITMAP quand

| Situation | Exemple |
| --------- | ------- |
| Faible cardinalité | genre, statut, pays |
| Peu de mises à jour | Tables de Data Warehouse |
| Requêtes AND/OR complexes | `WHERE genre='A' AND annee=2000` |
| Analyse décisionnelle | Rapports, agrégations |
| Colonnes avec peu de valeurs | booléens, énumérations |

---

## 7. Conclusions

### 7.1 Observations principales

1. **B-TREE est polyvalent** : Fonctionne bien dans la plupart des cas

2. **BITMAP excelle en lecture** : Idéal pour les entrepôts de données

3. **BITMAP coûteux en écriture** : À éviter sur les tables OLTP

4. **La cardinalité est déterminante** :
   - Cardinalité < 100 → BITMAP souvent meilleur
   - Cardinalité > 1000 → B-TREE généralement préférable

### 7.2 Règle empirique

> **BITMAP** : Quand le nombre de valeurs distinctes est **< 1%** du nombre de lignes
>
> **B-TREE** : Dans tous les autres cas

Pour notre table FILM (10 000 lignes) :

- genre (10 valeurs = 0.1%) → **BITMAP**
- annee (54 valeurs = 0.54%) → **BITMAP**
- titre (10 000 valeurs = 100%) → **B-TREE**

---

## 8. Recommandations pour le TP

### 8.1 Tests à refaire

Pour obtenir les tailles réelles des index, exécuter manuellement :

```sql
SELECT index_name, index_type, distinct_keys, leaf_blocks
FROM user_indexes
WHERE index_name LIKE 'IDX_BTREE%' OR index_name LIKE 'BMP%';

SELECT segment_name, bytes/1024 AS taille_ko
FROM user_segments
WHERE segment_type = 'INDEX';
```

### 8.2 Comparaison des performances

```sql
SET AUTOTRACE ON STATISTICS;
SELECT COUNT(*) FROM FILM WHERE genre = 'Action';
SET AUTOTRACE OFF;
```

Observer les `consistent gets` pour comparer l'efficacité.

---

## 9. Références

- Oracle Database Concepts - Index Types
- Oracle Data Warehousing Guide - Bitmap Indexes
- Cours M1 - Bases de Données Avancées

---

*Document généré le 27 décembre 2025*

*TP Noté - Analyse de Plans d'Exécution Oracle*
