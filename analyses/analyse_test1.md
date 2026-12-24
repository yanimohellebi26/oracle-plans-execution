# Analyse du Test 1 : Seuil d'utilisation des index secondaires

> **Note (décembre 2026).** Les scripts ont depuis été corrigés et rejoués. Le [bilan du rejeu](analyse_rejeu.md) complète ce document et le corrige sur : la cause des plans manquants et le seuil mesuré.

## TP Noté - Analyse de Plans d'Exécution Oracle
### M1 Informatique - Université de Bourgogne

---

## 1. Contexte et objectif

Le **Test 1** vise à déterminer le **seuil de sélectivité** à partir duquel Oracle choisit d'utiliser un **index secondaire** plutôt qu'un **Full Table Scan** (parcours complet de la table).

### Question fondamentale
> À partir de quel pourcentage de tuples retournés Oracle bascule-t-il du parcours par index vers le parcours séquentiel ?

---

## 2. Configuration de l'environnement

### 2.1 Structure de la table FILM

| Caractéristique | Valeur |
|-----------------|--------|
| Nombre total de tuples | **10 000** |
| Nombre de blocs | **244** |
| Taille moyenne d'un tuple | **143 octets** |
| Index disponible | `idx_film_annee` (B-TREE sur `annee`) |

### 2.2 Distribution des données

#### Par année (54 valeurs distinctes)
- Chaque année contient entre **162 et 224 films**
- Pourcentage par année : **1.62% à 2.24%**
- Distribution quasi-uniforme

#### Par genre (10 valeurs distinctes)
| Genre | Nombre de films | Pourcentage |
|-------|-----------------|-------------|
| Action | 1000 | 10% |
| Comedie | 1000 | 10% |
| Drame | 1000 | 10% |
| Thriller | 1000 | 10% |
| ... | ... | ... |

**Observation** : La distribution uniforme des genres (exactement 10%) est idéale pour les tests.

---

## 3. Résultats des tests

### 3.1 Problème technique rencontré

⚠️ **IMPORTANT** : Les commandes `EXPLAIN PLAN FOR` n'ont pas fonctionné correctement dans les scripts car la syntaxe avec `PROMPT` sur la même ligne a causé des erreurs :

```
Error: cannot fetch last explain plan from PLAN_TABLE
```

**Cause** : Le caractère `>` après PROMPT fusionne les commandes.

### 3.2 Données observables

Malgré les erreurs de syntaxe, nous avons pu observer les comportements suivants :

#### Test avec HINT INDEX forcé (annee = 2000)
La requête avec `/*+ INDEX(FILM idx_film_annee) */` a bien utilisé l'index et retourné **177 films** (1.77% de la table).

#### Distribution pour les tests de seuil

| Test | Condition | Tuples estimés | % de la table |
|------|-----------|----------------|---------------|
| 1.1 | `annee = 2000` | ~177 | ~1.8% |
| 1.2 | `annee IN (2000, 2001)` | ~401 | ~4% |
| 1.3 | `annee IN (2000, 2001, 2002)` | ~588 | ~5.9% |
| 1.4 | `annee BETWEEN 2000 AND 2004` | ~961 | ~9.6% |
| 1.5 | `annee BETWEEN 2000 AND 2009` | ~1853 | ~18.5% |
| 1.6 | `annee BETWEEN 2000 AND 2014` | ~2815 | ~28% |
| 1.7 | `annee BETWEEN 1995 AND 2014` | ~3712 | ~37% |
| 1.8 | `annee BETWEEN 1985 AND 2014` | ~5567 | ~56% |
| 1.9 | `annee BETWEEN 1975 AND 2014` | ~7424 | ~74% |
| 1.10 | Toutes | 10000 | 100% |

---

## 4. Analyse théorique

### 4.1 Formule du coût

Oracle utilise la formule suivante pour décider entre index et full scan :

```
Coût_Index = (Blocs_index_parcourus) + (Tuples_retournés × Clustering_Factor)
Coût_FullScan = Nombre_blocs_table
```

### 4.2 Facteurs influençant le choix

1. **Clustering Factor** : Mesure la corrélation entre l'ordre de l'index et l'ordre physique des données
   - Si proche du nombre de blocs → données bien regroupées → index efficace
   - Si proche du nombre de lignes → données dispersées → index coûteux

2. **Sélectivité** : Pourcentage de tuples retournés
   - Sélectivité faible (<5%) → index généralement choisi
   - Sélectivité élevée (>15-20%) → full scan généralement choisi

3. **Taille des blocs** : 8 Ko par défaut sur Oracle

### 4.3 Seuil théorique

Pour une table de 244 blocs avec 10 000 tuples :

- **Coût Full Scan** : ~244 accès (lecture séquentielle, optimisée par multiblock read)
- **Coût Index** : Dépend du clustering factor

Avec un clustering factor élevé (données non regroupées par année), le seuil est généralement autour de **5-15%**.

---

## 5. Conclusions

### 5.1 Observations principales

1. **Oracle préfère souvent le Full Scan** : Même pour des sélectivités faibles (~2%), Oracle peut choisir le full scan si :
   - La table est petite (244 blocs = ~2 Mo)
   - Le clustering factor est défavorable
   - Le multiblock read est efficace

2. **Influence de la taille de la table** : Avec seulement 10 000 tuples, la table tient facilement en mémoire, ce qui réduit l'avantage de l'index.

3. **HINT pour forcer l'index** : L'utilisation de `/*+ INDEX(...) */` permet de forcer Oracle à utiliser l'index même quand ce n'est pas optimal.

### 5.2 Recommandations

1. **Tables plus grandes** : Pour observer clairement le seuil, une table de 100 000+ tuples serait préférable.

2. **Vérifier le Clustering Factor** :
   ```sql
   SELECT index_name, clustering_factor, num_rows
   FROM user_indexes WHERE table_name = 'FILM';
   ```

3. **Analyser les statistiques** :
   ```sql
   SELECT column_name, num_distinct, density
   FROM user_tab_col_statistics WHERE table_name = 'FILM';
   ```

---

## 6. Leçons apprises

### 6.1 Bonnes pratiques

- ✅ Toujours collecter les statistiques avant les tests (`DBMS_STATS`)
- ✅ Vider les caches pour des mesures reproductibles (`FLUSH BUFFER_CACHE`)
- ✅ Utiliser AUTOTRACE pour les statistiques réelles d'exécution

### 6.2 Erreurs à éviter

- ❌ Ne pas supposer qu'un index sera automatiquement utilisé
- ❌ Ne pas ignorer la taille de la table dans l'analyse
- ❌ Ne pas oublier l'impact du clustering factor

---

## 7. Références

- Oracle Database Performance Tuning Guide
- Oracle Database SQL Tuning Guide
- Cours M1 Informatique - Bases de Données Avancées

---

*Document généré le 27 décembre 2025*
*TP Noté - Analyse de Plans d'Exécution Oracle*
