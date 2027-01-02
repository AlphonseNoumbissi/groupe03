from django.db import connection

# Types de documents que chaque rôle peut émettre (matrice du plan, §4.4)
TYPES_PAR_ROLE = {
    "ADMIN": ("DEVIS", "FACTURE"),
    "COMMERCIAL": ("DEVIS",),
    "COMPTABLE": ("FACTURE",),
}


def lister_documents(role):
    # Les totaux viennent de la vue SQL, jamais d'un calcul Python
    types = TYPES_PAR_ROLE[role]
    marques = ", ".join(["%s"] * len(types))
    with connection.cursor() as c:
        c.execute(
            "SELECT id_document, type_document, numero, statut, code_client, total_ttc "
            f"FROM v_totaux_document WHERE type_document IN ({marques}) "
            "ORDER BY id_document DESC", types)
        colonnes = [col[0] for col in c.description]
        return [dict(zip(colonnes, ligne)) for ligne in c.fetchall()]


def emettre_document(id_document, id_utilisateur):
    # La procédure gère elle-même la transaction, le verrou et le numéro :
    # ne pas l'entourer de transaction.atomic()
    with connection.cursor() as c:
        c.execute("SET @id_utilisateur_courant = %s", [id_utilisateur])
        c.execute("CALL emettre_document(%s, @numero)", [id_document])
        while c.nextset():
            pass
        c.execute("SELECT @numero")
        return c.fetchone()[0]
