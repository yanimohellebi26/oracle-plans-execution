# Analyse du Test 3 : Requêtes Multi-critères (AND/OR)

## TP Noté - Analyse de Plans d'Exécution Oracle

### M1 Informatique - Université de Bourgogne

---

## 1. Contexte et objectif

Le **Test 3** analyse le comportement de l'optimiseur Oracle face aux requêtes avec **conditions multiples** combinées par les opérateurs logiques **AND** et **OR**.

### Question fondamentale

> Comment Oracle combine-t-il plusieurs index pour répondre à une requête multi-critères ?

---

## 2. Types de combinaisons testées

### 2.1 Requêtes AND

Requièrent que **toutes** les conditions soient vraies.

```sql
SELECT * FROM FILM WHERE genre = 'Action' AND annee = 2000;
```

### 2.2 Requêtes OR

Requièrent qu'**au moins une** condition soit vraie.

```sql
SELECT * FROM FILM WHERE genre = 'Action' OR annee = 2000;
```

### 2.3 Combinaisons mixtes

```sql
SELECT * FROM FILM 
WHERE (genre = 'Action' OR genre = 'Comedie') AND annee = 2000;
```

---

## 3. Stratégies de l'optimiseur Oracle

### 3.1 Pour les requêtes AND

Oracle peut utiliser plusieurs stratégies :

#### Stratégie 1 : Index le plus sélectif seul

```
1. Utiliser l'index le plus sélectif
2. Appliquer les autres conditions en filtre
```

**Plan typique** :

```
SELECT STATEMENT
  TABLE ACCESS BY INDEX ROWID (FILM)
    INDEX RANGE SCAN (idx_film_annee)
      -- Filtre: genre = 'Action'
```

#### Stratégie 2 : BITMAP AND (avec index bitmap)

```
1. Récupérer bitmap de genre='Action'
2. Récupérer bitmap de annee=2000
3. AND bit à bit
4. Convertir en ROWIDs
5. Accéder aux lignes
```

**Plan typique** :

```
SELECT STATEMENT
  TABLE ACCESS BY INDEX ROWID BATCHED (FILM)
    BITMAP CONVERSION TO ROWIDS
      BITMAP AND
        BITMAP INDEX SINGLE VALUE (bmp_genre)
        BITMAP INDEX SINGLE VALUE (bmp_annee)
```

#### Stratégie 3 : Index composite

Si un index composite existe sur (genre, annee) :

```
SELECT STATEMENT
  TABLE ACCESS BY INDEX ROWID (FILM)
    INDEX RANGE SCAN (idx_comp_genre_annee)
```

### 3.2 Pour les requêtes OR

Oracle utilise généralement :

#### Stratégie 1 : BITMAP OR

```
SELECT STATEMENT
  TABLE ACCESS BY INDEX ROWID BATCHED (FILM)
    BITMAP CONVERSION TO ROWIDS
      BITMAP OR
        BITMAP INDEX SINGLE VALUE (bmp_genre)
        BITMAP INDEX SINGLE VALUE (bmp_annee)
```

#### Stratégie 2 : CONCATENATION (UNION ALL implicite)

Oracle transforme la requête en :

```sql
SELECT * FROM FILM WHERE genre = 'Action'
UNION ALL
SELECT * FROM FILM WHERE annee = 2000 AND genre <> 'Action'
```

**Plan** :

```
SELECT STATEMENT
  CONCATENATION
    TABLE ACCESS BY INDEX ROWID (FILM)
      INDEX RANGE SCAN (idx_film_genre)
    TABLE ACCESS BY INDEX ROWID (FILM)
      INDEX RANGE SCAN (idx_film_annee)
```

#### Stratégie 3 : Full Table Scan

Si les conditions sont peu sélectives, Oracle choisit le parcours complet.

---

## 4. Analyse des résultats

### 4.1 Tests AND simples

| Requête | Tuples retournés | Plan attendu |
| ------- | ---------------- | ------------ |
| `genre='Action' AND annee=2000` | ~18 | INDEX ou BITMAP AND |
| `genre='Action' AND duree>100` | ~500 | INDEX + FILTER |
| `titre='X' AND genre='Action'` | 0-1 | INDEX sur titre |

### 4.2 Tests OR simples

| Requête | Tuples retournés | Plan attendu |
| ------- | ---------------- | ------------ |
| `genre='Action' OR annee=2000` | ~1177 | BITMAP OR ou CONCAT |
| `genre='Action' OR genre='Comedie'` | ~2000 | INLIST ITERATOR |
| `annee=2000 OR annee=2010` | ~344 | INLIST ITERATOR |

### 4.3 Tests combinés

| Requête | Complexité | Plan attendu |
| ------- | ---------- | ------------ |
| `(A OR B) AND C` | Moyenne | BITMAP (AND (OR ...)) |
| `A AND (B OR C)` | Moyenne | INDEX + FILTER ou BITMAP |
| `(A AND B) OR (C AND D)` | Élevée | CONCATENATION |

---

## 5. Opérateurs BITMAP d'Oracle

### 5.1 BITMAP AND

Combine deux bitmaps avec l'opération logique AND.

**Exemple** :

```
genre='Action':  [1,0,0,1,0,1,0,0,1,0]
annee=2000:      [1,1,0,0,0,1,0,0,0,1]
-----------------------------------------
AND résultat:    [1,0,0,0,0,1,0,0,0,0]
```

**Avantage** : O(n/8) opérations seulement !

### 5.2 BITMAP OR

