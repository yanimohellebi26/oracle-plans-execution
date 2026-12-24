# Analyse du Test 4 : Index composites et techniques avancées

> **Note (décembre 2026).** Les scripts ont depuis été corrigés et rejoués. Le [bilan du rejeu](analyse_rejeu.md) complète ce document et le corrige sur : les index composites et fonction, qui sont bien utilisés.

## TP Noté - Analyse de Plans d'Exécution Oracle

### M1 Informatique - Université de Bourgogne

---

## 1. Contexte et objectif

Le **Test 4** explore les techniques d'indexation avancées :

- Index composites (multi-colonnes)
- Index function-based
- Index Skip Scan
- Index covering
- Index invisible

### Question fondamentale

> Comment optimiser les index pour des requêtes complexes portant sur plusieurs colonnes ?

---

## 2. Index composites

### 2.1 Définition

Un **index composite** est un index créé sur plusieurs colonnes.

```sql
CREATE INDEX idx_comp_genre_annee ON FILM(genre, annee);
```

### 2.2 Index créés pour les tests

| Index | Colonnes | Ordre |
| ----- | -------- | ----- |
| idx_comp_genre_annee | (genre, annee) | genre puis annee |
| idx_comp_annee_genre | (annee, genre) | annee puis genre |
| idx_comp_3cols | (genre, annee, duree) | 3 colonnes |

### 2.3 Importance de l'ordre des colonnes

L'ordre des colonnes dans un index composite est **crucial** :

**Règle** : L'index peut être utilisé si la requête filtre sur un **préfixe** des colonnes.

#### Exemple avec idx_comp_genre_annee (genre, annee)

| Requête | Utilise l'index ? |
| ------- | ----------------- |
| `WHERE genre = 'Action'` | ✅ OUI (première colonne) |
| `WHERE genre = 'Action' AND annee = 2000` | ✅ OUI (les deux colonnes) |
| `WHERE annee = 2000` | ❌ NON (pas de préfixe genre) |
| `WHERE annee = 2000 AND genre = 'Action'` | ✅ OUI (Oracle réordonne) |

### 2.4 Résultats des tests

#### Test B.1 : Condition sur première colonne

```sql
SELECT * FROM FILM WHERE genre = 'Action';
```

L'index `idx_comp_genre_annee` **peut être utilisé** car `genre` est la première colonne.

**Observation** : Oracle a retourné les 1000 films Action, ce qui indique que l'index a été parcouru (ou Full Scan choisi car 10% de la table).

#### Test B.2 : Condition sur deuxième colonne seule

```sql
SELECT /*+ INDEX(FILM idx_comp_genre_annee) */ * FROM FILM WHERE annee = 2000;
```

Normalement, l'index **ne devrait pas être utilisé efficacement** car `annee` n'est pas en première position.

Cependant, Oracle peut utiliser un **INDEX SKIP SCAN** !

---

## 3. Index Skip Scan

### 3.1 Principe

Le **Skip Scan** permet d'utiliser un index composite même quand la première colonne n'est pas dans la requête.

**Mécanisme** :

```
Index (genre, annee) avec genre = {Action, Comedie, ..., Western}

Pour trouver annee = 2000 :
1. Chercher (Action, 2000)
2. Chercher (Comedie, 2000)
3. Chercher (Drame, 2000)
... etc pour chaque genre
```

### 3.2 Quand est-il efficace ?

| Situation | Skip Scan efficace ? |
| --------- | -------------------- |
| Première colonne à faible cardinalité | ✅ OUI |
| Première colonne à forte cardinalité | ❌ NON |
| Peu de valeurs distinctes en 1ère colonne | ✅ OUI |

**Dans notre cas** : `genre` a 10 valeurs distinctes → Skip Scan potentiellement efficace !

### 3.3 Forcer le Skip Scan

```sql
SELECT /*+ INDEX_SS(FILM idx_comp_genre_annee) */ * 
FROM FILM WHERE annee = 2000;
```

---

## 4. Index Function-Based

### 4.1 Problème

Les fonctions sur colonnes indexées **empêchent l'utilisation de l'index** :

```sql
-- L'index sur 'titre' N'EST PAS utilisé
SELECT * FROM FILM WHERE UPPER(titre) = 'FILM_000001_20251227';
```

### 4.2 Solution : Index Function-Based

Créer un index sur l'expression :

```sql
CREATE INDEX idx_upper_titre ON FILM(UPPER(titre));

-- Maintenant l'index EST utilisé
SELECT * FROM FILM WHERE UPPER(titre) = 'FILM_000001_20251227';
```

### 4.3 Index créés pour les tests

| Index | Expression |
| ----- | ---------- |
| idx_upper_titre | `UPPER(titre)` |
| idx_duree_trunc | `TRUNC(duree, -1)` |
| idx_expr | `annee * 100 + duree` |

### 4.4 Cas d'utilisation courants

```sql
-- Recherche insensible à la casse
CREATE INDEX idx_lower_email ON users(LOWER(email));

-- Extraction de date
CREATE INDEX idx_year ON orders(EXTRACT(YEAR FROM order_date));

-- Concaténation
CREATE INDEX idx_fullname ON persons(nom || ' ' || prenom);
```

---

## 5. Index Covering (Index-Only Scan)

### 5.1 Principe

Un **index covering** contient toutes les colonnes nécessaires à la requête, évitant ainsi l'accès à la table.

### 5.2 Exemple

