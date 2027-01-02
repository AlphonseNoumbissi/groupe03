# Contrat back-end / front

## Règle générale

Les fonctions lisent la base, rien n'est écrit en dur.
Les totaux viennent des vues SQL et les numéros de la procédure `emettre_document`, jamais d'un calcul Python.

## Changements depuis la première version

- Nouveau : authentification et rôles, clients (recherche, création, modification, archivage),
  catalogue, montant en lettres, liste et émission des documents, messages d'erreur en français.

## Connexion et rôles (`clients.auth`)

    @connexion_requise                    # utilisateur connecté
    @role_requis("ADMIN", "COMMERCIAL")   # connecté avec l'un de ces rôles

Session : `id_utilisateur`, `nom`, `role` (ADMIN, COMMERCIAL, COMPTABLE).

## Entreprise et clients

    from clients.services import get_entreprise, get_clients
    e = get_entreprise()                      # objet, ou None si la table est vide
    clients = get_clients()                   # triés par code
    actifs = get_clients(actifs_seulement=True)

Champs entreprise : raison_sociale, sigle, forme_juridique, capital, slogan, adresse, boite_postale,
ville, telephone_1, telephone_2, email, site_web, niu, rccm, banque, rib, mobile_money,
conditions_generales, signataire_nom, signataire_qualite, logo, cachet, signature.
`logo`, `cachet` et `signature` sont des binaires, à considérer comme pouvant être vides.

Champs client : code_client, type_client (PHYSIQUE ou MORALE), nom_client, niu_client,
telephone, email, archive. Adresses : `client.adresses.all()`
(nature_adresse, rue, quartier, ville, boite_postale).

Depuis `clients.services_clients` :

- `rechercher_clients(texte)` : par nom, code ou téléphone
- `creer_client(donnees)` : crée aussi l'adresse de facturation (rue, ville obligatoires)
- `modifier_client(client, donnees)`
- `archiver_client(code_client)`

## Catalogue (`clients.services_catalogue`)

- `rechercher_articles(texte)` : par désignation ou référence
- `creer_article(donnees)` : la référence est générée
- `modifier_article(article, donnees)`

Champs : ref_article, designation, nature_article, prix_catalogue_ht, unite, famille.

## Documents (`clients.services_documents`)

- `lister_documents(role)` : liste de dictionnaires (id_document, type_document, numero, statut,
  code_client, total_ttc). `numero` est vide pour un brouillon.
- `emettre_document(id_document, id_utilisateur)` : renvoie le numéro.
  Ne pas l'entourer de `transaction.atomic()`.

## Montant en lettres (`clients.montant_lettres`)

    montant_en_lettres(894017)   # "Huit cent quatre-vingt-quatorze mille dix-sept francs CFA"

## Erreurs (`clients.erreurs`)

    try:
        ...
    except DatabaseError as exc:
        message = traduire_erreur(exc)

## Pages existantes

| URL | Contenu | Accès |
|---|---|---|
| `/connexion/`, `/deconnexion/`, `/menu/` | connexion | tous |
| `/clients/`, `/clients/nouveau/`, `/clients/<code>/modifier/`, `/clients/<code>/archiver/` | clients | voir `views_clients.py` |
| `/catalogue/`, `/catalogue/nouveau/`, `/catalogue/<ref>/modifier/` | catalogue | voir `views_catalogue.py` |
| `/documents/`, `/documents/<id>/emettre/` | liste, émission | selon le rôle |
| `/entreprise/` | aperçu de l'en-tête | ADMIN |

Gabarits : `app/clients/templates/clients/`.

## Données pour le PDF

Vues SQL disponibles :

- `v_totaux_document` : id_document, type_document, numero, statut, code_client, ht_brut, remise,
  net_ht, taux_tva, tva, total_ttc
- `v_totaux_section` : id_document, num_section, titre_section, sous_total_ht
- `v_reste_a_payer` : id_facture, numero, total_ttc, total_regle, reste_a_payer

Détail d’un document (`clients.services_documents`) :

    d = get_detail_document(id_document)   # dictionnaire, ou None

Clés : celles de `v_totaux_document`, le client, date_validite, date_echeance,
numero_devis_origine, motif_avoir, numero_facture_corrigee, adresse_facturation,
adresse_execution, et `sections` (chacune avec `sous_total_ht` et `lignes`).
La fonction ne contrôle pas le rôle : protéger la vue avec `@role_requis`.

## Pour tester chez soi

1. Base neuve : exécuter `sql/01_schema.sql`, `02_contraintes_triggers.sql`,
   `03_vues_fonctions.sql`, `04_donnees_test.sql`, dans cet ordre.
2. Créer un `.env` à la racine : DB_NAME=factures_devis, DB_USER, DB_PASSWORD, DB_HOST, DB_PORT,
   DJANGO_SECRET_KEY.
3. Donner au compte `app_factures` les droits sur `factures_devis`, dont EXECUTE.
4. `pip install -r app/requirements.txt`, puis `python app/manage.py runserver`.
