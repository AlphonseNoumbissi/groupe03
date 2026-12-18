# num2words écrit un nombre en toutes lettres, dans la langue demandée
from num2words import num2words


def montant_en_lettres(montant):
    # Transforme un montant entier en FCFA en texte.
    # Exemple : 894017 -> "Huit cent quatre-vingt-quatorze mille dix-sept francs CFA"
    # Le montant doit être un entier positif ou nul (pas de décimales en FCFA).
    n = int(montant)
    if n < 0:
        raise ValueError("Le montant ne peut pas être négatif")

    # num2words écrit le nombre en toutes lettres, en français
    texte = num2words(n, lang="fr")

    # Règle du français : "un million de francs", "deux millions de francs"
    # (le "de" s'ajoute quand le nombre est un nombre rond de millions)
    if n != 0 and n % 1_000_000 == 0:
        texte += " de"

    # "franc" au singulier pour 0 et 1, "francs" sinon
    unite = "franc" if n in (0, 1) else "francs"

    # Première lettre en majuscule, puis la devise
    phrase = f"{texte} {unite} CFA"
    return phrase[0].upper() + phrase[1:]
