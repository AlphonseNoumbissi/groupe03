-- =====================================================================
-- test_ct01.sql -- Cas de test CT-01 (devis de reference) sur MySQL 8.4
-- Projet "Factures & Devis" (NAFSIM SARL, fictive)
-- Cree un devis brouillon de 7 lignes, lit v_totaux_document, compare au
-- cahier des charges, puis ANNULE tout (ROLLBACK) : aucune donnee conservee.
-- A executer APRES 01, 02, 03, 04. Ne rien selectionner : lancer le script entier.
-- =====================================================================
USE factures_devis;
START TRANSACTION;

-- utilisateur de test (necessaire : cle etrangere de document)
INSERT INTO utilisateur (login, nom_utilisateur, hash_mot_de_passe, role)
VALUES ('test_ct01', 'Utilisateur test CT-01', 'hash_de_test', 'COMMERCIAL');
SET @u = LAST_INSERT_ID();

-- un client avec son adresse de facturation, et le taux de TVA existant
SELECT code_client, id_adresse INTO @c, @a
  FROM adresse WHERE nature_adresse = 'FACTURATION' ORDER BY id_adresse LIMIT 1;
SELECT code_taux INTO @t FROM taux_tva ORDER BY code_taux LIMIT 1;

-- le devis : remise globale de 2 %
INSERT INTO document (type_document, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
VALUES ('DEVIS', 2, @u, @t, @c, @a);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document) VALUES (@d);

INSERT INTO section (id_document, num_section, titre_section) VALUES
  (@d, 1, 'I - Fournitures'),
  (@d, 2, 'II - Main-d''oeuvre');

INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
  (@d, 1, 1, 'Disjoncteur DPN 16A',          13,   NULL, NULL,  4500, 'PROT-001'),
  (@d, 1, 2, 'Cable TH 2,5 mm2',              9,   NULL, NULL, 25000, 'CABL-001'),
  (@d, 1, 3, 'Interrupteur va-et-vient',     23,   NULL, NULL,  1500, 'APPA-001'),
  (@d, 1, 4, 'Prise de courant 2P+T',        28,   NULL, NULL,  1500, 'APPA-002'),
  (@d, 1, 5, 'Piquet de terre 2 m',           4,   NULL, NULL, 20000, 'PROT-002'),
  (@d, 2, 1, 'Saignees et passage des gaines',  NULL, 5, 3, 10000, 'MO-001'),
  (@d, 2, 2, 'Pose des appareillages, cablage, mise en service', NULL, 7, 2, 12500, 'MO-002');

-- Resultat 1 : sous-totaux attendus 440000 et 325000
SELECT num_section, titre_section, sous_total_ht FROM v_totaux_section WHERE id_document = @d;

-- Resultat 2 : totaux attendus 765000 / 15300 / 749700 / 19.25 / 144317 / 894017
SELECT ht_brut, remise, net_ht, taux_tva, tva, total_ttc,
       CASE WHEN ht_brut = 765000 AND remise = 15300 AND net_ht = 749700
             AND tva = 144317 AND total_ttc = 894017
            THEN 'CT-01 REUSSI' ELSE 'CT-01 ECHEC' END AS verdict
  FROM v_totaux_document WHERE id_document = @d;

-- on annule tout : la base revient a son etat d'avant
ROLLBACK;

-- Resultat 3 : controle, doit afficher 0 et 0
SELECT (SELECT COUNT(*) FROM document) AS documents_restants,
       (SELECT COUNT(*) FROM utilisateur) AS utilisateurs_restants;