Combine deux bitmaps avec l'opération logique OR.

**Exemple** :

```
genre='Action':  [1,0,0,1,0,1,0,0,1,0]
annee=2000:      [1,1,0,0,0,1,0,0,0,1]
-----------------------------------------
OR résultat:     [1,1,0,1,0,1,0,0,1,1]
```

### 5.3 BITMAP MINUS

Pour les conditions de négation.

```sql
SELECT * FROM FILM WHERE genre <> 'Action';
-- Équivalent à : tous les films MINUS films Action
```

### 5.4 BITMAP CONVERSION

Deux types de conversion :

- **TO ROWIDS** : Bitmap → liste de ROWIDs pour accès table
- **FROM ROWIDS** : ROWIDs → Bitmap pour opérations bitmap

---

## 6. Comparaison des performances

### 6.1 Mesures théoriques

| Opération | Coût estimé |
| --------- | ----------- |
| Full Scan (10K lignes) | ~244 blocs |
| Index simple | ~3-5 blocs |
| BITMAP AND | ~2-4 blocs |
| BITMAP OR | ~4-8 blocs |
| CONCATENATION | 2 × coût index |

### 6.2 Quand utiliser quoi ?

| Situation | Meilleure stratégie |
| --------- | ------------------- |
| AND très sélectif | Index le plus sélectif + filtre |
| AND faible cardinalité | BITMAP AND |
| OR avec index bitmap | BITMAP OR |
| OR sans index bitmap | CONCATENATION ou Full Scan |
| Conditions complexes | Dépend des statistiques |

---

## 7. Influence des négations (NOT)

### 7.1 Problème des négations

Les conditions de négation sont généralement **non sélectives** :

```sql
SELECT * FROM FILM WHERE genre <> 'Action';
-- Retourne 9000 films (90%)
```

**Résultat** : Oracle choisit presque toujours le **Full Table Scan**.

### 7.2 NOT IN et NOT EXISTS

```sql
-- NOT IN (peut utiliser ANTI-JOIN)
SELECT * FROM FILM WHERE id_film NOT IN (SELECT id_film FROM ROLE);

-- NOT EXISTS (généralement plus efficace)
SELECT * FROM FILM F WHERE NOT EXISTS 
  (SELECT 1 FROM ROLE R WHERE R.id_film = F.id_film);
```

---

## 8. Optimisation des requêtes multi-critères

### 8.1 Bonnes pratiques

1. **Placer la condition la plus sélective en premier**
   
   ```sql
   -- Meilleur si titre est unique
   WHERE titre = 'X' AND genre = 'Action'
   ```

2. **Utiliser IN au lieu de OR sur même colonne**
   
   ```sql
   -- Préférer
   WHERE genre IN ('Action', 'Comedie', 'Thriller')
   -- Plutôt que
   WHERE genre = 'Action' OR genre = 'Comedie' OR genre = 'Thriller'
   ```

3. **Créer des index composites pour les combinaisons fréquentes**
   
   ```sql
   CREATE INDEX idx_genre_annee ON FILM(genre, annee);
   ```

### 8.2 HINTs utiles

```sql
-- Forcer l'utilisation de plusieurs index
SELECT /*+ INDEX_COMBINE(FILM idx_genre idx_annee) */ ...

-- Forcer CONCATENATION
SELECT /*+ USE_CONCAT */ ...

-- Empêcher la transformation OR
SELECT /*+ NO_EXPAND */ ...
```

---

## 9. Conclusions

### 9.1 Observations principales

1. **AND est généralement plus efficace** : Réduit le nombre de lignes à chaque étape

2. **OR peut être coûteux** : Augmente potentiellement le nombre de lignes

3. **BITMAP est idéal pour multi-critères** : Opérations bit à bit très rapides

4. **L'ordre des conditions compte peu** : L'optimiseur réorganise automatiquement

### 9.2 Règles empiriques

| Règle | Explication |
| ----- | ----------- |
| AND sélectif → Index | Si une condition filtre >90% des données |
| OR → Full Scan probable | Si le résultat combiné dépasse 20-30% |
| BITMAP pour faible cardinalité | Quand les colonnes ont peu de valeurs distinctes |
| Index composite pour AND fréquent | Évite les BITMAP AND coûteux |

---

## 10. Cas pathologiques observés

### 10.1 Conditions toujours vraies

```sql
SELECT * FROM FILM WHERE genre = 'Action' OR 1=1;
```

Oracle détecte `1=1` et transforme en Full Scan simple.

### 10.2 Conditions contradictoires

```sql
SELECT * FROM FILM WHERE genre = 'Action' AND genre = 'Comedie';
```

Oracle détecte l'impossibilité et retourne un plan avec **FILTER (NULL IS NOT NULL)** qui ne lit aucune donnée.

### 10.3 Conditions redondantes

```sql
SELECT * FROM FILM WHERE genre = 'Action' AND genre = 'Action';
```

Oracle simplifie automatiquement en une seule condition.

---

## 11. Recommandations finales

1. **Analyser les requêtes fréquentes** pour créer les index appropriés

2. **Utiliser EXPLAIN PLAN** systématiquement pour vérifier les choix de l'optimiseur

3. **Privilégier les index BITMAP** pour les colonnes à faible cardinalité dans les entrepôts de données

4. **Tester avec des volumes réalistes** pour que les statistiques soient représentatives

---

*Document généré le 27 décembre 2025*

*TP Noté - Analyse de Plans d'Exécution Oracle*
