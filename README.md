# Plans d'exécution Oracle

[![CI](https://github.com/yanimohellebi26/oracle-plans-execution/actions/workflows/ci.yml/badge.svg)](https://github.com/yanimohellebi26/oracle-plans-execution/actions/workflows/ci.yml)

Quand Oracle utilise-t-il un index, et quand préfère-t-il lire toute la table ? Ce TP de M1 Informatique
(Université de Bourgogne) répond par des mesures sur une base de films, d'acteurs et de rôles.
Une commande recrée la base dans Docker et rejoue tous les tests.

![Coût estimé de l'accès par index et du parcours complet selon la part de la table sélectionnée](docs/seuil.svg)

## Résultats

Mesurés sur Oracle XE 21c, et vérifiés à chaque push par la CI.

**1. Le seuil d'abandon de l'index dépend surtout de la taille des tuples et de leur rangement.**
Dernière part de la table (10 000 lignes) pour laquelle l'optimiseur garde l'index :

| Taille du commentaire | Blocs | Valeurs dispersées | Valeurs groupées |
|---:|---:|---:|---:|
| 100 octets | 244 | 0,66 % | 37,1 % |
| 500 octets | 748 | 2,02 % | 27,5 % |
| 2 000 octets | 3 394 | 9,18 % | 27,4 % |

Quand les valeurs sont dispersées, chaque ligne trouvée coûte à peu près un bloc lu. L'index perd dès que le nombre
de lignes dépasse le coût du parcours complet (68, 204 et 922). La règle « 5 à 10 % » n'est donc pas générale.

**2. Un index bitmap est petit si les valeurs se répètent, plus gros qu'un B-TREE si elles sont uniques.**

![Nombre de blocs feuilles des index B-TREE et BITMAP pour six colonnes](docs/taille_index.svg)

**3. Critères multiples.** Oracle combine les index avec `BITMAP AND` et `BITMAP OR`, y compris des index B-TREE
qu'il convertit à la volée. Pour `genre = 'Action' OR annee = 2000` (environ 11 % des films), il lit toute la table.

Les mesures brutes sont dans [`mesures/`](mesures).

## Lancer le TP

Il faut Docker avec Compose, environ 2 Go de disque et 3 Go de mémoire. Aucun client Oracle n'est nécessaire.

```bash
git clone https://github.com/yanimohellebi26/oracle-plans-execution.git
cd oracle-plans-execution
./run_tp.sh          # démarre Oracle, crée les données, lance tous les tests
./run_tp.sh stop     # supprime la base
```

Le premier lancement télécharge l'image (755 Mo). Les plans d'exécution arrivent dans `sortie/`.

| Commande | Effet |
|---|---|
| `./run_tp.sh start` | démarre la base et crée les données |
| `./run_tp.sh scripts/07_test3_multicriteres.sql` | exécute un seul script |
| `./run_tp.sh sqlplus` | ouvre une session SQL\*Plus |

Sur un serveur Oracle existant, depuis SQL\*Plus : `@scripts/00_master_init.sql`, puis `@scripts/run_all_tests.sql`.
Le compte doit avoir `ALTER SYSTEM` (vidage des caches) et l'accès aux vues `V$`.
**Le premier script supprime et recrée les tables `FILM`, `ACTEUR` et `ROLE`.**

## Contenu

| Chemin | Rôle |
|---|---|
| `scripts/00` à `04` | tables, données (10 000 films, 10 000 acteurs, 49 995 rôles), index, statistiques |
| `scripts/05` à `10` | tests guidés : seuil, B-TREE ou bitmap, AND/OR, jointures, vues `V$`, taille des tuples |
| `scripts/11`, `12` | mesures chiffrées du seuil et de la taille des index |
| `scripts/test*` | séries de tests plus longues |
| `analyses/` | analyse de chaque test, et [bilan du rejeu](analyses/analyse_rejeu.md) |
| `RAPPORT_FINAL_TP_ORACLE.md` | rapport d'origine, décembre 2025, Oracle 19c |
| `resultats/` | sorties brutes de la première exécution, avant correction des scripts |

## Tests

```bash
python3 -m unittest discover -s tests
```

Sans base, ils contrôlent les scripts, les mesures et les graphiques. Après `./run_tp.sh`, ils vérifient aussi que
chaque requête a produit son plan, sans erreur Oracle, et que les mesures n'ont pas bougé.

## Limites

- Les seuils viennent du coût **estimé** par l'optimiseur, pas du temps d'exécution.
- La table est petite et tient en mémoire ; les valeurs exactes changeraient avec une autre configuration.
- Les tests 4 à 8 du [guide d'origine](GUIDE_TESTS.md) (jointures avancées, agrégations, sous-requêtes…) ne sont pas
  dans le dépôt : leurs scripts n'ont pas été conservés.

## Licence

[MIT](LICENSE), pour les scripts et les analyses. Le sujet du TP appartient à l'enseignant et n'est pas dans le dépôt.
