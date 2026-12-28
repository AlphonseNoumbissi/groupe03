-- =====================================================================
-- 04b_donnees_documents.sql -- Projet "Factures & Devis" (NAFSIM SARL, fictive)
-- MySQL 8.4 LTS | Suite de 04_donnees_test.sql (EBD-12, S3.6 2e partie)
-- Contenu : 3 utilisateurs, 30 devis, 18 factures + 2 avoirs, 25 reglements.
-- A charger APRES 01, 02, 03, 04. A executer UNE SEULE FOIS, script entier,
-- dans UN seul onglet (des tables temporaires y sont utilisees).
-- En cas d'erreur : taper ROLLBACK; (rien n'est alors conserve).
-- Les documents sont crees en BROUILLON puis passes a leur statut final : c'est
-- le seul chemin autorise par les declencheurs (immuabilite RG-15).
-- Les numeros sont attribues par ordre chronologique et le compteur est mis a jour
-- (EBD-05) : emettre_document continuera la suite (DEV-2026-0029, FAC-2026-0019...).
-- Les mots de passe sont FICTIFS : les vrais comptes se creent via l'application.
-- =====================================================================
USE factures_devis;
START TRANSACTION;

-- 1) Utilisateurs (RG-19 : ADMIN, COMMERCIAL, COMPTABLE)
INSERT INTO utilisateur (login, nom_utilisateur, hash_mot_de_passe, role) VALUES
  ('admin_nafsim',      'Administrateur Nafsim', 'HASH_FICTIF_A_REMPLACER', 'ADMIN'),
  ('commercial_nafsim', 'Responsable commercial', 'HASH_FICTIF_A_REMPLACER', 'COMMERCIAL'),
  ('comptable_nafsim',  'Comptable Nafsim',       'HASH_FICTIF_A_REMPLACER', 'COMPTABLE');
SELECT id_utilisateur INTO @u_adm FROM utilisateur WHERE login = 'admin_nafsim';
SELECT id_utilisateur INTO @u_com FROM utilisateur WHERE login = 'commercial_nafsim';
SELECT id_utilisateur INTO @u_cpt FROM utilisateur WHERE login = 'comptable_nafsim';

-- 2) Tables temporaires : articles, clients et adresses de facturation existants
SELECT code_taux INTO @t FROM taux_tva ORDER BY code_taux LIMIT 1;
CREATE TEMPORARY TABLE tmp_f AS
  SELECT ROW_NUMBER() OVER (ORDER BY ref_article) AS n, ref_article, designation, prix_catalogue_ht
    FROM article WHERE nature_article = 'FOURNITURE';
CREATE TEMPORARY TABLE tmp_p AS
  SELECT ROW_NUMBER() OVER (ORDER BY ref_article) AS n, ref_article, designation, prix_catalogue_ht
    FROM article WHERE nature_article = 'PRESTATION';
CREATE TEMPORARY TABLE tmp_cli AS
  SELECT ROW_NUMBER() OVER (ORDER BY c.code_client) AS n, c.code_client, MIN(a.id_adresse) AS id_adresse
    FROM client c JOIN adresse a ON a.code_client = c.code_client AND a.nature_adresse = 'FACTURATION'
   WHERE c.archive = 0 GROUP BY c.code_client;
SELECT COUNT(*) INTO @nf   FROM tmp_f;
SELECT COUNT(*) INTO @np   FROM tmp_p;
SELECT COUNT(*) INTO @ncli FROM tmp_cli;
CREATE TEMPORARY TABLE tmp_doc (code VARCHAR(6) PRIMARY KEY, id_document BIGINT UNSIGNED NOT NULL);
-- controle : doit afficher des nombres > 0 (fournitures, prestations, clients)
SELECT @nf AS fournitures, @np AS prestations, @ncli AS clients_avec_adresse_facturation, @t AS code_taux;

