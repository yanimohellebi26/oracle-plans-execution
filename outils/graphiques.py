"""Génère docs/seuil.svg et docs/taille_index.svg à partir de mesures/*.csv.

Bibliothèque standard seulement : python3 outils/graphiques.py
"""

import csv
import math
import pathlib

RACINE = pathlib.Path(__file__).resolve().parent.parent
FOND, ENCRE, ENCRE2, GRILLE = "#ffffff", "#191919", "#666666", "#e4e4e4"
BLEU, ORANGE = "#257de0", "#f47230"
LARGEUR = 860


def lire(nom):
    with open(RACINE / "mesures" / nom, newline="") as f:
        return list(csv.DictReader(f))


def fr(x, chiffres=1):
    return f"{x:.{chiffres}f}".replace(".", ",")


def texte(x, y, contenu, taille=13, couleur=ENCRE2, ancre="start", gras=False):
    poids = ' font-weight="600"' if gras else ""
    return (f'<text x="{x:.1f}" y="{y:.1f}" font-size="{taille}" fill="{couleur}" '
            f'text-anchor="{ancre}"{poids}>{contenu}</text>')


def ligne(x1, y1, x2, y2, couleur, epaisseur=1):
    return (f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" '
            f'stroke="{couleur}" stroke-width="{epaisseur}"/>')


def svg(hauteur, titre, sous_titre, description, corps):
    entete = [texte(24, 34, titre, 18, ENCRE, gras=True), texte(24, 56, sous_titre)]
    return "\n".join([
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {LARGEUR} {hauteur}" role="img" '
        f'font-family="system-ui, -apple-system, Segoe UI, sans-serif">',
        f"<title>{titre}</title>", f"<desc>{description}</desc>",
        f'<rect width="{LARGEUR}" height="{hauteur}" fill="{FOND}"/>',
        *entete, *corps, "</svg>", ""])


def graphique_seuil():
    couts = [r for r in lire("cout.csv") if r["cle"] == "cle_dispersee"]
    seuils = [r for r in lire("seuil.csv") if r["cle"] == "cle_dispersee"]
    gauche, droite, haut, bas = 70, 640, 96, 420

    def x(n):  # n lignes sur 10 000, échelle log de 0,1 % à 100 %
        return gauche + (droite - gauche) * (math.log10(n) - 1) / 3

    def y(cout):  # échelle log de 10 à 10 000
        return bas - (bas - haut) * (math.log10(cout) - 1) / 3

    corps = [texte(24, 84, "Coût estimé (échelle log)", 12)]
    for c in (10, 100, 1000, 10000):
        corps += [ligne(gauche, y(c), droite, y(c), GRILLE),
                  texte(gauche - 8, y(c) + 4, f"{c:,}".replace(",", " "), 12, ancre="end")]
    for n, etiquette in ((10, "0,1 %"), (100, "1 %"), (1000, "10 %"), (10000, "100 %")):
        corps.append(texte(x(n), bas + 22, etiquette, 12, ancre="middle"))
    corps.append(texte((gauche + droite) / 2, bas + 46,
                       "Part de la table sélectionnée (échelle log)", 12, ancre="middle"))

    for s in seuils:
        full = next(int(r["cout_full_scan"]) for r in couts if r["commentaire"] == s["commentaire"])
        corps += [ligne(gauche, y(full), droite, y(full), ORANGE, 2),
                  texte(droite + 12, y(full) + 4,
                        f"Full scan, commentaire {s['commentaire']} o", 13, ENCRE)]

    # Le coût par index ne dépend presque pas de la taille des tuples : une seule courbe.
    pts = [(x(int(r["n"])), y(int(r["cout_index"]))) for r in couts if r["commentaire"] == "500"]
    corps.append('<polyline fill="none" stroke="%s" stroke-width="2" stroke-linejoin="round" points="%s"/>'
                 % (BLEU, " ".join(f"{a:.1f},{b:.1f}" for a, b in pts)))
    corps.append(texte(droite + 12, pts[-1][1] + 4, "Accès par index", 13, ENCRE))

    for s in seuils:
        n = int(s["dernier_n_avec_index"])
        full = next(int(r["cout_full_scan"]) for r in couts if r["commentaire"] == s["commentaire"])
        corps += [f'<circle cx="{x(n):.1f}" cy="{y(full):.1f}" r="6" fill="{ENCRE}" '
                  f'stroke="{FOND}" stroke-width="2"/>',
                  texte(x(n) - 12, y(full) - 10, f"{fr(n / 100, 2)} %", 14, ENCRE, "end", True)]
    return svg(490, "À partir de quand Oracle abandonne-t-il l'index ?",
               "Table de 10 000 lignes, valeurs dispersées. Point : dernière sélectivité où l'optimiseur garde l'index.",
               "Le coût par index croît avec le nombre de lignes, celui du parcours complet est constant ; "
               "leur croisement donne le seuil, qui augmente avec la taille des tuples.", corps)


def graphique_taille():
    lignes = lire("taille_index.csv")
    gauche, droite, haut, pas = 250, 780, 112, 58
    maxi = max(int(r[c]) for r in lignes for c in ("feuilles_btree", "feuilles_bitmap"))
    corps = []
    for i, (couleur, nom) in enumerate(((BLEU, "B-TREE"), (ORANGE, "BITMAP"))):
        corps += [f'<rect x="{24 + i * 90}" y="74" width="12" height="12" rx="3" fill="{couleur}"/>',
                  texte(42 + i * 90, 85, nom, 13, ENCRE)]
    for i, r in enumerate(lignes):
        y0 = haut + i * pas
        distinctes = f"{int(r['valeurs_distinctes']):,}".replace(",", " ")
        corps += [texte(gauche - 14, y0 + 16, f"{r['table']}.{r['colonne'].lower()}", 14, ENCRE, "end"),
                  texte(gauche - 14, y0 + 33, f"{distinctes} valeurs distinctes", 12, ancre="end")]
        for j, (cle, couleur) in enumerate((("feuilles_btree", BLEU), ("feuilles_bitmap", ORANGE))):
            v = int(r[cle])
            w = max(4, (droite - gauche) * v / maxi)
            yb = y0 + j * 20
            corps += [f'<path d="M{gauche} {yb}h{w - 4:.1f}a4 4 0 0 1 4 4v10a4 4 0 0 1 -4 4h-{w - 4:.1f}z" '
                      f'fill="{couleur}"/>', texte(gauche + w + 8, yb + 14, str(v), 13, ENCRE)]
    corps.append(ligne(gauche, haut - 6, gauche, haut + len(lignes) * pas - 14, ENCRE2))
    return svg(haut + len(lignes) * pas + 10, "Taille des index : B-TREE ou BITMAP ?",
               "Nombre de blocs feuilles (8 Ko), même colonne indexée des deux façons",
               "L'index bitmap est bien plus petit quand la colonne a peu de valeurs distinctes, "
               "et plus gros quand chaque valeur est unique.", corps)


def generer():
    return {"seuil.svg": graphique_seuil(), "taille_index.svg": graphique_taille()}


if __name__ == "__main__":
    (RACINE / "docs").mkdir(exist_ok=True)
    for nom, contenu in generer().items():
        (RACINE / "docs" / nom).write_text(contenu)
        print("docs/" + nom)
