# Analyse des Résultats Corrigés - Tests 1-4

> **Note (décembre 2026).** Les scripts ont depuis été corrigés et rejoués. Le [bilan du rejeu](analyse_rejeu.md) complète ce document et le corrige sur : la cause des index « ignorés ».

## TP Oracle : Analyse de Plans d'Exécution

**Date :** 28 décembre 2025  
**Base :** Oracle 19c Enterprise Edition  
**Tables :** FILM (10,000 tuples), ACTEUR (10,000), ROLE (49,995)

---

## ✅ CORRECTIONS APPORTÉES

### Scripts corrigés exécutés avec succès
- **EXPLAIN PLAN** fonctionne maintenant correctement
- **Plans d'exécution** affichés avec détails complets
- **Erreurs SQL** résolues (plus de "SP2-0734")

---

## 🔍 TEST 3 CORRIGÉ : REQUÊTES MULTI-CRITÈRES (AND/OR)

### Observations principales

#### **Cardinalités réelles mesurées :**
- `genre='Action'` : **990 tuples** (9.9% de la table)
- `annee=2000` : **177 tuples** (1.77% de la table)
- `genre='Action' AND annee=2000` : **14 tuples** (0.14% de la table)
- `duree=120` : **56 tuples** (0.56% de la table)
- `genre='Action' AND annee=2000 AND duree=120` : **0 tuples**

#### **Plans d'exécution obtenus :**

**1. BITMAP AND fonctionnel :**
```
|   2 |   BITMAP CONVERSION TO ROWIDS       |
|   3 |    BITMAP AND                       |
|   4 |     BITMAP CONVERSION FROM ROWIDS   |
|*  5 |      INDEX RANGE SCAN               | IDX_FILM_ANNEE
|   6 |     BITMAP CONVERSION FROM ROWIDS   |
|*  7 |      INDEX RANGE SCAN               | IDX_FILM_GENRE
```

**2. Requêtes OR complexes :**
```
|   4 |     BITMAP OR                       |
|   5 |      BITMAP CONVERSION FROM ROWIDS  |
|*  6 |       INDEX RANGE SCAN              | IDX_FILM_ANNEE (2000)
|*  8 |       INDEX RANGE SCAN              | IDX_FILM_ANNEE (2010)
|* 10 |       INDEX RANGE SCAN              | IDX_FILM_ANNEE (2020)
```

### Points clés identifiés :

1. **✅ BITMAP AND/OR opérationnel** : Oracle combine correctement les index avec opérations bitmap
2. **⚠️ Sélectivité faible** : Certaines requêtes utilisent FULL TABLE SCAN malgré les index
3. **✅ Hints partiellement respectés** : INDEX_COMBINE fonctionne quand les index existent
4. **❌ Index manquants** : Erreurs "index doesn't exist" pour les hints sur index BITMAP

---

## 🔍 TEST 4 CORRIGÉ : INDEX COMPOSITES

### Problèmes majeurs identifiés :

#### **1. Optimiseur ignore les index composites**
Toutes les requêtes utilisent `TABLE ACCESS FULL` même après création des index :
- `idx_comp_genre_annee` créé mais non utilisé
- `idx_comp_annee_genre` créé mais non utilisé  
- `idx_comp_trois` (genre, annee, duree) créé mais non utilisé

#### **2. Hints ignorés systématiquement**
```
Hint Report: Total hints for statement: 1 (U - Unused (1))
U - INDEX(FILM idx_comp_genre_annee) / index specified in the hint doesn't exist
```

#### **3. Function-Based Index non reconnu**
L'index `idx_upper_titre` est créé mais Oracle utilise FULL SCAN pour `UPPER(titre)='...'`

### Coût estimé constant :
- **FULL TABLE SCAN** : Cost=68, Time=00:00:01 pour toutes les requêtes
- Pas d'utilisation d'index malgré la sélectivité

---

## 🚨 DIAGNOSTIC REQUIS

### Causes probables du problème :

1. **Statistiques obsolètes** après création des index
2. **Index non visibles** ou dans un état invalide
3. **Seuil de coût** : Oracle estime FULL SCAN plus efficace
4. **Paramètres d'optimisation** non adaptés

### Actions recommandées :

1. **Exécuter diagnostic_index.sql** pour vérifier :
   - État des index (VALID/INVALID)
   - Statistiques à jour
   - Visibilité des index

2. **Mise à jour forcée des statistiques** :
   ```sql
   EXEC DBMS_STATS.GATHER_TABLE_STATS(NULL, 'FILM', CASCADE => TRUE);
   ```

3. **Tests avec hints spécifiques** :
   ```sql
   SELECT /*+ FIRST_ROWS(1) */ * FROM FILM WHERE genre='Action';
   ```

---

## 📊 RÉSULTATS EXPLOITABLES

Malgré les problèmes d'index, nous avons obtenu :

### ✅ **Plans BITMAP fonctionnels** (Test 3)
- Démonstration des opérations BITMAP AND/OR
- Cardinalités réelles vs estimées
- Comparaison avec/sans hints

### ✅ **Données de cardinalité précises**
- Distribution réelle des valeurs dans la table
- Calcul de sélectivité pour différents prédicats
- Impact des combinaisons de critères

### ✅ **Comportement de l'optimiseur**
- Choix entre index et full scan
- Gestion des hints
- Estimation des coûts

---

## 🎯 CONCLUSIONS PRÉLIMINAIRES

1. **Scripts corrigés fonctionnels** : EXPLAIN PLAN opérationnel
2. **Données riches** pour l'analyse des plans d'exécution
3. **Problème technique** : Index composites non reconnus
4. **Solution** : Diagnostic approfondi requis pour finaliser l'analyse

**Prochaine étape :** Exécuter `@scripts/diagnostic_index.sql` sur butor pour identifier la cause du problème d'index.