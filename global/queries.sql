-- Nombre de commandes par client réalisées en 2026
SELECT
    idclient,
    COUNT(*) AS nb_commandes_2026
FROM (
    SELECT idclient, datecommande
    FROM Commandes1@SITE1_DB
    WHERE datecommande BETWEEN DATE '2026-01-01' AND DATE '2026-12-31'
    UNION ALL
    SELECT idclient, datecommande
    FROM Commandes2@SITE2_DB
    WHERE datecommande BETWEEN DATE '2026-01-01' AND DATE '2026-12-31'
)
GROUP BY idclient;

-- Requête distribuée par catégorie de produit pour le chiffre d'affaires 2026
SELECT
    idcateg,
    SUM(montant) AS chiffre_affaires_2026
FROM (
    SELECT p.idcateg, l.quantite * p.prixunitaire AS montant
    FROM LigneCommandes1@SITE1_DB l
    JOIN Produits1@SITE1_DB p ON l.idproduit = p.idproduit
    JOIN Commandes1@SITE1_DB c ON l.idcommande = c.idcommande
    WHERE c.datecommande BETWEEN DATE '2026-01-01' AND DATE '2026-12-31'

    UNION ALL

    SELECT p.idcateg, l.quantite * p.prixunitaire AS montant
    FROM LigneCommandes2@SITE2_DB l
    JOIN Produits2@SITE2_DB p ON l.idproduit = p.idproduit
    JOIN Commandes2@SITE2_DB c ON l.idcommande = c.idcommande
    WHERE c.datecommande BETWEEN DATE '2026-01-01' AND DATE '2026-12-31'
)
GROUP BY idcateg;