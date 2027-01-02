-- =====================================================================
-- 02_contraintes_triggers.sql  --  Projet « Factures & Devis » (NAFSIM SARL)
-- MySQL 8.4 LTS | Objectif S3.4 : au moins 25 contraintes NOMMÉES
-- Source : MLD_de_reference.txt (contraintes déclaratives + 6 règles par déclencheurs)
-- Exigences : EBD-03, EBD-06 ; RG-2, 4, 5, 9-10, 14-18, 20 ; D2, D7, D8 ; CT-03, 04, 05.
-- À exécuter APRÈS 01_schema.sql, avec le client mysql (DELIMITER).
-- Une PRIMARY KEY MySQL se nomme toujours « PRIMARY » (non renommable) : elles sont dans 01.
-- ON DELETE : RESTRICT partout (archiver plutôt que supprimer), sauf la spécialisation
-- (devis/facture/avoir), les sections et les lignes d'un BROUILLON supprimé (CASCADE) ;
-- l'immuabilité des documents émis est gardée par les déclencheurs sur document.
-- Aucun CHECK n'est posé sur une colonne soumise à un CASCADE (limite MySQL, erreur 3823).
-- =====================================================================
USE factures_devis;

-- ---------------------------------------------------------------------
-- A. UNIQUE (MLD : login, designation, numero, libelle_famille, date_effet, niu_client)
-- ---------------------------------------------------------------------
ALTER TABLE utilisateur ADD CONSTRAINT uq_utilisateur_login   UNIQUE (login);
ALTER TABLE article     ADD CONSTRAINT uq_article_designation UNIQUE (designation);       -- CT-04
ALTER TABLE document    ADD CONSTRAINT uq_document_numero     UNIQUE (numero);            -- RG-14 (NULL multiples permis)
ALTER TABLE famille     ADD CONSTRAINT uq_famille_libelle     UNIQUE (libelle_famille);
ALTER TABLE taux_tva    ADD CONSTRAINT uq_taux_tva_date_effet UNIQUE (date_effet);
ALTER TABLE client      ADD CONSTRAINT uq_client_niu          UNIQUE (niu_client);        -- si renseigné
ALTER TABLE unite       ADD CONSTRAINT uq_unite_libelle       UNIQUE (libelle_unite);     -- ajout justifié : liste fermée sans doublon

-- ---------------------------------------------------------------------
-- B. CLÉS ÉTRANGÈRES au niveau table
-- ---------------------------------------------------------------------
ALTER TABLE journal
  ADD CONSTRAINT fk_journal_utilisateur FOREIGN KEY (id_utilisateur)
      REFERENCES utilisateur (id_utilisateur) ON UPDATE RESTRICT ON DELETE RESTRICT;
ALTER TABLE adresse
  ADD CONSTRAINT fk_adresse_client FOREIGN KEY (code_client)
      REFERENCES client (code_client) ON UPDATE RESTRICT ON DELETE RESTRICT;
ALTER TABLE article
  ADD CONSTRAINT fk_article_unite FOREIGN KEY (code_unite)
      REFERENCES unite (code_unite) ON UPDATE RESTRICT ON DELETE RESTRICT,
  ADD CONSTRAINT fk_article_famille FOREIGN KEY (code_famille)
      REFERENCES famille (code_famille) ON UPDATE RESTRICT ON DELETE RESTRICT;
ALTER TABLE document
  ADD CONSTRAINT fk_document_utilisateur FOREIGN KEY (id_utilisateur)
      REFERENCES utilisateur (id_utilisateur) ON UPDATE RESTRICT ON DELETE RESTRICT,
  ADD CONSTRAINT fk_document_taux_tva FOREIGN KEY (code_taux)
      REFERENCES taux_tva (code_taux) ON UPDATE RESTRICT ON DELETE RESTRICT,
  ADD CONSTRAINT fk_document_client FOREIGN KEY (code_client)
      REFERENCES client (code_client) ON UPDATE RESTRICT ON DELETE RESTRICT,
  ADD CONSTRAINT fk_document_adresse_fact FOREIGN KEY (id_adresse_facturation)
      REFERENCES adresse (id_adresse) ON UPDATE RESTRICT ON DELETE RESTRICT,
  ADD CONSTRAINT fk_document_adresse_exec FOREIGN KEY (id_adresse_execution)
      REFERENCES adresse (id_adresse) ON UPDATE RESTRICT ON DELETE RESTRICT;
