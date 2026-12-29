import csv
from pathlib import Path

from django.conf import settings
from django.test import SimpleTestCase

from .montant_lettres import montant_en_lettres, nombre_en_lettres

# Le fichier des cas est à la racine du dépôt : tests/ct02_montant_lettres.csv
CSV_CT02 = settings.BASE_DIR.parent / "tests" / "ct02_montant_lettres.csv"


class CT02Test(SimpleTestCase):
    # SimpleTestCase : pas besoin de la base de données

    def test_14_cas_du_fichier(self):
        # Lit chaque ligne du CSV : colonnes montant et attendu, séparées par ";"
        with open(CSV_CT02, newline="", encoding="utf-8") as f:
            cas = list(csv.DictReader(f, delimiter=";"))
        self.assertEqual(len(cas), 14)
        for ligne in cas:
            # subTest affiche le cas fautif sans arrêter les autres
            with self.subTest(montant=ligne["montant"]):
                self.assertEqual(nombre_en_lettres(ligne["montant"]), ligne["attendu"])

    def test_phrase_complete_ct01(self):
        # TTC du devis de référence CT-01
        self.assertEqual(
            montant_en_lettres(894017),
            "Huit cent quatre-vingt-quatorze mille dix-sept francs CFA")

    def test_million_et_singulier(self):
        self.assertEqual(montant_en_lettres(2000000), "Deux millions de francs CFA")
        self.assertEqual(montant_en_lettres(1), "Un franc CFA")

    def test_negatif_refuse(self):
        with self.assertRaises(ValueError):
            montant_en_lettres(-5)
