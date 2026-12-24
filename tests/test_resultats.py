"""Contrôles des mesures et des plans produits par Oracle.

Les conclusions sont vérifiées sur mesures/*.csv (versionné). Après
./run_tp.sh, les fichiers de sortie/ sont comparés à ces mesures ; sans
sortie/, ces tests-là sont ignorés.
"""

import csv
import pathlib
import re
import unittest

RACINE = pathlib.Path(__file__).resolve().parent.parent
MESURES, SORTIE = RACINE / "mesures", RACINE / "sortie"


def lire(chemin):
    with open(chemin, newline="") as f:
        return list(csv.DictReader(f))


class Conclusions(unittest.TestCase):
    def seuils(self, cle):
        return {int(r["commentaire"]): int(r["dernier_n_avec_index"])
                for r in lire(MESURES / "seuil.csv") if r["cle"] == cle}

    def test_le_seuil_augmente_avec_la_taille_des_tuples(self):
        s = self.seuils("cle_dispersee")
        self.assertLess(s[100], s[500])
        self.assertLess(s[500], s[2000])

    def test_des_donnees_groupees_repoussent_le_seuil(self):
        dispersee, groupee = self.seuils("cle_dispersee"), self.seuils("cle_groupee")
        for taille, n in dispersee.items():
            self.assertGreater(groupee[taille], n)

    def test_l_optimiseur_prend_le_cout_le_plus_bas(self):
        for r in lire(MESURES / "cout.csv"):
            index, full = int(r["cout_index"]), int(r["cout_full_scan"])
            if index != full:
                self.assertEqual(r["choix"], "INDEX" if index < full else "FULL", r)

    def test_bitmap_plus_petit_seulement_si_les_valeurs_se_repetent(self):
        for r in lire(MESURES / "taille_index.csv"):
            unique = r["valeurs_distinctes"] == r["lignes"]
            plus_petit = int(r["feuilles_bitmap"]) < int(r["feuilles_btree"])
            self.assertEqual(plus_petit, not unique, r)


@unittest.skipUnless((SORTIE / "taille_index.csv").exists(), "lancer ./run_tp.sh d'abord")
class Rejeu(unittest.TestCase):
    def sortie(self, nom):
        return (SORTIE / f"{nom}.txt").read_text()

    def test_mesures_identiques(self):
        for nom in ("seuil.csv", "cout.csv"):
            self.assertEqual(lire(SORTIE / nom), lire(MESURES / nom), nom)

    def test_tailles_d_index_identiques_a_un_bloc_pres(self):
        """Oracle remplit la dernière feuille d'un bitmap différemment d'une création à l'autre (50 ou 51 blocs)."""
        for rejeu, mesure in zip(lire(SORTIE / "taille_index.csv"), lire(MESURES / "taille_index.csv"), strict=True):
            for champ, valeur in mesure.items():
                if champ.startswith("feuilles_"):
                    self.assertLessEqual(abs(int(rejeu[champ]) - int(valeur)), 1, mesure)
                else:
                    self.assertEqual(rejeu[champ], valeur, mesure)

    def test_aucune_erreur_oracle(self):
        for p in SORTIE.glob("*.txt"):
            self.assertNotRegex(p.read_text(), re.compile(r"^(ORA|SP2|PLS)-\d+", re.M), p.name)

    def test_tables_remplies(self):
        for table, lignes in (("ACTEUR", 10000), ("FILM", 10000)):
            self.assertRegex(self.sortie("00_master_init"), rf"(?m)^{table}\s+{lignes}\b")

    def test_chaque_explain_plan_affiche_son_plan(self):
        """Un EXPLAIN PLAN avalé par SQL*Plus se voit ici."""
        for nom in ("05_test1_seuil_index", "07_test3_multicriteres", "08_test_jointures",
                    "test1_complet", "test2_complet", "test3_complet",
                    "test1_corrige", "test2_corrige", "test3_corrige", "correction_finale"):
            sql = (RACINE / "scripts" / f"{nom}.sql").read_text()
            attendus = len(re.findall(r"^EXPLAIN PLAN FOR", sql, re.M))
            self.assertEqual(self.sortie(nom).count("Explained."), attendus, nom)
            # « >= » : AUTOTRACE affiche en plus le plan des autres requêtes.
            self.assertGreaterEqual(self.sortie(nom).count("Plan hash value"), attendus, nom)

    def test_les_index_bitmap_se_combinent(self):
        plans = self.sortie("test3_corrige")
        for operation in ("BITMAP AND", "BITMAP OR", "BITMAP INDEX SINGLE VALUE"):
            self.assertIn(operation, plans)

    def test_les_index_composites_et_fonction_servent(self):
        plans = self.sortie("correction_finale")
        self.assertRegex(plans, r"IX_(GENRE_ANNEE|ANNEE_GENRE) \|")
        self.assertIn("INDEX RANGE SCAN\t\t    | IX_UPPER_TITRE", plans)


if __name__ == "__main__":
    unittest.main()
