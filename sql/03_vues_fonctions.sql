-- =====================================================================
-- 03_vues_fonctions.sql  --  Projet « Factures & Devis » (NAFSIM SARL)
-- MySQL 8.4 LTS | Objectif S3.5 : v_totaux_document restitue CT-01 au franc près
-- Source : MLD_de_reference.txt (vues v_totaux_section, v_totaux_document, v_reste_a_payer)
-- Exigences : EBD-05, EBD-07, EBD-08 ; §8 (arrondi half-up, une seule fois par grandeur).
-- À exécuter APRÈS 01 et 02.
-- Arrondi : ROUND() sur DECIMAL = demi-unité vers le haut (valeurs positives), sans FLOAT.
-- =====================================================================
USE factures_devis;

-- Sous-total de chaque section : fourniture = qte x PU ; main-d'oeuvre = jours x pers. x PU journalier
CREATE OR REPLACE VIEW v_totaux_section AS
SELECT s.id_document, s.num_section, s.titre_section,
       COALESCE(SUM(CASE WHEN l.quantite IS NOT NULL
                         THEN ROUND(l.quantite * l.pu_applique_ht, 0)
                         ELSE ROUND(l.nb_jours * l.nb_personnes * l.pu_applique_ht, 0) END), 0)
         AS sous_total_ht
  FROM section s
  LEFT JOIN ligne l ON l.id_document = s.id_document AND l.num_section = s.num_section
 GROUP BY s.id_document, s.num_section, s.titre_section;

-- Totaux d'un document : HT brut, remise, net HT, TVA, TTC (formules du §8)
CREATE OR REPLACE VIEW v_totaux_document AS
SELECT c.id_document, c.type_document, c.numero, c.statut, c.code_client,
       c.ht_brut, c.remise,
       c.ht_brut - c.remise                  AS net_ht,
       c.taux_applique                       AS taux_tva,
       c.tva,
       (c.ht_brut - c.remise) + c.tva        AS total_ttc
  FROM (
        SELECT b.*,
               ROUND((b.ht_brut - b.remise) * b.taux_applique / 100, 0) AS tva
          FROM (
                SELECT d.id_document, d.type_document, d.numero, d.statut, d.code_client,
                       COALESCE(t.ht_brut, 0) AS ht_brut,
                       CASE WHEN d.taux_remise > 0
                            THEN ROUND(COALESCE(t.ht_brut, 0) * d.taux_remise / 100, 0)
                            ELSE d.montant_remise END AS remise,
                       CASE WHEN d.exonere = 1 THEN 0 ELSE tv.taux END AS taux_applique
                  FROM document d
                  JOIN taux_tva tv ON tv.code_taux = d.code_taux
                  LEFT JOIN (SELECT id_document, SUM(sous_total_ht) AS ht_brut
                               FROM v_totaux_section GROUP BY id_document) t
                         ON t.id_document = d.id_document
               ) b
       ) c;

-- Reste à payer d'une facture (EF-12)
CREATE OR REPLACE VIEW v_reste_a_payer AS
SELECT v.id_document AS id_facture, v.numero, v.total_ttc,
       COALESCE(SUM(r.montant), 0)                AS total_regle,
       v.total_ttc - COALESCE(SUM(r.montant), 0)  AS reste_a_payer
  FROM v_totaux_document v
  JOIN facture f ON f.id_document = v.id_document
  LEFT JOIN reglement r ON r.id_facture = v.id_document
 GROUP BY v.id_document, v.numero, v.total_ttc;

-- Règle 2 du MLD : numérotation à l'émission, unique, séquentielle, SANS TROU (RG-14, CT-06).
-- Compteur et document mis à jour dans la MÊME transaction, avec verrou (EBD-05).
-- Attention : START TRANSACTION valide implicitement toute transaction déjà ouverte.
DELIMITER $$
CREATE PROCEDURE emettre_document(IN p_id_document BIGINT UNSIGNED,
                                  OUT p_numero VARCHAR(20))
BEGIN
  DECLARE v_type    VARCHAR(10);
  DECLARE v_statut  VARCHAR(15);
  DECLARE v_nb      INT;
  DECLARE v_annee   SMALLINT UNSIGNED;
  DECLARE v_dernier INT UNSIGNED;
  DECLARE v_prefixe VARCHAR(3);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT COUNT(*) INTO v_nb FROM document WHERE id_document = p_id_document;
  IF v_nb = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Document introuvable.';
  END IF;

  SELECT type_document, statut INTO v_type, v_statut
    FROM document WHERE id_document = p_id_document FOR UPDATE;
  IF v_statut <> 'BROUILLON' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seul un brouillon peut être émis.';
  END IF;

  -- le document doit exister dans sa table de spécialisation (D2)
  SELECT CASE v_type
           WHEN 'DEVIS'   THEN (SELECT COUNT(*) FROM devis   WHERE id_document = p_id_document)
           WHEN 'FACTURE' THEN (SELECT COUNT(*) FROM facture WHERE id_document = p_id_document)
           ELSE                (SELECT COUNT(*) FROM avoir   WHERE id_document = p_id_document)
         END INTO v_nb;
  IF v_nb = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Le document n''a pas de ligne dans sa table de spécialisation (devis, facture ou avoir).';
  END IF;

  SELECT COUNT(*) INTO v_nb FROM ligne WHERE id_document = p_id_document;
  IF v_nb = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un document sans ligne ne peut pas être émis.';
  END IF;

  SET v_annee   = YEAR(CURDATE());
  SET v_prefixe = CASE v_type WHEN 'DEVIS' THEN 'DEV' WHEN 'FACTURE' THEN 'FAC' ELSE 'AV' END;

  INSERT INTO compteur (type_document, annee, dernier_numero)
       VALUES (v_type, v_annee, 0)
  ON DUPLICATE KEY UPDATE dernier_numero = dernier_numero;

  SELECT dernier_numero INTO v_dernier
    FROM compteur WHERE type_document = v_type AND annee = v_annee FOR UPDATE;
  SET v_dernier = v_dernier + 1;
  UPDATE compteur SET dernier_numero = v_dernier
   WHERE type_document = v_type AND annee = v_annee;

  SET p_numero = CONCAT(v_prefixe, '-', v_annee, '-', LPAD(v_dernier, 4, '0'));

  -- échéance par défaut d'une facture : 30 jours (modifiable tant que c'est un brouillon)
  IF v_type = 'FACTURE' THEN
    UPDATE facture SET date_echeance = COALESCE(date_echeance, DATE_ADD(CURDATE(), INTERVAL 30 DAY))
     WHERE id_document = p_id_document;
  END IF;

  UPDATE document
     SET numero        = p_numero,
         date_emission = CURDATE(),
         statut        = CASE v_type WHEN 'DEVIS' THEN 'ENVOYE' ELSE 'EMISE' END
   WHERE id_document = p_id_document;

  COMMIT;
END$$
DELIMITER ;