ALTER TABLE devis
  ADD CONSTRAINT fk_devis_document FOREIGN KEY (id_document)
      REFERENCES document (id_document) ON UPDATE RESTRICT ON DELETE CASCADE;
ALTER TABLE facture
  ADD CONSTRAINT fk_facture_document FOREIGN KEY (id_document)
      REFERENCES document (id_document) ON UPDATE RESTRICT ON DELETE CASCADE,
  ADD CONSTRAINT fk_facture_devis FOREIGN KEY (id_devis_origine)
      REFERENCES devis (id_document) ON UPDATE RESTRICT ON DELETE RESTRICT;
ALTER TABLE avoir
  ADD CONSTRAINT fk_avoir_document FOREIGN KEY (id_document)
      REFERENCES document (id_document) ON UPDATE RESTRICT ON DELETE CASCADE,
  ADD CONSTRAINT fk_avoir_facture FOREIGN KEY (id_facture_corrigee)
      REFERENCES facture (id_document) ON UPDATE RESTRICT ON DELETE RESTRICT;
ALTER TABLE section
  ADD CONSTRAINT fk_section_document FOREIGN KEY (id_document)
      REFERENCES document (id_document) ON UPDATE RESTRICT ON DELETE CASCADE;
ALTER TABLE ligne
  ADD CONSTRAINT fk_ligne_section FOREIGN KEY (id_document, num_section)
      REFERENCES section (id_document, num_section) ON UPDATE RESTRICT ON DELETE CASCADE,
  ADD CONSTRAINT fk_ligne_article FOREIGN KEY (ref_article)
      REFERENCES article (ref_article) ON UPDATE RESTRICT ON DELETE RESTRICT;
ALTER TABLE reglement
  ADD CONSTRAINT fk_reglement_facture FOREIGN KEY (id_facture)
      REFERENCES facture (id_document) ON UPDATE RESTRICT ON DELETE RESTRICT;

-- ---------------------------------------------------------------------
-- C. CHECK  (appliqués par MySQL >= 8.0.16)
-- ---------------------------------------------------------------------
ALTER TABLE utilisateur
  ADD CONSTRAINT ck_utilisateur_role  CHECK (role IN ('ADMIN','COMMERCIAL','COMPTABLE')),   -- RG-19
  ADD CONSTRAINT ck_utilisateur_actif CHECK (actif IN (0,1));
ALTER TABLE entreprise
  ADD CONSTRAINT ck_entreprise_unique  CHECK (id_entreprise = 1),                           -- une seule ligne
  ADD CONSTRAINT ck_entreprise_capital CHECK (capital > 0);
ALTER TABLE client
  ADD CONSTRAINT ck_client_type       CHECK (type_client IN ('PHYSIQUE','MORALE')),
  ADD CONSTRAINT ck_client_niu_morale CHECK (type_client = 'PHYSIQUE' OR niu_client IS NOT NULL),   -- RG-2
  ADD CONSTRAINT ck_client_archive    CHECK (archive IN (0,1));
ALTER TABLE adresse
  ADD CONSTRAINT ck_adresse_nature    CHECK (nature_adresse IN ('FACTURATION','CHANTIER'));
ALTER TABLE taux_tva
  ADD CONSTRAINT ck_taux_tva_plage    CHECK (taux BETWEEN 0 AND 100);
ALTER TABLE unite
  ADD CONSTRAINT ck_unite_liste       CHECK (code_unite IN ('U','ml','m2','RQ','FF','kg','h','j'));   -- RG-5