```sql
-- Index sur (genre, annee)
CREATE INDEX idx_genre_annee ON FILM(genre, annee);

-- Cette requête peut être satisfaite par l'index seul
SELECT genre, annee FROM FILM WHERE genre = 'Action';
```

**Plan sans accès table** :

```
SELECT STATEMENT
  INDEX RANGE SCAN (idx_genre_annee)
    -- Pas de TABLE ACCESS BY INDEX ROWID !
```

### 5.3 Comparaison des performances

| Requête | Accès table ? | Performances |
| ------- | ------------- | ------------ |
| `SELECT * FROM FILM WHERE genre='Action'` | OUI | Plus lent |
| `SELECT genre, annee FROM FILM WHERE genre='Action'` | NON (index covering) | Plus rapide |
| `SELECT COUNT(*) FROM FILM WHERE genre='Action'` | NON | Plus rapide |

### 5.4 Créer un index covering explicitement

```sql
-- Index qui couvre les requêtes fréquentes
CREATE INDEX idx_covering ON FILM(genre, annee, titre, duree);
```

**Attention** : Les index covering sont plus volumineux !

---

## 6. Index invisible

### 6.1 Définition

Un **index invisible** n'est pas considéré par l'optimiseur mais reste maintenu.

### 6.2 Utilisation

```sql
-- Créer un index invisible
CREATE INDEX idx_test ON FILM(duree) INVISIBLE;

-- Ou rendre un index existant invisible
ALTER INDEX idx_duree INVISIBLE;

-- Rendre visible à nouveau
ALTER INDEX idx_duree VISIBLE;
```

### 6.3 Cas d'utilisation

1. **Test avant suppression** : Vérifier l'impact de la suppression d'un index
2. **Maintenance** : Désactiver temporairement un index sans le supprimer
3. **A/B testing** : Comparer les performances avec et sans index

### 6.4 Forcer l'utilisation d'un index invisible

```sql
-- Avec un HINT
SELECT /*+ INDEX(FILM idx_test) */ * FROM FILM WHERE duree = 90;

-- Ou au niveau session
ALTER SESSION SET optimizer_use_invisible_indexes = TRUE;
```

---

## 7. Comparaison des stratégies d'indexation

### 7.1 Tableau récapitulatif

| Type d'index | Cas d'utilisation | Avantages | Inconvénients |
| ------------ | ----------------- | --------- | ------------- |
| Simple | Colonne unique fréquemment recherchée | Simple, peu de maintenance | Limité à une colonne |
| Composite | Requêtes multi-colonnes | Très efficace pour AND | Ordre des colonnes important |
| Function-based | Recherches avec fonctions | Permet l'indexation d'expressions | Maintenance supplémentaire |
| Covering | Requêtes sur peu de colonnes | Évite l'accès table | Index plus volumineux |
| Skip Scan | 1ère colonne à faible cardinalité | Flexibilité | Moins efficace que range scan |

### 7.2 Stratégie recommandée

1. **Analyser les requêtes fréquentes**
2. **Créer des index simples** pour les colonnes très sélectives
3. **Créer des index composites** pour les combinaisons AND fréquentes
4. **Ordonner les colonnes** : plus sélective en premier
5. **Considérer le covering** pour les requêtes critiques

---

## 8. Résultats du Test 4

### 8.1 Observations

Les résultats montrent que les requêtes ont retourné les données (1000 films Action), mais les plans d'exécution détaillés n'ont pas été capturés à cause des erreurs de syntaxe.

### 8.2 Ce qu'on aurait dû observer

| Test | Plan attendu |
| ---- | ------------ |
| B.1 : `WHERE genre='Action'` | INDEX RANGE SCAN sur idx_comp_genre_annee |
| B.2 : `WHERE annee=2000` | INDEX SKIP SCAN ou FULL TABLE SCAN |
| B.3 : `WHERE genre='Action' AND annee=2000` | INDEX RANGE SCAN efficace |
| D.1 : `WHERE UPPER(titre)='...'` | INDEX RANGE SCAN sur idx_upper_titre |

---

## 9. Conclusions

### 9.1 Points clés

1. **L'ordre des colonnes dans un index composite est crucial**
2. **Le Skip Scan est une technique puissante** mais limitée aux cas de faible cardinalité
3. **Les index function-based résolvent le problème des fonctions**
4. **Les index covering améliorent significativement les performances**

### 9.2 Bonnes pratiques

| Pratique | Raison |
| -------- | ------ |
| Colonne la plus sélective en premier | Réduit le nombre de lignes à parcourir |
| Limiter le nombre de colonnes | Index plus compact, maintenance réduite |
| Éviter les fonctions sur colonnes indexées | Ou créer un index function-based |
| Analyser les requêtes avant création | Évite les index inutiles |

---

## 10. Commandes utiles pour l'analyse

```sql
-- Voir tous les index avec leurs colonnes
SELECT i.index_name, i.index_type, c.column_name, c.column_position
FROM user_indexes i
JOIN user_ind_columns c ON i.index_name = c.index_name
ORDER BY i.index_name, c.column_position;

-- Statistiques des index
SELECT index_name, distinct_keys, clustering_factor, num_rows, leaf_blocks
FROM user_indexes WHERE table_name = 'FILM';

-- Taille des index
SELECT segment_name, bytes/1024 AS taille_ko
FROM user_segments WHERE segment_type = 'INDEX';
```

---

*Document généré le 27 décembre 2025*

*TP Noté - Analyse de Plans d'Exécution Oracle*
