# Bilan du rejeu (décembre 2026)

Les tests de décembre 2025 laissaient des questions ouvertes : plans absents, index « ignorés », seuil « jamais
atteint ». Rejouer les scripts sur une base neuve (Oracle XE 21c) les a expliquées. Ce document complète les autres
analyses et prime sur elles quand elles se contredisent.

## Ce qui n'allait pas dans les scripts

| Symptôme | Cause | Correction |
|---|---|---|
| `cannot fetch last explain plan`, `SP2-0734`, hint « index doesn't exist » | Les lignes `PROMPT --- Test ---` finissent par `-`, le caractère de continuation de SQL\*Plus. La ligne suivante (`EXPLAIN PLAN`, `CREATE INDEX`) était avalée. | Plus de tiret final |
| Table `FILM` vide sur une base neuve | `EXEC generer_films(10000, 100);  -- …` : le commentaire entre dans le bloc PL/SQL, qui ne compile plus (`PLS-00103`) | Commentaire sur sa propre ligne |
| « Les index BITMAP n'ont pas pu être créés » | Deux index visibles sur la même colonne sont interdits (`ORA-01408`) | Second index `INVISIBLE`, ou mesure sur une copie |
| Titres introuvables d'un jour à l'autre | Le titre contenait la date du jour | Suffixe et graine aléatoire fixes |

Les index composites et l'index sur `UPPER(titre)` du test 4 n'étaient donc pas ignorés par l'optimiseur : ils
n'existaient pas. Le journal brut le montre (`resultats/test4_resultats.txt`, lignes 46 à 48) :

```
SQL> PROMPT --- Création index composite (genre, annee) ---
> CREATE INDEX idx_comp_genre_annee ON FILM(genre, annee);
--- Création index composite (genre, annee) -- CREATE INDEX idx_comp_genre_annee ON FILM(genre, annee)
```

`PROMPT` a affiché le `CREATE INDEX` au lieu de l'exécuter. Dans `correction_finale.sql`, qui crée ces index
correctement, Oracle les utilise.

## Le seuil existe, sous 1,8 %

Le test 1 commence à une année, soit 1,8 % des films. Pour des lignes de cette taille et des valeurs dispersées,
l'optimiseur abandonne l'index dès 0,66 %. Le plus petit cas testé était déjà au-dessus du seuil. Le rapport annonçait
« 5-10 % » ; cette valeur ne se retrouve ici que pour des tuples de 2 000 octets (9,18 %).

Le coût du parcours complet est le même qu'en 2025 sur Oracle 19c : 68 pour 244 blocs.

## Le facteur de regroupement compte plus que la sélectivité

Avec les mêmes données rangées dans l'ordre de la clé, le seuil passe de 0,66 % à 37,1 %. Les lignes voisines dans
l'index sont alors dans les mêmes blocs, et un bloc lu sert plusieurs fois.

## Taille des index : mesures au lieu d'estimations

| Colonne | Valeurs distinctes | Feuilles B-TREE | Feuilles BITMAP |
|---|---:|---:|---:|
| FILM.genre | 10 | 29 | 3 |
| FILM.annee | 54 | 21 | 4 |
| FILM.duree | 180 | 21 | 5 |
| ROLE.id_acteur | 9 940 | 105 | 51 |
| ACTEUR.nom | 10 000 | 31 | 44 |
| FILM.titre | 10 000 | 45 | 58 |

Sur `genre`, le bitmap est environ 10 fois plus petit, et non 25 fois comme l'estimait le calcul théorique. Sur
`id_acteur`, qui a pourtant près de 10 000 valeurs, il reste deux fois plus petit : chaque valeur revient environ cinq
fois. Le nombre de répétitions compte, pas seulement le nombre de valeurs distinctes.

Pour refaire ces mesures : `./run_tp.sh`, puis `sortie/*.csv`.
