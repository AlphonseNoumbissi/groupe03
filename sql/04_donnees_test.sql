-- =====================================================================
-- 04_donnees_test.sql  --  Projet « Factures & Devis » (NAFSIM SARL, fictive)
-- MySQL 8.4 LTS | Jeu de données FICTIVES, tranche du jeudi 10 décembre (S3.6, 1re partie)
-- Contenu : l'entreprise NAFSIM (1 ligne), 1 taux de TVA, 8 unités (RG-5), 6 familles, 80 articles, 25 clients, 31 adresses.
-- À charger APRÈS 01_schema.sql et 02_contraintes_triggers.sql.
-- Le catalogue contient les 7 articles du devis de référence CT-01 (repérés « CT-01 »),
-- avec les prix unitaires du cahier des charges : disjoncteur DPN 16A 4 500, câble TH 2,5 mm²
-- 25 000 (RQ), interrupteur va-et-vient 1 500, prise 2P+T 1 500, piquet de terre 2 m 20 000,
-- saignées 10 000 (j), pose des appareillages 12 500 (j).
-- Reste à ajouter vendredi 11 (à la suite) : 3 utilisateurs, 30 devis, 20 factures dont
-- 2 avoirs, 25 règlements. Exonération : portée par document.exonere, pas par un taux 0.
-- Données strictement fictives : noms, téléphones (+237 600 00 00 NN), NIU, courriels
-- (domaine réservé .example) ne désignent aucune personne ni entreprise réelle.
-- =====================================================================
USE factures_devis;

START TRANSACTION;

-- Entreprise émettrice (RG-1 : une seule ligne ; EF-01 : 12 éléments du §4, logo/cachet/signature à téléverser)
DELETE FROM entreprise;

INSERT INTO entreprise
  (id_entreprise, raison_sociale, sigle, forme_juridique, capital, slogan,
   adresse, boite_postale, ville, telephone_1, email, niu, rccm,
   banque, rib, mobile_money, conditions_generales,
   signataire_nom, signataire_qualite)
VALUES
  (1, 'NAFSIM SARL', 'NAFSIM', 'Société à responsabilité limitée (SARL)', 4800000,
   'Votre réseau, Notre solution',
   'Quartier Melen', 'BP 39393', 'Yaoundé',
   '+237 200 000 002', 'Contact@nafsim.example',
   'P098765432109 (fictif)', 'RC/YAO/2026/A/4587 (fictif)',
   'Kanb Rifst Land', '09642839642', '+237 200 000 002',
   'Validité des devis : 30 jours à compter de la date d''émission.
Délai de paiement : 75 % à la commande, solde à la livraison.
Mode de paiement : virement bancaire ou Mobile Money.
Pénalités de retard : 10 % du montant total par semaine de retard ; au-delà d''un mois, 50 % du montant total.',
   'A renseigner (fictif)', 'A renseigner');

-- Unités (RG-5 : U, ml, m², RQ, FF, kg, h, j)
INSERT INTO unite (code_unite, libelle_unite) VALUES
  ('U', 'Unité'),
  ('ml', 'Mètre linéaire'),
  ('m2', 'Mètre carré'),
  ('RQ', 'Rouleau'),
  ('FF', 'Forfait'),
  ('kg', 'Kilogramme'),
  ('h', 'Heure'),
  ('j', 'Jour');

-- Taux de TVA (RG-17 : 19,25 % au 1er janvier 2026)
INSERT INTO taux_tva (code_taux, libelle_taux, taux, date_effet) VALUES
  ('TVA1925', 'TVA au taux normal', 19.25, '2026-01-01');

-- Familles d'articles
INSERT INTO famille (code_famille, libelle_famille) VALUES
  ('CABL', 'Câblage'),
  ('APPA', 'Appareillage'),
  ('PROT', 'Protection'),
  ('ECLA', 'Éclairage'),
  ('TELE', 'Réseau et télécoms'),
  ('MO', 'Main-d''œuvre');

