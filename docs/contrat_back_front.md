# Contrat back-end / front : données pour le PDF d'essai

## Utilisation

    from clients.services import get_entreprise, get_clients

    e = get_entreprise()                 # un objet, ou None si la table est vide
    clients = get_clients()              # les clients triés par code
    actifs = get_clients(actifs_seulement=True)

Ces fonctions lisent la base, rien n'est écrit en dur.
Les totaux et les numéros viendront des vues et de la procédure SQL, jamais de l'application.

## Champs de get_entreprise()

raison_sociale, sigle, forme_juridique, capital, slogan, adresse, boite_postale,
ville, telephone_1, telephone_2, email, site_web, niu, rccm, banque, rib,
mobile_money, conditions_generales, signataire_nom, signataire_qualite.

logo, cachet et signature sont vides pour l'instant : le PDF d'essai doit s'en passer.

## Champs de get_clients()

code_client, type_client (PHYSIQUE ou MORALE), nom_client, niu_client,
telephone, email, archive.

## Exemple de gabarit

Voir app/clients/templates/clients/en_tete.html.

## Pour tester chez soi

1. Même base : sql/01_schema.sql, puis sql/04_donnees_test.sql (contient la ligne entreprise).
2. .env copié depuis .env.example, avec DB_NAME=factures_devis.
3. Le compte app_factures doit avoir les droits sur factures_devis.
