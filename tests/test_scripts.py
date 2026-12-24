"""Contrôles statiques des scripts SQL : aucun Oracle nécessaire.

Chaque règle correspond à un bug réellement rencontré dans ce TP.
"""

import pathlib
import re
import sys
import unittest

RACINE = pathlib.Path(__file__).resolve().parent.parent
SCRIPTS = sorted((RACINE / "scripts").glob("*.sql"))
sys.path.insert(0, str(RACINE / "outils"))

import graphiques  # noqa: E402


def lignes_fautives(motif):
    return [f"{p.name}:{i}: {ligne}" for p in SCRIPTS
            for i, ligne in enumerate(p.read_text().splitlines(), 1) if re.search(motif, ligne)]


class ScriptsSql(unittest.TestCase):
    def test_scripts_trouves(self):
        self.assertGreater(len(SCRIPTS), 20)

    def test_prompt_ne_finit_pas_par_un_tiret(self):
        """Un « - » final est une continuation SQL*Plus : la ligne suivante est avalée."""
        self.assertEqual(lignes_fautives(r"^PROMPT\b.*-\s*$"), [])

    def test_pas_de_commentaire_apres_exec(self):
        """« EXEC p(1); -- note » ne compile pas : FILM restait vide."""
        self.assertEqual(lignes_fautives(r"^EXEC\b.*;\s*--"), [])

    def test_pas_de_chemin_personnel(self):
        self.assertEqual(lignes_fautives(r"/home\d*/"), [])

    def test_les_scripts_appeles_existent(self):
        for p in SCRIPTS:
            for appel in re.findall(r"^@(\S+)", p.read_text(), re.M):
                self.assertTrue((RACINE / appel).is_file(), f"{p.name} appelle {appel}")

    def test_donnees_reproductibles(self):
        for nom in ("02_insertion_donnees.sql", "10_variation_taille_tuples.sql"):
            contenu = (RACINE / "scripts" / nom).read_text()
            self.assertIn("DBMS_RANDOM.SEED", contenu)
            self.assertNotIn("SYSDATE", contenu)


class Graphiques(unittest.TestCase):
    def test_a_jour_avec_les_mesures(self):
        for nom, contenu in graphiques.generer().items():
            self.assertEqual((RACINE / "docs" / nom).read_text(), contenu,
                             f"docs/{nom} : relancer python3 outils/graphiques.py")


if __name__ == "__main__":
    unittest.main()