-- 3) 30 devis (28 emis, 2 brouillons)
-- Devis D01 : 2026-09-03 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-09-03', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(2, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 17, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(514, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(662, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 4, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(905, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 8, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(802, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0001', date_emission = '2026-09-03' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D01', @d);
-- Devis D02 : 2026-09-08 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-09-08', 'BROUILLON', 2, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(257, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 10, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(113, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(836, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(460, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 22, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(834, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 6, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(502, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0002', date_emission = '2026-09-08' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D02', @d);
-- Devis D03 : 2026-09-12 EXPIRE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-09-12', 'BROUILLON', 2, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(144, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 13, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(824, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 17, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(763, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 3, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(653, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 6, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(740, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 5, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(570, @np);
UPDATE document SET statut = 'EXPIRE', numero = 'DEV-2026-0003', date_emission = '2026-09-12' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D03', @d);
-- Devis D04 : 2026-09-17 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-09-17', 'BROUILLON', 5, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(264, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 23, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(25, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 12, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(377, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(472, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 13, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(92, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 8, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(912, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 8, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(435, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0004', date_emission = '2026-09-17' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D04', @d);
-- Devis D05 : 2026-09-22 REFUSE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-09-22', 'BROUILLON', 2, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(145, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 17, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(525, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(824, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 8, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(589, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 3, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(784, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 2, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(985, @np);
UPDATE document SET statut = 'REFUSE', numero = 'DEV-2026-0005', date_emission = '2026-09-22' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D05', @d);
-- Devis D06 : 2026-09-28 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-09-28', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(315, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(870, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 23, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(641, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 22, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(467, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 5, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(480, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0006', date_emission = '2026-09-28' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D06', @d);
-- Devis D07 : 2026-10-02 EXPIRE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-10-02', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(497, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 13, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(824, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 7, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(443, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 9, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(301, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 2, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(9, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 8, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(153, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 4, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(368, @np);
UPDATE document SET statut = 'EXPIRE', numero = 'DEV-2026-0007', date_emission = '2026-10-02' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D07', @d);
-- Devis D08 : 2026-10-07 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-10-07', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(733, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(827, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 22, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(571, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 2, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(929, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 5, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(851, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 2, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(468, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0008', date_emission = '2026-10-07' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D08', @d);
-- Devis D09 : 2026-10-12 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-10-12', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(877, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 6, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(463, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(990, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 24, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(862, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 3, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(490, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 5, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(664, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 2, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(379, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0009', date_emission = '2026-10-12' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D09', @d);
-- Devis D10 : 2026-10-16 REFUSE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-10-16', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(123, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(460, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(94, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 19, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(462, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 2, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(559, @np);
UPDATE document SET statut = 'REFUSE', numero = 'DEV-2026-0010', date_emission = '2026-10-16' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D10', @d);
-- Devis D11 : 2026-10-21 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-10-21', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(597, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 18, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(769, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 9, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(979, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 25, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(684, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 12, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(650, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 1, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(158, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0011', date_emission = '2026-10-21' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D11', @d);
-- Devis D12 : 2026-10-26 EXPIRE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-10-26', 'BROUILLON', 5, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(313, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 24, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(706, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 5, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(960, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 8, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(558, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 19, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(484, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 5, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(134, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 3, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(427, @np);
UPDATE document SET statut = 'EXPIRE', numero = 'DEV-2026-0012', date_emission = '2026-10-26' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D12', @d);
-- Devis D13 : 2026-10-30 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-10-30', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(26, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 5, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(399, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 7, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(532, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(385, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(981, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 2, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(398, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 6, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(853, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0013', date_emission = '2026-10-30' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D13', @d);
-- Devis D14 : 2026-11-04 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-11-04', 'BROUILLON', 5, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(344, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 22, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(335, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 15, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(310, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(333, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 15, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(509, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 3, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(585, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 4, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(605, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0014', date_emission = '2026-11-04' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D14', @d);
-- Devis D15 : 2026-11-09 REFUSE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-11-09', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(557, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 23, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(694, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 18, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(71, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 2, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(408, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 3, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(200, @np);
UPDATE document SET statut = 'REFUSE', numero = 'DEV-2026-0015', date_emission = '2026-11-09' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D15', @d);
-- Devis D16 : 2026-11-13 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-11-13', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(677, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 25, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(888, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 7, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(656, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 1, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(495, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 4, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(661, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0016', date_emission = '2026-11-13' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D16', @d);
-- Devis D17 : 2026-11-18 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-11-18', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(269, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(279, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(545, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 2, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(888, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 3, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(312, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0017', date_emission = '2026-11-18' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D17', @d);
-- Devis D18 : 2026-11-24 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-11-24', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(236, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(798, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 15, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(294, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 11, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(181, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 8, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(531, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 5, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(122, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0018', date_emission = '2026-11-24' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D18', @d);
-- Devis D19 : 2026-11-30 ENVOYE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-11-30', 'BROUILLON', 2, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(866, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 15, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(899, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 11, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(661, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 3, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(417, @np);
UPDATE document SET statut = 'ENVOYE', numero = 'DEV-2026-0019', date_emission = '2026-11-30' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D19', @d);
-- Devis D20 : 2026-12-03 ENVOYE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-12-03', 'BROUILLON', 5, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(274, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 22, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(575, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 18, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(586, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 2, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(221, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 4, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(569, @np);
UPDATE document SET statut = 'ENVOYE', numero = 'DEV-2026-0020', date_emission = '2026-12-03' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D20', @d);
-- Devis D21 : 2026-12-07 ENVOYE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-12-07', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(645, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 9, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(103, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(98, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(175, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 2, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(700, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 6, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(777, @np);
UPDATE document SET statut = 'ENVOYE', numero = 'DEV-2026-0021', date_emission = '2026-12-07' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D21', @d);
-- Devis D22 : 2026-12-11 ENVOYE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-12-11', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(421, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 19, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(283, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 3, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(857, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 6, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(298, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 5, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(267, @np);
UPDATE document SET statut = 'ENVOYE', numero = 'DEV-2026-0022', date_emission = '2026-12-11' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D22', @d);
-- Devis D23 : 2026-12-15 ENVOYE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-12-15', 'BROUILLON', 2, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(621, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(988, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(58, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(240, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 2, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(317, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 6, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(702, @np);
UPDATE document SET statut = 'ENVOYE', numero = 'DEV-2026-0023', date_emission = '2026-12-15' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D23', @d);
-- Devis D24 : 2026-12-18 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-12-18', 'BROUILLON', 5, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(697, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 13, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(946, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 20, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(323, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 20, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(220, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(473, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 2, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(692, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0024', date_emission = '2026-12-18' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D24', @d);
-- Devis D25 : 2026-12-20 ACCEPTE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-12-20', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(981, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 12, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(298, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 24, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(59, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(732, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 1, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(899, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 6, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(711, @np);
UPDATE document SET statut = 'ACCEPTE', numero = 'DEV-2026-0025', date_emission = '2026-12-20' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D25', @d);
-- Devis D26 : 2026-12-22 ENVOYE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-12-22', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(633, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(786, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 19, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(326, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 1, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(924, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 1, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(202, @np);
UPDATE document SET statut = 'ENVOYE', numero = 'DEV-2026-0026', date_emission = '2026-12-22' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D26', @d);
-- Devis D27 : 2026-12-23 ENVOYE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-12-23', 'BROUILLON', 2, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(592, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 5, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(38, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 12, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(535, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 5, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(611, @np);
UPDATE document SET statut = 'ENVOYE', numero = 'DEV-2026-0027', date_emission = '2026-12-23' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D27', @d);
-- Devis D28 : 2026-12-24 ENVOYE
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-12-24', 'BROUILLON', 5, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(29, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 13, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(425, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 8, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(386, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 7, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(795, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 3, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(793, @np);
UPDATE document SET statut = 'ENVOYE', numero = 'DEV-2026-0028', date_emission = '2026-12-24' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('D28', @d);
-- Devis D29 : brouillon du 2026-12-26
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-12-26', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(607, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 9, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(910, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 5, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(805, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(233, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 9, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(16, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 8, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(554, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 6, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(270, @np);
INSERT INTO tmp_doc VALUES ('D29', @d);
-- Devis D30 : brouillon du 2026-12-27
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'DEVIS', '2026-12-27', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(532, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO devis (id_document, duree_validite_jours) VALUES (@d, 30);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 2, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(566, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 17, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(665, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 5, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(839, @np);
INSERT INTO tmp_doc VALUES ('D30', @d);

-- 4) 18 factures emises (12 issues d'un devis accepte, 6 directes)
-- Facture F01 : 2026-09-08 (devis D01)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-09-08', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(2, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D01';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-10-08', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 17, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(514, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(662, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 4, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(905, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 8, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(802, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0001', date_emission = '2026-09-08' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F01', @d);
-- Facture F02 : 2026-09-13 (devis D02)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-09-13', 'BROUILLON', 2, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(257, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D02';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-10-13', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 10, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(113, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(836, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(460, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 22, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(834, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 6, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(502, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0002', date_emission = '2026-09-13' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F02', @d);
-- Facture F03 : 2026-09-15 (directe)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-09-15', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(575, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-10-15', NULL);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 22, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(57, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(860, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 8, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(642, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 2, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(481, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 4, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(993, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 7, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(949, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0003', date_emission = '2026-09-15' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F03', @d);
-- Facture F04 : 2026-09-22 (devis D04)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-09-22', 'BROUILLON', 5, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(264, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D04';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-10-22', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 23, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(25, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 12, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(377, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(472, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 13, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(92, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 8, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(912, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 8, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(435, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0004', date_emission = '2026-09-22' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F04', @d);
-- Facture F05 : 2026-10-03 (devis D06)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-10-03', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(315, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D06';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-11-02', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(870, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 23, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(641, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 22, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(467, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 5, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(480, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0005', date_emission = '2026-10-03' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F05', @d);
-- Facture F06 : 2026-10-08 (directe)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-10-08', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(496, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-11-07', NULL);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 7, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(881, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 12, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(383, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 21, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(470, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 8, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(468, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 3, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(192, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0006', date_emission = '2026-10-08' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F06', @d);
-- Facture F07 : 2026-10-12 (devis D08)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-10-12', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(733, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D08';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-11-11', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(827, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 22, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(571, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 2, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(929, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 5, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(851, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 2, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(468, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0007', date_emission = '2026-10-12' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F07', @d);
-- Facture F08 : 2026-10-17 (devis D09)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-10-17', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(877, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D09';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-11-16', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 6, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(463, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(990, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 24, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(862, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 3, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(490, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 5, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(664, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 2, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(379, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0008', date_emission = '2026-10-17' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F08', @d);
-- Facture F09 : 2026-10-20 (directe)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-10-20', 'BROUILLON', 2, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(141, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-11-19', NULL);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 17, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(833, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(719, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 1, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(814, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 5, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(86, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0009', date_emission = '2026-10-20' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F09', @d);
-- Facture F10 : 2026-10-26 (devis D11)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-10-26', 'BROUILLON', 10, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(597, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D11';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-11-25', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 18, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(769, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 9, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(979, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 25, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(684, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 12, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(650, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 1, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(158, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0010', date_emission = '2026-10-26' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F10', @d);
-- Facture F11 : 2026-11-04 (devis D13)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-11-04', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(26, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D13';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-12-04', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 5, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(399, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 7, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(532, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(385, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(981, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 2, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(398, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 6, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(853, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0011', date_emission = '2026-11-04' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F11', @d);
-- Facture F12 : 2026-11-09 (devis D14)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-11-09', 'BROUILLON', 5, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(344, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D14';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-12-09', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 22, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(335, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 15, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(310, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 4, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(333, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 15, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(509, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 3, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(585, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 4, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(605, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0012', date_emission = '2026-11-09' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F12', @d);
-- Facture F13 : 2026-11-12 (directe)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-11-12', 'BROUILLON', 5, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(551, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-12-12', NULL);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 1, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(925, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 7, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(546, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 23, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(870, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 10, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(596, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 1, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(586, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0013', date_emission = '2026-11-12' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F13', @d);
-- Facture F14 : 2026-11-18 (devis D16)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-11-18', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(677, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D16';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-12-18', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 25, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(888, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 7, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(656, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 1, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(495, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 4, 2, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(661, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0014', date_emission = '2026-11-18' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F14', @d);
-- Facture F15 : 2026-11-23 (devis D17)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-11-23', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(269, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D17';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-12-23', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(279, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(545, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 2, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(888, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 3, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(312, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0015', date_emission = '2026-11-23' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F15', @d);
-- Facture F16 : 2026-11-29 (devis D18)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-11-29', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(236, @ncli);
SET @d = LAST_INSERT_ID();
SELECT id_document INTO @dv FROM tmp_doc WHERE code = 'D18';
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2026-12-29', @dv);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 14, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(798, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 15, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(294, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 11, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(181, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 8, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(531, @np);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 2, a.designation, NULL, 5, 1, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(122, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0016', date_emission = '2026-11-29' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F16', @d);
-- Facture F17 : 2026-12-05 (directe)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-12-05', 'BROUILLON', 0, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(755, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2027-01-04', NULL);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 17, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(988, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 3, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(107, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 24, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(145, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 11, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(398, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 5, 3, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(560, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0017', date_emission = '2026-12-05' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F17', @d);
-- Facture F18 : 2026-12-14 (directe)
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'FACTURE', '2026-12-14', 'BROUILLON', 5, @u_com, @t, c.code_client, c.id_adresse FROM tmp_cli c WHERE c.n = 1 + MOD(364, @ncli);
SET @d = LAST_INSERT_ID();
INSERT INTO facture (id_document, date_echeance, id_devis_origine) VALUES (@d, '2027-01-13', NULL);
INSERT INTO section (id_document, num_section, titre_section) VALUES (@d, 1, 'Fournitures'), (@d, 2, 'Main-d''oeuvre');
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 1, a.designation, 10, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(166, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 2, a.designation, 18, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(302, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 3, a.designation, 12, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(292, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 1, 4, a.designation, 13, NULL, NULL, a.prix_catalogue_ht, a.ref_article FROM tmp_f a WHERE a.n = 1 + MOD(137, @nf);
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @d, 2, 1, a.designation, NULL, 1, 4, a.prix_catalogue_ht, a.ref_article FROM tmp_p a WHERE a.n = 1 + MOD(193, @np);
UPDATE document SET statut = 'EMISE', numero = 'FAC-2026-0018', date_emission = '2026-12-14' WHERE id_document = @d;
INSERT INTO tmp_doc VALUES ('F18', @d);

-- 5) 2 avoirs : annulation complete de 2 factures sans reglement (RG-15)
-- Avoir A1 corrigeant F03
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F03';
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'AVOIR', '2026-09-25', 'BROUILLON', taux_remise, @u_cpt, code_taux, code_client, id_adresse_facturation FROM document WHERE id_document = @f;
SET @a = LAST_INSERT_ID();
INSERT INTO avoir (id_document, motif_avoir, id_facture_corrigee) VALUES (@a, 'Annulation de la facture : erreur de commande du client', @f);
INSERT INTO section (id_document, num_section, titre_section) SELECT @a, num_section, titre_section FROM section WHERE id_document = @f;
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @a, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article FROM ligne WHERE id_document = @f;
UPDATE document SET statut = 'EMISE', numero = 'AV-2026-0001', date_emission = '2026-09-25' WHERE id_document = @a;
UPDATE document SET statut = 'ANNULEE_AVOIR' WHERE id_document = @f;
INSERT INTO tmp_doc VALUES ('A1', @a);
-- Avoir A2 corrigeant F06
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F06';
INSERT INTO document (type_document, date_creation, statut, taux_remise, id_utilisateur, code_taux, code_client, id_adresse_facturation)
  SELECT 'AVOIR', '2026-10-20', 'BROUILLON', taux_remise, @u_cpt, code_taux, code_client, id_adresse_facturation FROM document WHERE id_document = @f;
SET @a = LAST_INSERT_ID();
INSERT INTO avoir (id_document, motif_avoir, id_facture_corrigee) VALUES (@a, 'Annulation de la facture : erreur de commande du client', @f);
INSERT INTO section (id_document, num_section, titre_section) SELECT @a, num_section, titre_section FROM section WHERE id_document = @f;
INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT @a, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article FROM ligne WHERE id_document = @f;
UPDATE document SET statut = 'EMISE', numero = 'AV-2026-0002', date_emission = '2026-10-20' WHERE id_document = @a;
UPDATE document SET statut = 'ANNULEE_AVOIR' WHERE id_document = @f;
INSERT INTO tmp_doc VALUES ('A2', @a);

-- 6) 25 reglements (le montant est calcule sur le reste a payer reel : v_reste_a_payer)
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F01';
SELECT ROUND(reste_a_payer * 0.5, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-09-15', @m, 'VIREMENT', 'REG-0001', @f);
SELECT ROUND(reste_a_payer * 1, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-09-30', @m, 'VIREMENT', 'REG-0002', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F02';
SELECT ROUND(reste_a_payer * 0.5, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-09-25', @m, 'CHEQUE', 'REG-0003', @f);
SELECT ROUND(reste_a_payer * 1, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-10-10', @m, 'VIREMENT', 'REG-0004', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F04';
SELECT ROUND(reste_a_payer * 0.3, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-10-01', @m, 'MOBILE_MONEY', 'REG-0005', @f);
SELECT ROUND(reste_a_payer * 1, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-10-20', @m, 'MOBILE_MONEY', 'REG-0006', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F05';
SELECT ROUND(reste_a_payer * 0.4, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-10-15', @m, 'ESPECES', 'REG-0007', @f);
SELECT ROUND(reste_a_payer * 0.5, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-11-05', @m, 'MOBILE_MONEY', 'REG-0008', @f);
SELECT ROUND(reste_a_payer * 1, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-11-28', @m, 'VIREMENT', 'REG-0009', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F07';
SELECT ROUND(reste_a_payer * 0.4, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-10-20', @m, 'CHEQUE', 'REG-0010', @f);
SELECT ROUND(reste_a_payer * 0.5, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-10-28', @m, 'CHEQUE', 'REG-0011', @f);
SELECT ROUND(reste_a_payer * 1, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-11-10', @m, 'VIREMENT', 'REG-0012', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F08';
SELECT ROUND(reste_a_payer * 0.6, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-11-02', @m, 'VIREMENT', 'REG-0013', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F10';
SELECT ROUND(reste_a_payer * 0.5, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-11-10', @m, 'VIREMENT', 'REG-0014', @f);
SELECT ROUND(reste_a_payer * 1, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-11-20', @m, 'VIREMENT', 'REG-0015', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F11';
SELECT ROUND(reste_a_payer * 0.5, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-11-20', @m, 'MOBILE_MONEY', 'REG-0016', @f);
SELECT ROUND(reste_a_payer * 1, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-12-10', @m, 'MOBILE_MONEY', 'REG-0017', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F12';
SELECT ROUND(reste_a_payer * 0.5, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-11-18', @m, 'ESPECES', 'REG-0018', @f);
SELECT ROUND(reste_a_payer * 1, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-11-25', @m, 'ESPECES', 'REG-0019', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F14';
SELECT ROUND(reste_a_payer * 0.3, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-12-02', @m, 'CHEQUE', 'REG-0020', @f);
SELECT ROUND(reste_a_payer * 0.5, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-12-18', @m, 'ESPECES', 'REG-0021', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F15';
SELECT ROUND(reste_a_payer * 0.5, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-12-01', @m, 'VIREMENT', 'REG-0022', @f);
SELECT ROUND(reste_a_payer * 1, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-12-12', @m, 'VIREMENT', 'REG-0023', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F16';
SELECT ROUND(reste_a_payer * 0.5, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-12-15', @m, 'VIREMENT', 'REG-0024', @f);
SELECT id_document INTO @f FROM tmp_doc WHERE code = 'F17';
SELECT ROUND(reste_a_payer * 1, 0) INTO @m FROM v_reste_a_payer WHERE id_facture = @f;
INSERT INTO reglement (date_reglement, montant, mode_paiement, reference_paiement, id_facture) VALUES ('2026-12-20', @m, 'MOBILE_MONEY', 'REG-0025', @f);

-- 7) Compteurs : la numerotation continue apres les documents charges (EBD-05)
INSERT INTO compteur (type_document, annee, dernier_numero) VALUES
  ('DEVIS', 2026, 28), ('FACTURE', 2026, 18), ('AVOIR', 2026, 2)
ON DUPLICATE KEY UPDATE dernier_numero = VALUES(dernier_numero);

COMMIT;

-- 8) Controles (attendu : devis 30, factures 18, avoirs 2, reglements 25, utilisateurs 3)
SELECT (SELECT COUNT(*) FROM utilisateur) AS utilisateurs, (SELECT COUNT(*) FROM devis) AS devis,
       (SELECT COUNT(*) FROM facture) AS factures, (SELECT COUNT(*) FROM avoir) AS avoirs,
       (SELECT COUNT(*) FROM reglement) AS reglements;
SELECT type_document, statut, COUNT(*) AS nb FROM document GROUP BY type_document, statut ORDER BY type_document, statut;