-- Articles : 80 (fournitures et prestations), prix en FCFA entiers, HT > 0 ; désignations uniques
INSERT INTO article (ref_article, designation, nature_article, prix_catalogue_ht, code_unite, code_famille) VALUES
  ('CABL-001', 'Câble TH 2,5 mm²', 'FOURNITURE', 25000, 'RQ', 'CABL'),
  ('CABL-002', 'Câble TH 1,5 mm²', 'FOURNITURE', 18000, 'RQ', 'CABL'),
  ('CABL-003', 'Câble TH 4 mm²', 'FOURNITURE', 38000, 'RQ', 'CABL'),
  ('CABL-004', 'Câble TH 6 mm²', 'FOURNITURE', 58000, 'RQ', 'CABL'),
  ('CABL-005', 'Câble U1000 R2V 3G2,5 mm² (au mètre)', 'FOURNITURE', 1800, 'ml', 'CABL'),
  ('CABL-006', 'Câble U1000 R2V 3G6 mm² (au mètre)', 'FOURNITURE', 3200, 'ml', 'CABL'),
  ('CABL-007', 'Câble de terre nu 25 mm² (au mètre)', 'FOURNITURE', 2500, 'ml', 'CABL'),
  ('CABL-008', 'Gaine ICTA Ø20 (rouleau de 100 m)', 'FOURNITURE', 12000, 'RQ', 'CABL'),
  ('CABL-009', 'Gaine ICTA Ø25 (rouleau de 100 m)', 'FOURNITURE', 15500, 'RQ', 'CABL'),
  ('CABL-010', 'Tube IRL Ø32 (barre de 3 m)', 'FOURNITURE', 1800, 'U', 'CABL'),
  ('CABL-011', 'Goulotte 40x25 mm (longueur de 2 m)', 'FOURNITURE', 2800, 'U', 'CABL'),
  ('CABL-012', 'Boîte de dérivation étanche 100x100', 'FOURNITURE', 1800, 'U', 'CABL'),
  ('CABL-013', 'Chemin de câbles galvanisé 100 mm (3 m)', 'FOURNITURE', 14500, 'U', 'CABL'),
  ('CABL-014', 'Fil de cuivre nu (au kilogramme)', 'FOURNITURE', 7500, 'kg', 'CABL'),
  ('APPA-001', 'Interrupteur va-et-vient', 'FOURNITURE', 1500, 'U', 'APPA'),
  ('APPA-002', 'Prise de courant 2P+T', 'FOURNITURE', 1500, 'U', 'APPA'),
  ('APPA-003', 'Interrupteur simple allumage', 'FOURNITURE', 1200, 'U', 'APPA'),
  ('APPA-004', 'Prise de courant 2P+T double', 'FOURNITURE', 2800, 'U', 'APPA'),
  ('APPA-005', 'Prise 16 A étanche IP44', 'FOURNITURE', 3500, 'U', 'APPA'),
  ('APPA-006', 'Prise industrielle 32 A', 'FOURNITURE', 12500, 'U', 'APPA'),
  ('APPA-007', 'Bouton poussoir lumineux', 'FOURNITURE', 1800, 'U', 'APPA'),
  ('APPA-008', 'Variateur de lumière 400 W', 'FOURNITURE', 9500, 'U', 'APPA'),
  ('APPA-009', 'Détecteur de mouvement mural', 'FOURNITURE', 8500, 'U', 'APPA'),
  ('APPA-010', 'Minuterie d''escalier modulaire', 'FOURNITURE', 11000, 'U', 'APPA'),
  ('APPA-011', 'Télérupteur modulaire 16 A', 'FOURNITURE', 9000, 'U', 'APPA'),
  ('APPA-012', 'Contacteur modulaire 25 A', 'FOURNITURE', 12500, 'U', 'APPA'),
  ('APPA-013', 'Boîte d''encastrement Ø67', 'FOURNITURE', 250, 'U', 'APPA'),
  ('APPA-014', 'Plaque de finition simple', 'FOURNITURE', 600, 'U', 'APPA'),
  ('PROT-001', 'Disjoncteur DPN 16A', 'FOURNITURE', 4500, 'U', 'PROT'),
  ('PROT-002', 'Piquet de terre 2 m', 'FOURNITURE', 20000, 'U', 'PROT'),
  ('PROT-003', 'Disjoncteur DPN 10A', 'FOURNITURE', 4200, 'U', 'PROT'),
  ('PROT-004', 'Disjoncteur DPN 20A', 'FOURNITURE', 4700, 'U', 'PROT'),
  ('PROT-005', 'Disjoncteur DPN 32A', 'FOURNITURE', 6500, 'U', 'PROT'),
  ('PROT-006', 'Disjoncteur différentiel 40 A 30 mA', 'FOURNITURE', 21000, 'U', 'PROT'),
  ('PROT-007', 'Interrupteur différentiel 63 A 30 mA', 'FOURNITURE', 28000, 'U', 'PROT'),
  ('PROT-008', 'Disjoncteur de branchement 30/60 A', 'FOURNITURE', 35000, 'U', 'PROT'),
  ('PROT-009', 'Parafoudre monophasé type 2', 'FOURNITURE', 45000, 'U', 'PROT'),
  ('PROT-010', 'Coffret de distribution 24 modules', 'FOURNITURE', 22000, 'U', 'PROT'),
  ('PROT-011', 'Coffret étanche IP65 12 modules', 'FOURNITURE', 16500, 'U', 'PROT'),
  ('PROT-012', 'Barrette de terre en cuivre', 'FOURNITURE', 3500, 'U', 'PROT'),
  ('PROT-013', 'Fusible cartouche 20 A (boîte de 10)', 'FOURNITURE', 6000, 'U', 'PROT'),
  ('ECLA-001', 'Hublot LED 18 W', 'FOURNITURE', 6000, 'U', 'ECLA'),
  ('ECLA-002', 'Plafonnier LED 36 W 60x60', 'FOURNITURE', 14500, 'U', 'ECLA'),
  ('ECLA-003', 'Spot LED encastré 7 W', 'FOURNITURE', 3200, 'U', 'ECLA'),
  ('ECLA-004', 'Tube LED T8 18 W', 'FOURNITURE', 2500, 'U', 'ECLA'),
  ('ECLA-005', 'Réglette LED 36 W', 'FOURNITURE', 5500, 'U', 'ECLA'),
  ('ECLA-006', 'Lampe LED E27 9 W', 'FOURNITURE', 800, 'U', 'ECLA'),
  ('ECLA-007', 'Projecteur LED extérieur 50 W', 'FOURNITURE', 17500, 'U', 'ECLA'),
  ('ECLA-008', 'Projecteur LED extérieur 100 W', 'FOURNITURE', 28000, 'U', 'ECLA'),
  ('ECLA-009', 'Lampadaire solaire 60 W', 'FOURNITURE', 85000, 'U', 'ECLA'),
  ('ECLA-010', 'Borne extérieure LED', 'FOURNITURE', 22000, 'U', 'ECLA'),
  ('ECLA-011', 'Bloc autonome de secours', 'FOURNITURE', 12500, 'U', 'ECLA'),
  ('ECLA-012', 'Applique murale extérieure LED', 'FOURNITURE', 9500, 'U', 'ECLA'),
  ('ECLA-013', 'Installation d''un point lumineux', 'PRESTATION', 12000, 'FF', 'ECLA'),
  ('TELE-001', 'Câble réseau Cat6 UTP (bobine de 305 m)', 'FOURNITURE', 85000, 'RQ', 'TELE'),
  ('TELE-002', 'Prise RJ45 Cat6', 'FOURNITURE', 3500, 'U', 'TELE'),
  ('TELE-003', 'Baie de brassage 9U murale', 'FOURNITURE', 95000, 'U', 'TELE'),
  ('TELE-004', 'Panneau de brassage 24 ports', 'FOURNITURE', 28000, 'U', 'TELE'),
  ('TELE-005', 'Switch 24 ports Gigabit', 'FOURNITURE', 115000, 'U', 'TELE'),
  ('TELE-006', 'Point d''accès Wi-Fi 6 plafonnier', 'FOURNITURE', 85000, 'U', 'TELE'),
  ('TELE-007', 'Cordon de brassage Cat6 1 m', 'FOURNITURE', 1500, 'U', 'TELE'),
  ('TELE-008', 'Câble coaxial RG6 (au mètre)', 'FOURNITURE', 700, 'ml', 'TELE'),
  ('TELE-009', 'Prise TV/SAT', 'FOURNITURE', 2500, 'U', 'TELE'),
  ('TELE-010', 'Onduleur 1 000 VA', 'FOURNITURE', 110000, 'U', 'TELE'),
  ('TELE-011', 'Caméra IP dôme 4 MP', 'FOURNITURE', 52000, 'U', 'TELE'),
  ('TELE-012', 'Enregistreur réseau 8 voies', 'FOURNITURE', 95000, 'U', 'TELE'),
  ('TELE-013', 'Tirage et pose d''un point réseau', 'PRESTATION', 15000, 'FF', 'TELE'),
  ('MO-001', 'Saignées et passage des gaines', 'PRESTATION', 10000, 'j', 'MO'),
  ('MO-002', 'Pose des appareillages, câblage, mise en service', 'PRESTATION', 12500, 'j', 'MO'),
  ('MO-003', 'Électricien qualifié', 'PRESTATION', 15000, 'j', 'MO'),
  ('MO-004', 'Aide-électricien', 'PRESTATION', 8000, 'j', 'MO'),
  ('MO-005', 'Technicien réseau et télécoms', 'PRESTATION', 20000, 'j', 'MO'),
  ('MO-006', 'Chef de chantier', 'PRESTATION', 30000, 'j', 'MO'),
  ('MO-007', 'Ingénieur d''études', 'PRESTATION', 50000, 'j', 'MO'),
  ('MO-008', 'Manœuvre', 'PRESTATION', 5000, 'j', 'MO'),
  ('MO-009', 'Raccordement et mise à la terre', 'PRESTATION', 15000, 'j', 'MO'),
  ('MO-010', 'Dépannage d''urgence', 'PRESTATION', 5000, 'h', 'MO'),
  ('MO-011', 'Vérification et essais de l''installation', 'PRESTATION', 40000, 'FF', 'MO'),
  ('MO-012', 'Études et chiffrage', 'PRESTATION', 50000, 'FF', 'MO'),
  ('MO-013', 'Frais de déplacement', 'PRESTATION', 20000, 'FF', 'MO');

