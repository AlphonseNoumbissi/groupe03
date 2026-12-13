-- =====================================================================
-- 01_schema.sql  --  Projet « Factures & Devis » (NAFSIM SARL, fictive)
-- MySQL 8.4 LTS | Source : MLD_de_reference.txt (retour R2) | EBD-01, 02, 04, 11
-- 16 tables du MLD + COMPTEUR (niveau physique). Noms de tables/colonnes = MLD.
-- Types : montants DECIMAL(14,0) (= NUMERIC(14,0)), pourcentages DECIMAL(5,2),
-- quantités DECIMAL(12,2). FLOAT/DOUBLE interdits.
-- Les clés primaires sont ici ; les contraintes nommées (UNIQUE, FK, CHECK) et les
-- déclencheurs sont dans 02_contraintes_triggers.sql.
-- Écarts assumés par rapport au MLD (à écrire dans docs/decisions.md) :
--   * Entreprise : le MLD abrège les colonnes par « . . . » ; on stocke ici les 12
--     éléments du §4 du cahier des charges (sans logo_svg : seul le PNG est stocké).
--   * Noms de tables en minuscules (portabilité Windows/Linux de MySQL) : utilisateur,
--     journal, entreprise, client, adresse, taux_tva, unite, famille, article, document,
--     devis, facture, avoir, section, ligne, reglement, compteur.
--   * Libellés d'état en codes ASCII : BROUILLON, ENVOYE, ACCEPTE, REFUSE, EXPIRE,
--     EMISE, PART_PAYEE, PAYEE, ANNULEE_AVOIR.
-- =====================================================================
CREATE DATABASE IF NOT EXISTS factures_devis
  CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE factures_devis;

CREATE TABLE utilisateur (
  id_utilisateur    INT UNSIGNED NOT NULL AUTO_INCREMENT,
  login             VARCHAR(40)  NOT NULL,
  nom_utilisateur   VARCHAR(100) NOT NULL,
  hash_mot_de_passe VARCHAR(255) NOT NULL,
  role              VARCHAR(12)  NOT NULL,          -- ADMIN | COMMERCIAL | COMPTABLE (RG-19)
  actif             TINYINT(1)   NOT NULL DEFAULT 1,
  PRIMARY KEY (id_utilisateur)
) ENGINE=InnoDB;

CREATE TABLE journal (
  id_journal     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  horodatage     DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  action         VARCHAR(20)  NOT NULL,             -- CREATION | EMISSION | ANNULATION | SUPPRESSION
  table_cible    VARCHAR(30)  NOT NULL,
  id_cible       VARCHAR(40)  NULL,
  detail         VARCHAR(255) NULL,
  id_utilisateur INT UNSIGNED NOT NULL,
  PRIMARY KEY (id_journal)
) ENGINE=InnoDB;

CREATE TABLE entreprise (                           -- une seule ligne (RG-1)
  id_entreprise      TINYINT UNSIGNED NOT NULL DEFAULT 1,
  raison_sociale     VARCHAR(120) NOT NULL,
  sigle              VARCHAR(20)  NOT NULL,
  forme_juridique    VARCHAR(40)  NOT NULL,
  capital            DECIMAL(14,0) NOT NULL,
  slogan             VARCHAR(200) NULL,
  adresse            VARCHAR(200) NOT NULL,
  boite_postale      VARCHAR(30)  NULL,
  ville              VARCHAR(60)  NOT NULL,
  telephone_1        VARCHAR(20)  NOT NULL,
  telephone_2        VARCHAR(20)  NULL,
  email              VARCHAR(120) NOT NULL,
  site_web           VARCHAR(120) NULL,
  niu                VARCHAR(40)  NOT NULL,
  rccm               VARCHAR(40)  NOT NULL,
  banque             VARCHAR(80)  NOT NULL,
  rib                VARCHAR(40)  NOT NULL,
  mobile_money       VARCHAR(20)  NULL,
  conditions_generales TEXT       NOT NULL,
  signataire_nom     VARCHAR(100) NOT NULL,
  signataire_qualite VARCHAR(60)  NOT NULL,
  logo               MEDIUMBLOB   NULL,
  cachet             MEDIUMBLOB   NULL,
  signature          MEDIUMBLOB   NULL,
  PRIMARY KEY (id_entreprise)
) ENGINE=InnoDB;

CREATE TABLE client (
  code_client  VARCHAR(12)  NOT NULL,
  type_client  VARCHAR(10)  NOT NULL,               -- PHYSIQUE | MORALE (RG-2)
  nom_client   VARCHAR(120) NOT NULL,
  niu_client   VARCHAR(40)  NULL,
  telephone    VARCHAR(20)  NULL,
  email        VARCHAR(120) NULL,
  archive      TINYINT(1)   NOT NULL DEFAULT 0,
  PRIMARY KEY (code_client)
) ENGINE=InnoDB;

CREATE TABLE adresse (
  id_adresse     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nature_adresse VARCHAR(12)  NOT NULL,             -- FACTURATION | CHANTIER (RG-3)
  rue            VARCHAR(150) NOT NULL,
  quartier       VARCHAR(60)  NULL,
  ville          VARCHAR(60)  NOT NULL,
  boite_postale  VARCHAR(30)  NULL,
  code_client    VARCHAR(12)  NOT NULL,
  PRIMARY KEY (id_adresse)
) ENGINE=InnoDB;

