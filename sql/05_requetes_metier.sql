-- =====================================================================
-- 05_requetes_metier.sql -- Projet "Factures & Devis" (NAFSIM SARL, fictive)
-- MySQL 8.4 LTS | Exigence EBD-13 : dix requetes metier commentees.
-- A executer APRES 01, 02, 03, 04 (et le chargement des devis/factures/reglements).
-- Lecture seule : aucune requete ne modifie la base.
-- Convention : "CA" = factures EMISE, PART_PAYEE ou PAYEE. Les factures
-- ANNULEE_AVOIR sont exclues (elles sont corrigees par un avoir, RG-15).
-- =====================================================================
USE factures_devis;

-- ---------------------------------------------------------------------
-- Q1. Chiffre d'affaires par client, avec classement (fonction de fenetre RANK).
-- Utilite : reperer les meilleurs clients.
-- ---------------------------------------------------------------------
SELECT c.code_client, c.nom_client,
       COUNT(*)            AS nb_factures,
       SUM(v.net_ht)       AS ca_ht,
       SUM(v.total_ttc)    AS ca_ttc,
       RANK() OVER (ORDER BY SUM(v.total_ttc) DESC) AS rang
  FROM v_totaux_document v
  JOIN client c ON c.code_client = v.code_client
 WHERE v.type_document = 'FACTURE'
   AND v.statut IN ('EMISE', 'PART_PAYEE', 'PAYEE')
 GROUP BY c.code_client, c.nom_client
 ORDER BY ca_ttc DESC;

-- ---------------------------------------------------------------------
-- Q2. Chiffre d'affaires par client et par mois (date d'emission).
-- Utilite : suivre l'evolution mensuelle de l'activite.
-- ---------------------------------------------------------------------
SELECT DATE_FORMAT(d.date_emission, '%Y-%m') AS mois,
       c.nom_client,
       SUM(v.net_ht)    AS ca_ht,
       SUM(v.total_ttc) AS ca_ttc
  FROM v_totaux_document v
  JOIN document d ON d.id_document = v.id_document
  JOIN client   c ON c.code_client = v.code_client
 WHERE v.type_document = 'FACTURE'
   AND v.statut IN ('EMISE', 'PART_PAYEE', 'PAYEE')
 GROUP BY DATE_FORMAT(d.date_emission, '%Y-%m'), c.code_client, c.nom_client
 ORDER BY mois, ca_ttc DESC;

-- ---------------------------------------------------------------------
-- Q3. Les 10 articles les plus factures (quantite et montant HT).
-- Fourniture : quantite ; main-d'oeuvre : jours x personnes (RG-9, RG-10).
-- ---------------------------------------------------------------------
SELECT l.ref_article, a.designation,
       SUM(COALESCE(l.quantite, l.nb_jours * l.nb_personnes)) AS quantite_vendue,
       SUM(CASE WHEN l.quantite IS NOT NULL
                THEN ROUND(l.quantite * l.pu_applique_ht, 0)
                ELSE ROUND(l.nb_jours * l.nb_personnes * l.pu_applique_ht, 0) END) AS montant_ht
  FROM ligne l
  JOIN article  a ON a.ref_article  = l.ref_article
  JOIN document d ON d.id_document  = l.id_document
 WHERE d.type_document = 'FACTURE'
   AND d.statut IN ('EMISE', 'PART_PAYEE', 'PAYEE')
 GROUP BY l.ref_article, a.designation
 ORDER BY quantite_vendue DESC
 LIMIT 10;

-- ---------------------------------------------------------------------
-- Q4. Devis a relancer : envoyes depuis au moins 7 jours, encore valides.
-- Utilite : liste de rappel pour le service commercial.
-- ---------------------------------------------------------------------
SELECT d.numero, c.nom_client, d.date_emission,
       DATE_ADD(d.date_emission, INTERVAL dv.duree_validite_jours DAY) AS date_limite,
       DATEDIFF(CURDATE(), d.date_emission) AS jours_depuis_envoi,
       v.total_ttc
  FROM document d
  JOIN devis dv ON dv.id_document = d.id_document
  JOIN client c ON c.code_client  = d.code_client
  JOIN v_totaux_document v ON v.id_document = d.id_document
 WHERE d.statut = 'ENVOYE'
   AND DATE_ADD(d.date_emission, INTERVAL dv.duree_validite_jours DAY) >= CURDATE()
   AND DATEDIFF(CURDATE(), d.date_emission) >= 7
 ORDER BY d.date_emission;