ALTER TABLE article
  ADD CONSTRAINT ck_article_nature    CHECK (nature_article IN ('FOURNITURE','PRESTATION')),
  ADD CONSTRAINT ck_article_prix      CHECK (prix_catalogue_ht > 0);                        -- CT-03, RG-4
ALTER TABLE document
  ADD CONSTRAINT ck_document_type     CHECK (type_document IN ('DEVIS','FACTURE','AVOIR')),
  ADD CONSTRAINT ck_document_statut   CHECK (
        (type_document = 'DEVIS'   AND statut IN ('BROUILLON','ENVOYE','ACCEPTE','REFUSE','EXPIRE'))
     OR (type_document = 'FACTURE' AND statut IN ('BROUILLON','EMISE','PART_PAYEE','PAYEE','ANNULEE_AVOIR'))
     OR (type_document = 'AVOIR'   AND statut IN ('BROUILLON','EMISE'))),                 -- RG-11, RG-12
  ADD CONSTRAINT ck_document_numero   CHECK (statut = 'BROUILLON' OR numero IS NOT NULL), -- MLD
  ADD CONSTRAINT ck_document_brouillon CHECK (statut <> 'BROUILLON' OR (numero IS NULL AND date_emission IS NULL)),
  ADD CONSTRAINT ck_document_emis_date CHECK (statut = 'BROUILLON' OR date_emission IS NOT NULL),
  ADD CONSTRAINT ck_document_numero_format CHECK (
        numero IS NULL
     OR (type_document = 'DEVIS'   AND numero REGEXP '^DEV-[0-9]{4}-[0-9]{4}$')
     OR (type_document = 'FACTURE' AND numero REGEXP '^FAC-[0-9]{4}-[0-9]{4}$')
     OR (type_document = 'AVOIR'   AND numero REGEXP '^AV-[0-9]{4}-[0-9]{4}$')),          -- RG-14
  ADD CONSTRAINT ck_document_remise_pct  CHECK (taux_remise BETWEEN 0 AND 100),           -- RG-16
  ADD CONSTRAINT ck_document_remise_mt   CHECK (montant_remise >= 0),
  ADD CONSTRAINT ck_document_remise_excl CHECK (NOT (taux_remise > 0 AND montant_remise > 0)),   -- D8
  ADD CONSTRAINT ck_document_exonere     CHECK (exonere IN (0,1)),
  ADD CONSTRAINT ck_document_exoneration CHECK (exonere = 0 OR motif_exoneration IS NOT NULL);   -- RG-17
ALTER TABLE devis
  ADD CONSTRAINT ck_devis_validite    CHECK (duree_validite_jours > 0);
ALTER TABLE avoir
  ADD CONSTRAINT ck_avoir_motif       CHECK (CHAR_LENGTH(TRIM(motif_avoir)) > 0);
ALTER TABLE ligne
  ADD CONSTRAINT ck_ligne_numero      CHECK (num_ligne > 0),
  ADD CONSTRAINT ck_ligne_prix        CHECK (pu_applique_ht > 0),                           -- CT-03, anomalie A8
  ADD CONSTRAINT ck_ligne_nature      CHECK (
        (quantite > 0 AND nb_jours IS NULL AND nb_personnes IS NULL)
     OR (quantite IS NULL AND nb_jours > 0 AND nb_personnes > 0));                         -- RG-9, RG-10
ALTER TABLE reglement
  ADD CONSTRAINT ck_reglement_montant CHECK (montant > 0),                                -- RG-18
  ADD CONSTRAINT ck_reglement_mode    CHECK (mode_paiement IN ('ESPECES','VIREMENT','CHEQUE','MOBILE_MONEY'));
ALTER TABLE compteur
  ADD CONSTRAINT ck_compteur_type     CHECK (type_document IN ('DEVIS','FACTURE','AVOIR')),
  ADD CONSTRAINT ck_compteur_dernier  CHECK (dernier_numero >= 0);