CREATE TABLE taux_tva (
  code_taux    VARCHAR(10)  NOT NULL,
  libelle_taux VARCHAR(60)  NOT NULL,
  taux         DECIMAL(5,2) NOT NULL,
  date_effet   DATE         NOT NULL,
  PRIMARY KEY (code_taux)
) ENGINE=InnoDB;

CREATE TABLE unite (
  code_unite    VARCHAR(3)  NOT NULL,
  libelle_unite VARCHAR(40) NOT NULL,
  PRIMARY KEY (code_unite)
) ENGINE=InnoDB;

CREATE TABLE famille (
  code_famille    VARCHAR(10) NOT NULL,
  libelle_famille VARCHAR(60) NOT NULL,
  PRIMARY KEY (code_famille)
) ENGINE=InnoDB;

CREATE TABLE article (
  ref_article       VARCHAR(20)  NOT NULL,
  designation       VARCHAR(150) NOT NULL,
  nature_article    VARCHAR(12)  NOT NULL,          -- FOURNITURE | PRESTATION
  prix_catalogue_ht DECIMAL(14,0) NOT NULL,
  code_unite        VARCHAR(3)   NOT NULL,
  code_famille      VARCHAR(10)  NOT NULL,
  PRIMARY KEY (ref_article)
) ENGINE=InnoDB;

-- Document (super-type) : devis, facture et avoir le spécialisent (D2)
CREATE TABLE document (
  id_document             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  numero                  VARCHAR(20)  NULL,        -- attribué à l'émission (RG-14)
  type_document           VARCHAR(10)  NOT NULL,    -- DEVIS | FACTURE | AVOIR
  date_creation           DATE         NOT NULL DEFAULT (CURRENT_DATE),
  date_emission           DATE         NULL,
  statut                  VARCHAR(15)  NOT NULL DEFAULT 'BROUILLON',
  taux_remise             DECIMAL(5,2)  NOT NULL DEFAULT 0,   -- % (RG-16)
  montant_remise          DECIMAL(14,0) NOT NULL DEFAULT 0,   -- ou montant, jamais les deux (D8)
  exonere                 TINYINT(1)   NOT NULL DEFAULT 0,
  motif_exoneration       VARCHAR(150) NULL,
  id_utilisateur          INT UNSIGNED NOT NULL,
  code_taux               VARCHAR(10)  NOT NULL,
  code_client             VARCHAR(12)  NOT NULL,
  id_adresse_facturation  INT UNSIGNED NOT NULL,
  id_adresse_execution    INT UNSIGNED NULL,        -- facultative
  PRIMARY KEY (id_document)
) ENGINE=InnoDB;

CREATE TABLE devis (
  id_document          BIGINT UNSIGNED NOT NULL,
  duree_validite_jours SMALLINT UNSIGNED NOT NULL DEFAULT 30,   -- RG-11
  PRIMARY KEY (id_document)
) ENGINE=InnoDB;

CREATE TABLE facture (
  id_document      BIGINT UNSIGNED NOT NULL,
  date_echeance    DATE NULL,
  id_devis_origine BIGINT UNSIGNED NULL,            -- facultative (RG-13)
  PRIMARY KEY (id_document)
) ENGINE=InnoDB;

CREATE TABLE avoir (
  id_document         BIGINT UNSIGNED NOT NULL,
  motif_avoir         VARCHAR(200) NOT NULL,
  id_facture_corrigee BIGINT UNSIGNED NOT NULL,     -- RG-15
  PRIMARY KEY (id_document)
) ENGINE=InnoDB;

CREATE TABLE section (
  id_document   BIGINT UNSIGNED NOT NULL,
  num_section   SMALLINT UNSIGNED NOT NULL,
  titre_section VARCHAR(120) NOT NULL,
  PRIMARY KEY (id_document, num_section)
) ENGINE=InnoDB;

-- Ligne : fourniture (quantite) OU main-d'oeuvre (nb_jours x nb_personnes) ; pu_applique_ht
-- = prix unitaire ou prix journalier (RG-9, RG-10)
CREATE TABLE ligne (
  id_document    BIGINT UNSIGNED NOT NULL,
  num_section    SMALLINT UNSIGNED NOT NULL,
  num_ligne      SMALLINT UNSIGNED NOT NULL,
  libelle_ligne  VARCHAR(200) NOT NULL,
  quantite       DECIMAL(12,2) NULL,
  nb_jours       DECIMAL(6,2)  NULL,
  nb_personnes   SMALLINT UNSIGNED NULL,
  pu_applique_ht DECIMAL(14,0) NOT NULL,
  ref_article    VARCHAR(20)  NOT NULL,
  PRIMARY KEY (id_document, num_section, num_ligne)
) ENGINE=InnoDB;

CREATE TABLE reglement (
  num_reglement      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  date_reglement     DATE NOT NULL,
  montant            DECIMAL(14,0) NOT NULL,
  mode_paiement      VARCHAR(15) NOT NULL,          -- ESPECES | VIREMENT | CHEQUE | MOBILE_MONEY
  reference_paiement VARCHAR(40) NULL,
  id_facture         BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (num_reglement)
) ENGINE=InnoDB;

-- Niveau physique : numérotation sans trou (EBD-05, RG-14)
CREATE TABLE compteur (
  type_document  VARCHAR(10) NOT NULL,
  annee          SMALLINT UNSIGNED NOT NULL,
  dernier_numero INT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (type_document, annee)
) ENGINE=InnoDB;
