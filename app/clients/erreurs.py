# Traduit une erreur MySQL en message français clair (règle 8 du plan, §4.5).
# On lit d'abord le NOM de la contrainte dans le texte de l'erreur (d'où l'obligation
# de les nommer dans 02_contraintes_triggers.sql), puis le numéro d'erreur en secours.

# Nom de contrainte -> message affiché
PAR_CONTRAINTE = {
    "uq_article_designation": "Un article portant cette désignation existe déjà.",
    "ck_article_prix": "Le prix unitaire doit être strictement positif.",
    "uq_client_niu": "Ce NIU est déjà utilisé par un autre client.",
    "ck_client_niu_morale": "Le NIU est obligatoire pour une personne morale.",
    "ck_client_type": "Le type de client doit être « personne physique » ou « personne morale ».",
    "ck_adresse_nature": "La nature de l'adresse doit être FACTURATION ou CHANTIER.",
    "fk_document_client": "Ce client a des documents : archivez-le au lieu de le supprimer.",
    "fk_adresse_client": "Ce client a des adresses : archivez-le au lieu de le supprimer.",
}

# Numéro d'erreur MySQL -> message général (si le nom de la contrainte est inconnu)
PAR_NUMERO = {
    1062: "Cette valeur existe déjà : elle doit être unique.",
    3819: "Une valeur saisie ne respecte pas une règle de contrôle.",
    1451: "Cet élément est utilisé ailleurs : il ne peut pas être supprimé.",
    1452: "Une référence choisie n'existe pas.",
}


def traduire_erreur(exc):
    # exc.args[0] : numéro d'erreur MySQL ; exc.args[1] : texte technique
    numero = exc.args[0] if exc.args and isinstance(exc.args[0], int) else None
    texte = str(exc.args[1]) if len(exc.args) > 1 else ""
    # Les refus des déclencheurs (1644) sont déjà écrits en français dans la base :
    # on les affiche tels quels
    if numero == 1644 and texte:
        return texte
    for nom, message in PAR_CONTRAINTE.items():
        if nom in texte:
            return message
    return PAR_NUMERO.get(numero, "Opération impossible. Vérifiez les informations saisies.")
