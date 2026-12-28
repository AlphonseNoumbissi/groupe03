-- =====================================================================
-- 05b_tests_rejet.sql -- Tests de rejet CT-03, CT-04, CT-05 (MySQL 8.4)
-- Projet "Factures & Devis" (NAFSIM SARL, fictive)
-- Dans ces tests, c'est l'ERREUR qui est le succes : la base doit REFUSER.
-- Mode d'emploi : executer UN bloc a la fois (selectionner le bloc, puis
-- cliquer sur l'eclair). Apres un bloc B, C ou D, taper : ROLLBACK;
-- =====================================================================
USE factures_devis;

-- ============ BLOC A : CT-03 (prix a 0) ==============================
-- Attendu : ERROR 3819 ... Check constraint 'ck_article_prix' is violated.
UPDATE article SET prix_catalogue_ht = 0 WHERE ref_article = 'PROT-001';

-- ============ BLOC B : CT-03 (quantite -2) ===========================
-- Attendu : ERROR 3819 ... Check constraint 'ck_ligne_nature' is violated.
START TRANSACTION;
INSERT INTO utilisateur (login, nom_utilisateur, hash_mot_de_passe, role)
VALUES ('test_rejet', 'Utilisateur test rejet', 'hash_de_test', 'COMMERCIAL');
SET @u = LAST_INSERT_ID();
SELECT code_client, id_adresse INTO @c, @a
  FROM adresse WHERE nature_adresse = 'FACTURATION' ORDER BY id_adresse LIMIT 1;
SELECT code_taux INTO @t FROM taux_tva ORDER BY code_taux LIMIT 1;
INSERT INTO document (type_document, id_utilisateur, code_taux, code_client, id_adresse_facturation)
VALUES ('DEVIS', @u, @t, @c, @a);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document) VALUES (@d);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures');
-- operation interdite :
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, pu_applique_ht, ref_article)
VALUES (@d, 1, 1, 'Quantite negative', -2, 4500, 'PROT-001');
-- puis taper : ROLLBACK;

-- ============ BLOC C : CT-04 (designation en double) =================
-- Attendu : ERROR 1062 ... Duplicate entry ... for key 'article.uq_article_designation'.
UPDATE article SET designation = 'Disjoncteur DPN 16A' WHERE ref_article = 'CABL-001';

-- ============ BLOC D : CT-05 (facture emise non modifiable) ==========
-- Attendu : ERROR 1644 ... Ce document est emis : il ne peut plus etre modifie ...
START TRANSACTION;
INSERT INTO utilisateur (login, nom_utilisateur, hash_mot_de_passe, role)
VALUES ('test_rejet5', 'Utilisateur test CT-05', 'hash_de_test', 'COMMERCIAL');
SET @u = LAST_INSERT_ID();
SELECT code_client, id_adresse INTO @c, @a
  FROM adresse WHERE nature_adresse = 'FACTURATION' ORDER BY id_adresse LIMIT 1;
SELECT code_taux INTO @t FROM taux_tva ORDER BY code_taux LIMIT 1;
INSERT INTO document (type_document, id_utilisateur, code_taux, code_client, id_adresse_facturation)
VALUES ('FACTURE', @u, @t, @c, @a);
SET @f = LAST_INSERT_ID();
INSERT INTO facture (id_document) VALUES (@f);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@f, 1, 'Fournitures');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, pu_applique_ht, ref_article)
VALUES (@f, 1, 1, 'Disjoncteur', 1, 4500, 'PROT-001');
-- on emet la facture (numero de test, annule par le ROLLBACK)
UPDATE document SET statut = 'EMISE', numero = 'FAC-1901-0001', date_emission = CURRENT_DATE
 WHERE id_document = @f;
-- operation interdite :
UPDATE ligne SET quantite = 2 WHERE id_document = @f;
-- puis taper : ROLLBACK;