-- Clients : 25 (15 morales avec NIU fictif, 10 physiques) ; 2 archivés pour tester S4.2
INSERT INTO client (code_client, type_client, nom_client, niu_client, telephone, email, archive) VALUES
  ('CLI-0001', 'PHYSIQUE', 'Abega Estelle', NULL, '+237 600 00 00 01', 'estelle.abega@exemple.example', 0),
  ('CLI-0002', 'MORALE', 'Société Kamga et Fils SARL', 'M0000023456B (fictif)', '+237 600 00 00 02', 'contact@kamga-fils.example', 0),
  ('CLI-0003', 'PHYSIQUE', 'Tchoumi Raoul', NULL, '+237 600 00 00 03', NULL, 0),
  ('CLI-0004', 'MORALE', 'Hôtel Le Baobab SA', 'M0000034567C (fictif)', '+237 600 00 00 04', 'direction@lebaobab.example', 0),
  ('CLI-0005', 'PHYSIQUE', 'Nkoulou Patricia', NULL, '+237 600 00 00 05', 'p.nkoulou@exemple.example', 0),
  ('CLI-0006', 'MORALE', 'Clinique Sainte-Marthe SARL', 'M0000045678D (fictif)', '+237 600 00 00 06', 'admin@saintemarthe.example', 0),
  ('CLI-0007', 'MORALE', 'Groupe Scolaire Les Étoiles', 'M0000056789E (fictif)', '+237 600 00 00 07', 'gs.etoiles@exemple.example', 0),
  ('CLI-0008', 'PHYSIQUE', 'Fotso Brice', NULL, '+237 600 00 00 08', NULL, 1),
  ('CLI-0009', 'MORALE', 'Boulangerie Pain d''Or SARL', 'M0000067890F (fictif)', '+237 600 00 00 09', 'paindor@exemple.example', 0),
  ('CLI-0010', 'MORALE', 'Pharmacie Espérance', 'M0000078901G (fictif)', '+237 600 00 00 10', NULL, 0),
  ('CLI-0011', 'PHYSIQUE', 'Mballa Jean-Claude', NULL, '+237 600 00 00 11', 'jc.mballa@exemple.example', 0),
  ('CLI-0012', 'MORALE', 'Résidence Les Lilas SCI', 'M0000089012H (fictif)', '+237 600 00 00 12', 'gestion@leslilas.example', 0),
  ('CLI-0013', 'PHYSIQUE', 'Ndongo Sylvie', NULL, '+237 600 00 00 13', NULL, 0),
  ('CLI-0014', 'MORALE', 'Cabinet Juridique Essomba et Associés', 'M0000090123J (fictif)', '+237 600 00 00 14', 'cabinet@essomba.example', 0),
  ('CLI-0015', 'MORALE', 'Supermarché Le Panier Frais SA', 'M0000101234K (fictif)', '+237 600 00 00 15', 'achats@panierfrais.example', 0),
  ('CLI-0016', 'PHYSIQUE', 'Eyenga Marc', NULL, '+237 600 00 00 16', 'marc.eyenga@exemple.example', 0),
  ('CLI-0017', 'MORALE', 'Agence de Voyages Horizon', 'M0000112345L (fictif)', '+237 600 00 00 17', 'info@horizon-voyages.example', 0),
  ('CLI-0018', 'PHYSIQUE', 'Biloa Nadège', NULL, '+237 600 00 00 18', NULL, 1),
  ('CLI-0019', 'MORALE', 'Imprimerie Moderne du Centre SARL', 'M0000123456M (fictif)', '+237 600 00 00 19', 'contact@imprimerie-moderne.example', 0),
  ('CLI-0020', 'MORALE', 'Église Évangélique Bethel', 'M0000134567N (fictif)', '+237 600 00 00 20', NULL, 0),
  ('CLI-0021', 'PHYSIQUE', 'Tagne Olivier', NULL, '+237 600 00 00 21', 'o.tagne@exemple.example', 0),
  ('CLI-0022', 'MORALE', 'Restaurant Chez Mama Africa', 'M0000145678P (fictif)', '+237 600 00 00 22', 'mamaafrica@exemple.example', 0),
  ('CLI-0023', 'MORALE', 'Garage Auto-Plus SARL', 'M0000156789Q (fictif)', '+237 600 00 00 23', 'garage@autoplus.example', 0),
  ('CLI-0024', 'PHYSIQUE', 'Owona Christelle', NULL, '+237 600 00 00 24', NULL, 0),
  ('CLI-0025', 'MORALE', 'Coopérative Agricole du Mfoundi', 'M0000167890R (fictif)', '+237 600 00 00 25', 'coop.mfoundi@exemple.example', 0);

