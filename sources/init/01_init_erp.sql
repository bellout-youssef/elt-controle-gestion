-- ERP simulé : données de contrôle de gestion (2025-2026)
SELECT setseed(0.42);

CREATE TABLE centres_cout (
  id_centre    INT PRIMARY KEY,
  code         VARCHAR(10),
  nom          VARCHAR(50),
  responsable  VARCHAR(50)
);
INSERT INTO centres_cout VALUES
 (1,'CC-PROD','Production','Karim Alaoui'),
 (2,'CC-COM','Commercial','Salma Benani'),
 (3,'CC-RH','Ressources humaines','Nadia Tazi'),
 (4,'CC-IT','Informatique','Omar Idrissi'),
 (5,'CC-LOG','Logistique','Hamza Berrada'),
 (6,'CC-ADM','Administration','Leila Chraibi');

CREATE TABLE comptes (
  id_compte    INT PRIMARY KEY,
  numero       VARCHAR(10),
  libelle      VARCHAR(80),
  type_compte  VARCHAR(10)   -- CHARGE / PRODUIT
);
INSERT INTO comptes VALUES
 (1,'6111','Achats de matières premières','CHARGE'),
 (2,'6131','Locations et charges locatives','CHARGE'),
 (3,'6141','Études, recherches et documentation','CHARGE'),
 (4,'6142','Transports','CHARGE'),
 (5,'6143','Déplacements, missions','CHARGE'),
 (6,'6145','Frais postaux et télécommunications','CHARGE'),
 (7,'6171','Rémunérations du personnel','CHARGE'),
 (8,'6174','Charges sociales','CHARGE'),
 (9,'6193','Dotations aux amortissements','CHARGE'),
 (10,'7121','Ventes de biens produits','PRODUIT'),
 (11,'7124','Ventes de services','PRODUIT');

CREATE TABLE projets (
  id_projet  INT PRIMARY KEY,
  code       VARCHAR(10),
  nom        VARCHAR(60),
  statut     VARCHAR(15)
);
INSERT INTO projets VALUES
 (1,'PRJ-00','Activité courante','EN_COURS'),
 (2,'PRJ-ERP','Migration ERP','EN_COURS'),
 (3,'PRJ-EXP','Expansion Afrique de l''Ouest','EN_COURS'),
 (4,'PRJ-QLT','Certification ISO 9001','TERMINE');

-- Affectation réaliste des comptes par centre
CREATE TABLE centre_compte (id_centre INT, id_compte INT, base_mensuelle NUMERIC(12,2));
INSERT INTO centre_compte VALUES
 (1,1,420000),(1,4,60000),(1,7,310000),(1,8,80000),(1,9,95000),(1,10,1450000),
 (2,5,45000),(2,6,12000),(2,7,180000),(2,8,47000),(2,11,520000),
 (3,3,25000),(3,7,90000),(3,8,23000),
 (4,2,30000),(4,3,40000),(4,6,28000),(4,7,140000),(4,8,36000),(4,9,55000),
 (5,2,70000),(5,4,150000),(5,7,120000),(5,8,31000),
 (6,2,50000),(6,6,15000),(6,7,110000),(6,8,28000);

-- Budget mensuel (prévisionnel)
CREATE TABLE budget (
  id_budget  SERIAL PRIMARY KEY,
  annee      INT,
  mois       INT,
  id_centre  INT REFERENCES centres_cout,
  id_compte  INT REFERENCES comptes,
  id_projet  INT REFERENCES projets,
  montant    NUMERIC(12,2),
  version    VARCHAR(10) DEFAULT 'V1'
);
INSERT INTO budget (annee, mois, id_centre, id_compte, id_projet, montant)
SELECT EXTRACT(YEAR FROM d)::INT, EXTRACT(MONTH FROM d)::INT, cc.id_centre, cc.id_compte,
       CASE WHEN cc.id_centre = 4 AND cc.id_compte IN (3,7) THEN 2
            WHEN cc.id_centre = 2 AND cc.id_compte = 5 THEN 3 ELSE 1 END,
       ROUND((cc.base_mensuelle * (1 + 0.03 * (EXTRACT(YEAR FROM d) - 2025))
              * (1 + 0.10 * sin(EXTRACT(MONTH FROM d) / 2.0)))::NUMERIC, 2)
FROM generate_series('2025-01-01'::date, '2026-12-01'::date, interval '1 month') d
CROSS JOIN centre_compte cc;

-- Écritures comptables réelles (plusieurs pièces par mois, jusqu'à octobre 2026)
CREATE TABLE ecritures (
  id_ecriture     SERIAL PRIMARY KEY,
  date_ecriture   DATE,
  num_piece       VARCHAR(20),
  id_centre       INT REFERENCES centres_cout,
  id_compte       INT REFERENCES comptes,
  id_projet       INT REFERENCES projets,
  libelle         VARCHAR(120),
  montant         NUMERIC(12,2),
  updated_at      TIMESTAMP DEFAULT now()
);
INSERT INTO ecritures (date_ecriture, num_piece, id_centre, id_compte, id_projet, libelle, montant)
SELECT (d + (random() * 27)::INT)::date,
       'PC-' || to_char(d, 'YYMM') || '-' || lpad((row_number() OVER ())::TEXT, 5, '0'),
       b.id_centre, b.id_compte, b.id_projet,
       c.libelle || ' - ' || to_char(d, 'MM/YYYY'),
       ROUND((b.montant / 3.0 * (0.80 + random() * 0.45)
              * CASE WHEN b.id_centre = 5 AND b.id_compte = 4 AND d >= '2026-03-01' THEN 1.25 ELSE 1 END
             )::NUMERIC, 2)
FROM budget b
JOIN comptes c ON c.id_compte = b.id_compte
CROSS JOIN generate_series(1, 3) piece
CROSS JOIN LATERAL (SELECT make_date(b.annee, b.mois, 1) AS d) x
WHERE make_date(b.annee, b.mois, 1) <= '2026-10-01';

DROP TABLE centre_compte;