-- ---------------------------------------------------------------------
-- Q5. Factures impayees echues (echeance depassee, reste a payer > 0).
-- Utilite : relance du recouvrement. S'appuie sur la vue v_reste_a_payer.
-- ---------------------------------------------------------------------
SELECT r.numero, c.nom_client, f.date_echeance,
       DATEDIFF(CURDATE(), f.date_echeance) AS jours_de_retard,
       r.total_ttc, r.total_regle, r.reste_a_payer
  FROM v_reste_a_payer r
  JOIN facture  f ON f.id_document = r.id_facture
  JOIN document d ON d.id_document = r.id_facture
  JOIN client   c ON c.code_client = d.code_client
 WHERE d.statut IN ('EMISE', 'PART_PAYEE')
   AND f.date_echeance < CURDATE()
 ORDER BY jours_de_retard DESC;

-- ---------------------------------------------------------------------
-- Q6. Taux de transformation devis -> facture.
-- Un devis est "transforme" s'il existe une facture dont il est l'origine (RG-13).
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS devis_emis,
       SUM(EXISTS (SELECT 1 FROM facture f WHERE f.id_devis_origine = d.id_document)) AS devis_factures,
       ROUND(100 * SUM(EXISTS (SELECT 1 FROM facture f WHERE f.id_devis_origine = d.id_document))
                 / NULLIF(COUNT(*), 0), 1) AS taux_transformation_pct
  FROM document d
 WHERE d.type_document = 'DEVIS'
   AND d.statut <> 'BROUILLON';

-- ---------------------------------------------------------------------
-- Q7. Reste a payer total par client (factures encore ouvertes).
-- ---------------------------------------------------------------------
SELECT c.code_client, c.nom_client,
       COUNT(*)              AS factures_ouvertes,
       SUM(r.reste_a_payer)  AS total_reste_a_payer
  FROM v_reste_a_payer r
  JOIN document d ON d.id_document = r.id_facture
  JOIN client   c ON c.code_client = d.code_client
 WHERE d.statut IN ('EMISE', 'PART_PAYEE')
 GROUP BY c.code_client, c.nom_client
HAVING SUM(r.reste_a_payer) > 0
 ORDER BY total_reste_a_payer DESC;

-- ---------------------------------------------------------------------
-- Q8. Chiffre d'affaires HT par famille d'articles.
-- Utilite : savoir quelles familles rapportent le plus.
-- ---------------------------------------------------------------------
SELECT fa.code_famille, fa.libelle_famille,
       SUM(CASE WHEN l.quantite IS NOT NULL
                THEN ROUND(l.quantite * l.pu_applique_ht, 0)
                ELSE ROUND(l.nb_jours * l.nb_personnes * l.pu_applique_ht, 0) END) AS ca_ht
  FROM ligne l
  JOIN article  a  ON a.ref_article   = l.ref_article
  JOIN famille  fa ON fa.code_famille = a.code_famille
  JOIN document d  ON d.id_document   = l.id_document
 WHERE d.type_document = 'FACTURE'
   AND d.statut IN ('EMISE', 'PART_PAYEE', 'PAYEE')
 GROUP BY fa.code_famille, fa.libelle_famille
 ORDER BY ca_ht DESC;

-- ---------------------------------------------------------------------
-- Q9. Reglements par mode de paiement : nombre, total et part du total.
-- ---------------------------------------------------------------------
SELECT mode_paiement,
       COUNT(*)     AS nb_reglements,
       SUM(montant) AS total_encaisse,
       ROUND(100 * SUM(montant) / (SELECT SUM(montant) FROM reglement), 1) AS part_pct
  FROM reglement
 GROUP BY mode_paiement
 ORDER BY total_encaisse DESC;

-- ---------------------------------------------------------------------
-- Q10. Avoirs emis : facture corrigee, client, motif et montant (RG-15).
-- Utilite : suivre les corrections de factures.
-- ---------------------------------------------------------------------
SELECT av.numero AS avoir, fc.numero AS facture_corrigee, c.nom_client,
       ao.motif_avoir, v.total_ttc AS montant_avoir, av.date_emission
  FROM avoir ao
  JOIN document av ON av.id_document = ao.id_document
  JOIN document fc ON fc.id_document = ao.id_facture_corrigee
  JOIN client   c  ON c.code_client  = av.code_client
  JOIN v_totaux_document v ON v.id_document = ao.id_document
 WHERE av.statut = 'EMISE'
 ORDER BY av.date_emission;