-- ---------------------------------------------------------------------
-- D. PROCÉDURES D'AIDE + DÉCLENCHEURS (règles 1 à 6 du MLD)
--  1 immuabilité (RG-15)  2 numérotation : voir emettre_document dans 03  3 règlements (RG-18)
--  4 adresses du client (D7)  5 type / spécialisation (D2)  6 journalisation (RG-20)
-- Messages en français clair ; SQLSTATE 45000 (-> MySQL 1644).
-- ---------------------------------------------------------------------
DELIMITER $$

-- Règle 1 : une facture ou un avoir émis (et ses sections, lignes, spécialisation) est figé
CREATE PROCEDURE verifier_document_modifiable(IN p_id_document BIGINT UNSIGNED)
BEGIN
  DECLARE v_type   VARCHAR(10);
  DECLARE v_statut VARCHAR(15);
  SELECT type_document, statut INTO v_type, v_statut
    FROM document WHERE id_document = p_id_document;
  IF v_type IN ('FACTURE','AVOIR') AND v_statut <> 'BROUILLON' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Ce document est émis : il ne peut plus être modifié. Établissez une facture d''avoir.';
  END IF;
END$$

-- Règle 4 (D7) : les adresses du document appartiennent au client du document
CREATE PROCEDURE verifier_adresses_document(IN p_code_client VARCHAR(12),
                                            IN p_adr_fact INT UNSIGNED,
                                            IN p_adr_exec INT UNSIGNED)
BEGIN
  DECLARE v_nb INT;
  SELECT COUNT(*) INTO v_nb FROM adresse
   WHERE id_adresse = p_adr_fact AND code_client = p_code_client;
  IF v_nb = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'L''adresse de facturation n''appartient pas au client du document.';
  END IF;
  IF p_adr_exec IS NOT NULL THEN
    SELECT COUNT(*) INTO v_nb FROM adresse
     WHERE id_adresse = p_adr_exec AND code_client = p_code_client;
    IF v_nb = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Le lieu d''exécution n''appartient pas au client du document.';
    END IF;
  END IF;
END$$

-- Règle 5 (D2) : type_document cohérent avec la table de spécialisation
CREATE PROCEDURE verifier_type_specialisation(IN p_id_document BIGINT UNSIGNED, IN p_type VARCHAR(10))
BEGIN
  DECLARE v_type VARCHAR(10);
  SELECT type_document INTO v_type FROM document WHERE id_document = p_id_document;
  IF v_type IS NULL OR v_type <> p_type THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Le type du document ne correspond pas à sa table de spécialisation.';
  END IF;
END$$

-- ----- document : adresses (4), immuabilité (1), journal (6) -----
CREATE TRIGGER trg_document_bi BEFORE INSERT ON document FOR EACH ROW
  CALL verifier_adresses_document(NEW.code_client, NEW.id_adresse_facturation, NEW.id_adresse_execution)$$

CREATE TRIGGER trg_document_bu BEFORE UPDATE ON document FOR EACH ROW
BEGIN
  IF OLD.type_document IN ('FACTURE','AVOIR') AND OLD.statut <> 'BROUILLON' THEN
    -- seul le statut peut évoluer (règlements, annulation par avoir)
    IF NOT (OLD.numero <=> NEW.numero)
       OR NOT (OLD.type_document <=> NEW.type_document)
       OR NOT (OLD.date_creation <=> NEW.date_creation)
       OR NOT (OLD.date_emission <=> NEW.date_emission)
       OR NOT (OLD.taux_remise <=> NEW.taux_remise)
       OR NOT (OLD.montant_remise <=> NEW.montant_remise)
       OR NOT (OLD.exonere <=> NEW.exonere)
       OR NOT (OLD.motif_exoneration <=> NEW.motif_exoneration)
       OR NOT (OLD.id_utilisateur <=> NEW.id_utilisateur)
       OR NOT (OLD.code_taux <=> NEW.code_taux)
       OR NOT (OLD.code_client <=> NEW.code_client)
       OR NOT (OLD.id_adresse_facturation <=> NEW.id_adresse_facturation)
       OR NOT (OLD.id_adresse_execution <=> NEW.id_adresse_execution) THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ce document est émis : il ne peut plus être modifié. Établissez une facture d''avoir.';
    END IF;
  END IF;
  CALL verifier_adresses_document(NEW.code_client, NEW.id_adresse_facturation, NEW.id_adresse_execution);
