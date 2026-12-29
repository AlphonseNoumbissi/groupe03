# num2words écrit un nombre en toutes lettres, dans la langue demandée
from num2words import num2words


def nombre_en_lettres(n):
    # Écrit un entier en lettres, en minuscules : 2000000 -> "deux millions"
    # C'est cette fonction que le test CT-02 vérifie, cas par cas.
    n = int(n)
    if n < 0:
        raise ValueError("Le montant ne peut pas être négatif")
    return num2words(n, lang="fr")


def montant_en_lettres(montant):
    # Version pour le PDF : majuscule initiale et devise.
    # 894017 -> "Huit cent quatre-vingt-quatorze mille dix-sept francs CFA"
    n = int(montant)
    texte = nombre_en_lettres(n)

    # Règle du français : "un million de francs", "deux millions de francs"
    if n != 0 and n % 1_000_000 == 0:
        texte += " de"

    # "franc" au singulier pour 0 et 1, "francs" sinon
    unite = "franc" if n in (0, 1) else "francs"

    phrase = f"{texte} {unite} CFA"
    return phrase[0].upper() + phrase[1:]
