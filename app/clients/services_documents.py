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


def _lignes_en_dict(c, sql, params):
    c.execute(sql, params)
    colonnes = [col[0] for col in c.description]
    return [dict(zip(colonnes, ligne)) for ligne in c.fetchall()]


def get_detail_document(id_document):
    # Tout ce qu'il faut pour le PDF ; None si le document n'existe pas.
    # Les montants sont calculés par SQL (mêmes arrondis que v_totaux_section)
    with connection.cursor() as c:
        entetes = _lignes_en_dict(c, """
            SELECT d.id_document, d.type_document, d.numero, d.statut,
                   d.date_creation, d.date_emission, d.taux_remise,
                   d.exonere, d.motif_exoneration,
                   cl.code_client, cl.type_client, cl.nom_client, cl.niu_client,
                   cl.telephone, cl.email,
                   DATE_ADD(d.date_emission, INTERVAL dv.duree_validite_jours DAY) AS date_validite,
                   f.date_echeance, dev.numero AS numero_devis_origine,
                   av.motif_avoir, fc.numero AS numero_facture_corrigee,
                   v.ht_brut, v.remise, v.net_ht, v.taux_tva, v.tva, v.total_ttc,
                   d.id_adresse_facturation, d.id_adresse_execution
              FROM document d
              JOIN client cl ON cl.code_client = d.code_client
              JOIN v_totaux_document v ON v.id_document = d.id_document
              LEFT JOIN devis dv ON dv.id_document = d.id_document
              LEFT JOIN facture f ON f.id_document = d.id_document
              LEFT JOIN document dev ON dev.id_document = f.id_devis_origine
              LEFT JOIN avoir av ON av.id_document = d.id_document
              LEFT JOIN document fc ON fc.id_document = av.id_facture_corrigee
             WHERE d.id_document = %s""", [id_document])
        if not entetes:
            return None
        document = entetes[0]

        # Les deux adresses (celle d'exécution est facultative)
        for cle, champ in (("adresse_facturation", "id_adresse_facturation"),
                           ("adresse_execution", "id_adresse_execution")):
            adresses = _lignes_en_dict(c, """
                SELECT rue, quartier, ville, boite_postale
                  FROM adresse WHERE id_adresse = %s""", [document.pop(champ)])
            document[cle] = adresses[0] if adresses else None

        sections = _lignes_en_dict(c, """
            SELECT num_section, titre_section, sous_total_ht
              FROM v_totaux_section WHERE id_document = %s
             ORDER BY num_section""", [id_document])
        lignes = _lignes_en_dict(c, """
            SELECT l.num_section, l.num_ligne, l.libelle_ligne, a.code_unite,
                   l.quantite, l.nb_jours, l.nb_personnes, l.pu_applique_ht,
                   CASE WHEN l.quantite IS NOT NULL
                        THEN ROUND(l.quantite * l.pu_applique_ht, 0)
                        ELSE ROUND(l.nb_jours * l.nb_personnes * l.pu_applique_ht, 0)
                   END AS montant_ht
              FROM ligne l JOIN article a ON a.ref_article = l.ref_article
             WHERE l.id_document = %s
             ORDER BY l.num_section, l.num_ligne""", [id_document])
    for section in sections:
        section["lignes"] = [l for l in lignes if l["num_section"] == section["num_section"]]
    document["sections"] = sections
    return document