END$$

CREATE TRIGGER trg_document_bd BEFORE DELETE ON document FOR EACH ROW
BEGIN
  IF OLD.type_document IN ('FACTURE','AVOIR') AND OLD.statut <> 'BROUILLON' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Ce document est émis : il ne peut pas être supprimé. Établissez une facture d''avoir.';
  END IF;
END$$

-- Journal : l'application peut fixer SET @id_utilisateur_courant = <id> après la connexion ;
-- à défaut, le créateur du document est journalisé.
CREATE TRIGGER trg_document_ai AFTER INSERT ON document FOR EACH ROW
  INSERT INTO journal (action, table_cible, id_cible, detail, id_utilisateur)
  VALUES ('CREATION', 'document', NEW.id_document, CONCAT(NEW.type_document, ' brouillon'),
          COALESCE(@id_utilisateur_courant, NEW.id_utilisateur))$$

CREATE TRIGGER trg_document_au AFTER UPDATE ON document FOR EACH ROW
BEGIN
  IF OLD.statut = 'BROUILLON' AND NEW.statut <> 'BROUILLON' THEN
    INSERT INTO journal (action, table_cible, id_cible, detail, id_utilisateur)
    VALUES ('EMISSION', 'document', NEW.id_document, NEW.numero,
            COALESCE(@id_utilisateur_courant, NEW.id_utilisateur));
  ELSEIF NEW.statut = 'ANNULEE_AVOIR' AND OLD.statut <> 'ANNULEE_AVOIR' THEN
    INSERT INTO journal (action, table_cible, id_cible, detail, id_utilisateur)
    VALUES ('ANNULATION', 'document', NEW.id_document, NEW.numero,
            COALESCE(@id_utilisateur_courant, NEW.id_utilisateur));
  END IF;
END$$

CREATE TRIGGER trg_document_ad AFTER DELETE ON document FOR EACH ROW
  INSERT INTO journal (action, table_cible, id_cible, detail, id_utilisateur)
  VALUES ('SUPPRESSION', 'document', OLD.id_document,
          CONCAT(OLD.type_document, ' ', COALESCE(OLD.numero, 'brouillon')),
          COALESCE(@id_utilisateur_courant, OLD.id_utilisateur))$$

-- ----- spécialisation : type (5) et immuabilité (1) -----
CREATE TRIGGER trg_devis_bi BEFORE INSERT ON devis FOR EACH ROW
  CALL verifier_type_specialisation(NEW.id_document, 'DEVIS')$$

CREATE TRIGGER trg_facture_bi BEFORE INSERT ON facture FOR EACH ROW
BEGIN
  CALL verifier_type_specialisation(NEW.id_document, 'FACTURE');
  CALL verifier_document_modifiable(NEW.id_document);
END$$
CREATE TRIGGER trg_facture_bu BEFORE UPDATE ON facture FOR EACH ROW
  CALL verifier_document_modifiable(OLD.id_document)$$
CREATE TRIGGER trg_facture_bd BEFORE DELETE ON facture FOR EACH ROW
  CALL verifier_document_modifiable(OLD.id_document)$$

CREATE TRIGGER trg_avoir_bi BEFORE INSERT ON avoir FOR EACH ROW
BEGIN
  DECLARE v_type   VARCHAR(10);
  DECLARE v_statut VARCHAR(15);
  CALL verifier_type_specialisation(NEW.id_document, 'AVOIR');
  CALL verifier_document_modifiable(NEW.id_document);
  SELECT type_document, statut INTO v_type, v_statut
    FROM document WHERE id_document = NEW.id_facture_corrigee;
  IF v_type IS NULL OR v_type <> 'FACTURE' OR v_statut IN ('BROUILLON','ANNULEE_AVOIR') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Un avoir ne peut corriger qu''une facture émise non annulée.';
  END IF;