-- Adresses : une adresse de facturation par client, plus un lieu de chantier pour certains
INSERT INTO adresse (nature_adresse, rue, quartier, ville, boite_postale, code_client) VALUES
  ('FACTURATION', 'Rue 1.250', 'Bastos', 'Yaoundé', NULL, 'CLI-0001'),
  ('FACTURATION', 'Avenue Kennedy', 'Centre-ville', 'Yaoundé', 'BP 1204', 'CLI-0002'),
  ('CHANTIER', 'Lotissement Les Palmiers, lot 14', 'Odza', 'Yaoundé', NULL, 'CLI-0002'),
  ('FACTURATION', 'Rue des Cocotiers', 'Bonapriso', 'Douala', NULL, 'CLI-0003'),
  ('FACTURATION', 'Boulevard de la Liberté', 'Akwa', 'Douala', 'BP 3320', 'CLI-0004'),
  ('FACTURATION', 'Rue 3.114', 'Mvan', 'Yaoundé', NULL, 'CLI-0005'),
  ('CHANTIER', 'Chantier villa Nkoulou', 'Nkolbisson', 'Yaoundé', NULL, 'CLI-0005'),
  ('FACTURATION', 'Route de Ngousso', 'Ngousso', 'Yaoundé', 'BP 780', 'CLI-0006'),
  ('FACTURATION', 'Rue de l''École', 'Essos', 'Yaoundé', 'BP 2210', 'CLI-0007'),
  ('CHANTIER', 'Bloc pédagogique B', 'Essos', 'Yaoundé', NULL, 'CLI-0007'),
  ('FACTURATION', 'Rue des Palmiers', 'Deido', 'Douala', NULL, 'CLI-0008'),
  ('FACTURATION', 'Avenue de Gaulle', 'Bali', 'Douala', NULL, 'CLI-0009'),
  ('FACTURATION', 'Carrefour Warda', 'Warda', 'Yaoundé', NULL, 'CLI-0010'),
  ('FACTURATION', 'Rue 2.087', 'Emana', 'Yaoundé', NULL, 'CLI-0011'),
  ('CHANTIER', 'Chantier résidence Mballa', 'Nsimeyong', 'Yaoundé', NULL, 'CLI-0011'),
  ('FACTURATION', 'Rue des Lilas', 'Bonanjo', 'Douala', 'BP 4501', 'CLI-0012'),
  ('FACTURATION', 'Rue 4.300', 'Biyem-Assi', 'Yaoundé', NULL, 'CLI-0013'),
  ('FACTURATION', 'Avenue Monseigneur Vogt', 'Centre-ville', 'Yaoundé', 'BP 1987', 'CLI-0014'),
  ('FACTURATION', 'Boulevard Douala Manga Bell', 'Bonapriso', 'Douala', 'BP 5120', 'CLI-0015'),
  ('CHANTIER', 'Entrepôt de Bassa', 'Bassa', 'Douala', NULL, 'CLI-0015'),
  ('FACTURATION', 'Rue 1.075', 'Mendong', 'Yaoundé', NULL, 'CLI-0016'),
  ('FACTURATION', 'Rue Joss', 'Akwa', 'Douala', NULL, 'CLI-0017'),
  ('FACTURATION', 'Rue 5.020', 'Nkolmesseng', 'Yaoundé', NULL, 'CLI-0018'),
  ('FACTURATION', 'Zone industrielle', 'Mvog-Ada', 'Yaoundé', 'BP 3902', 'CLI-0019'),
  ('FACTURATION', 'Rue de la Paix', 'Mimboman', 'Yaoundé', NULL, 'CLI-0020'),
  ('CHANTIER', 'Salle de culte annexe', 'Mimboman', 'Yaoundé', NULL, 'CLI-0020'),
  ('FACTURATION', 'Rue des Manguiers', 'Makepe', 'Douala', NULL, 'CLI-0021'),
  ('FACTURATION', 'Rue Njo-Njo', 'Bonapriso', 'Douala', NULL, 'CLI-0022'),
  ('FACTURATION', 'Route de Bonabéri', 'Bonabéri', 'Douala', 'BP 6034', 'CLI-0023'),
  ('FACTURATION', 'Rue 6.150', 'Etoudi', 'Yaoundé', NULL, 'CLI-0024'),
  ('FACTURATION', 'Route de Obala', 'Nkol-Eton', 'Yaoundé', 'BP 1156', 'CLI-0025');

COMMIT;

-- ---------------------------------------------------------------------
-- Contrôle (preuve S3.6, à joindre au rapport)
-- Attendu : entreprise 1 | taux_tva 1 | unite 8 | famille 6 | article 80 | client 25 | adresse 31
-- ---------------------------------------------------------------------
SELECT 'entreprise' AS table_nom, COUNT(*) AS nb FROM entreprise
UNION ALL SELECT 'taux_tva', COUNT(*) FROM taux_tva
UNION ALL SELECT 'unite',   COUNT(*) FROM unite
UNION ALL SELECT 'famille', COUNT(*) FROM famille
UNION ALL SELECT 'article', COUNT(*) FROM article
UNION ALL SELECT 'client',  COUNT(*) FROM client
UNION ALL SELECT 'adresse', COUNT(*) FROM adresse;

-- Contrôle CT-01 : 7 articles du devis de référence présents avec les bons prix
SELECT ref_article, designation, prix_catalogue_ht, code_unite FROM article
WHERE designation IN ('Disjoncteur DPN 16A','Câble TH 2,5 mm²','Interrupteur va-et-vient',
  'Prise de courant 2P+T','Piquet de terre 2 m','Saignées et passage des gaines',
  'Pose des appareillages, câblage, mise en service');