END$$
CREATE TRIGGER trg_avoir_bu BEFORE UPDATE ON avoir FOR EACH ROW
  CALL verifier_document_modifiable(OLD.id_document)$$
CREATE TRIGGER trg_avoir_bd BEFORE DELETE ON avoir FOR EACH ROW
  CALL verifier_document_modifiable(OLD.id_document)$$

-- ----- sections et lignes : immuabilité (1) -----
CREATE TRIGGER trg_section_bi BEFORE INSERT ON section FOR EACH ROW
  CALL verifier_document_modifiable(NEW.id_document)$$
CREATE TRIGGER trg_section_bu BEFORE UPDATE ON section FOR EACH ROW
BEGIN
  CALL verifier_document_modifiable(OLD.id_document);
  CALL verifier_document_modifiable(NEW.id_document);
END$$
CREATE TRIGGER trg_section_bd BEFORE DELETE ON section FOR EACH ROW
  CALL verifier_document_modifiable(OLD.id_document)$$

CREATE TRIGGER trg_ligne_bi BEFORE INSERT ON ligne FOR EACH ROW
  CALL verifier_document_modifiable(NEW.id_document)$$
CREATE TRIGGER trg_ligne_bu BEFORE UPDATE ON ligne FOR EACH ROW
BEGIN
  CALL verifier_document_modifiable(OLD.id_document);
  CALL verifier_document_modifiable(NEW.id_document);
END$$
CREATE TRIGGER trg_ligne_bd BEFORE DELETE ON ligne FOR EACH ROW
  CALL verifier_document_modifiable(OLD.id_document)$$

-- ----- règlements (3) : jamais au-delà du TTC ; dépend de v_totaux_document (03) -----
CREATE TRIGGER trg_reglement_bi BEFORE INSERT ON reglement FOR EACH ROW
BEGIN
  DECLARE v_statut VARCHAR(15);
  DECLARE v_ttc    DECIMAL(14,0);
  DECLARE v_paye   DECIMAL(14,0);
  -- verrou sur la facture : deux règlements simultanés se sérialisent
  SELECT statut INTO v_statut FROM document WHERE id_document = NEW.id_facture FOR UPDATE;
  IF v_statut IS NULL OR v_statut NOT IN ('EMISE','PART_PAYEE') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Un règlement ne peut être enregistré que sur une facture émise non soldée.';
  END IF;
  SELECT total_ttc INTO v_ttc FROM v_totaux_document WHERE id_document = NEW.id_facture;
  SELECT COALESCE(SUM(montant), 0) INTO v_paye FROM reglement WHERE id_facture = NEW.id_facture;
  IF v_paye + NEW.montant > v_ttc THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Ce règlement dépasse le reste à payer de la facture.';
  END IF;
END$$

CREATE TRIGGER trg_reglement_ai AFTER INSERT ON reglement FOR EACH ROW
BEGIN
  DECLARE v_ttc  DECIMAL(14,0);
  DECLARE v_paye DECIMAL(14,0);
  SELECT total_ttc INTO v_ttc FROM v_totaux_document WHERE id_document = NEW.id_facture;
  SELECT COALESCE(SUM(montant), 0) INTO v_paye FROM reglement WHERE id_facture = NEW.id_facture;
  UPDATE document SET statut = IF(v_paye >= v_ttc, 'PAYEE', 'PART_PAYEE')
   WHERE id_document = NEW.id_facture;
END$$

CREATE TRIGGER trg_reglement_bu BEFORE UPDATE ON reglement FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un règlement enregistré ne peut pas être modifié.'$$
CREATE TRIGGER trg_reglement_bd BEFORE DELETE ON reglement FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un règlement enregistré ne peut pas être supprimé.'$$

-- ----- journal en lecture seule (EF-17) -----
CREATE TRIGGER trg_journal_bu BEFORE UPDATE ON journal FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le journal d''audit ne peut pas être modifié.'$$
CREATE TRIGGER trg_journal_bd BEFORE DELETE ON journal FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le journal d''audit ne peut pas être supprimé.'$$

DELIMITER ;
