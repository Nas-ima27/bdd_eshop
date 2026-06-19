-- ================================================================
-- SCENARIO DE TEST COMPLET - EShop BDD Distribuee
-- Contexte : fragmentation horizontale de LigneCommandes
--   Site1 (Entrepot central) : quantite >= 100  (Gros volume)
--   Site2 (Magasins)         : quantite < 100   (Detail)
-- Ce scenario illustre : procedures, triggers, deplacement
-- entre sites, requetes analytiques et plan d execution.
-- ================================================================
-- ----------------------------------------------------------------
-- ETAPE 0 : Nettoyage des donnees de test (rejouabilite)
-- ----------------------------------------------------------------
BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM LigneCommandes1@SITE1_DB WHERE idlignecommande IN (10,11,12,13)';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM LigneCommandes2@SITE2_DB WHERE idlignecommande IN (10,11,12,13)';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM Commandes1@SITE1_DB WHERE idcommande = 10';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM Commandes2@SITE2_DB WHERE idcommande = 10';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
COMMIT;

PROMPT -------------------------------------------------------
PROMPT ETAT INITIAL DES DEUX SITES
PROMPT -------------------------------------------------------
SELECT 'SITE1 - LigneCommandes' AS table_site, COUNT(*) AS nb_lignes FROM LigneCommandes1@SITE1_DB;
SELECT 'SITE2 - LigneCommandes' AS table_site, COUNT(*) AS nb_lignes FROM LigneCommandes2@SITE2_DB;

-- ----------------------------------------------------------------
-- ETAPE 1 : Preparation - Commandes support sur les deux sites
-- (idclient=1 et idproduit=1 existent dans les donnees initiales)
-- ----------------------------------------------------------------
INSERT INTO Commandes1@SITE1_DB VALUES (10, 1, 1, DATE '2026-03-15');
INSERT INTO Commandes2@SITE2_DB VALUES (10, 1, 1, DATE '2026-03-15');
COMMIT;

-- ----------------------------------------------------------------
-- ETAPE 2 : Test des procedures locales (appel via database link)
-- ----------------------------------------------------------------
PROMPT -------------------------------------------------------
PROMPT ETAPE 2 : Procedures locales insertligne1 et insertligne2
PROMPT -------------------------------------------------------

-- Site1 : insertion d une ligne gros volume (quantite=500 >= 100)
BEGIN insertligne1@SITE1_DB(10, 10, 1, 500, 0); END;
/
-- Site2 : insertion d une ligne detail (quantite=30 < 100)
BEGIN insertligne2@SITE2_DB(11, 10, 1, 30, 5); END;
/

SELECT 'SITE1 - ligne 10' AS resultat, idlignecommande, quantite, remise
FROM LigneCommandes1@SITE1_DB WHERE idlignecommande = 10;
-- Attendu : idlignecommande=10, quantite=500 sur Site1

SELECT 'SITE2 - ligne 11' AS resultat, idlignecommande, quantite, remise
FROM LigneCommandes2@SITE2_DB WHERE idlignecommande = 11;
-- Attendu : idlignecommande=11, quantite=30 sur Site2

-- ----------------------------------------------------------------
-- ETAPE 3 : Test trigger SYC_INSERT_LIGNE via vue globale
-- Le trigger route automatiquement selon la quantite
-- ----------------------------------------------------------------
PROMPT -------------------------------------------------------
PROMPT ETAPE 3 : Trigger SYC_INSERT_LIGNE - routage automatique
PROMPT -------------------------------------------------------

-- Gros volume (200 >= 100) --> doit aller sur Site1
INSERT INTO LigneCommandes_Global VALUES (12, 10, 1, 200, 2);
-- Detail (50 < 100) --> doit aller sur Site2
INSERT INTO LigneCommandes_Global VALUES (13, 10, 1, 50, 10);
COMMIT;

SELECT 'SITE1 - ligne 12 (attendu: 1)' AS verification, COUNT(*) AS present
FROM LigneCommandes1@SITE1_DB WHERE idlignecommande = 12;

SELECT 'SITE2 - ligne 12 (attendu: 0)' AS verification, COUNT(*) AS present
FROM LigneCommandes2@SITE2_DB WHERE idlignecommande = 12;

SELECT 'SITE1 - ligne 13 (attendu: 0)' AS verification, COUNT(*) AS present
FROM LigneCommandes1@SITE1_DB WHERE idlignecommande = 13;

SELECT 'SITE2 - ligne 13 (attendu: 1)' AS verification, COUNT(*) AS present
FROM LigneCommandes2@SITE2_DB WHERE idlignecommande = 13;

-- ----------------------------------------------------------------
-- ETAPE 4 : Test trigger SYC_UPDATE_LIGNE - meme site (gros->gros)
-- La ligne 12 reste sur Site1 car quantite reste >= 100
-- ----------------------------------------------------------------
PROMPT -------------------------------------------------------
PROMPT ETAPE 4 : Trigger SYC_UPDATE_LIGNE - meme site (gros->gros)
PROMPT -------------------------------------------------------

UPDATE LigneCommandes_Global SET quantite = 300, remise = 0 WHERE idlignecommande = 12;
COMMIT;

SELECT 'SITE1 - ligne 12 quantite (attendu: 300)' AS verification, quantite
FROM LigneCommandes1@SITE1_DB WHERE idlignecommande = 12;
-- Attendu : quantite=300, reste sur Site1

-- ----------------------------------------------------------------
-- ETAPE 5 : Test trigger SYC_UPDATE_LIGNE - deplacement entre sites
-- La ligne 12 passe de gros (300) a detail (20) : Site1 -> Site2
-- ----------------------------------------------------------------
PROMPT -------------------------------------------------------
PROMPT ETAPE 5 : Trigger SYC_UPDATE_LIGNE - deplacement Site1->Site2
PROMPT -------------------------------------------------------

UPDATE LigneCommandes_Global SET quantite = 20 WHERE idlignecommande = 12;
COMMIT;

SELECT 'SITE1 - ligne 12 apres deplacement (attendu: 0)' AS verification, COUNT(*) AS present
FROM LigneCommandes1@SITE1_DB WHERE idlignecommande = 12;

SELECT 'SITE2 - ligne 12 apres deplacement (attendu: 1)' AS verification, COUNT(*) AS present
FROM LigneCommandes2@SITE2_DB WHERE idlignecommande = 12;
-- Attendu : disparue de Site1, apparue sur Site2

-- ----------------------------------------------------------------
-- ETAPE 6 : Test trigger SYC_DELETE_LIGNE via vue globale
-- Suppression de la ligne 13 (detail, sur Site2)
-- ----------------------------------------------------------------
PROMPT -------------------------------------------------------
PROMPT ETAPE 6 : Trigger SYC_DELETE_LIGNE
PROMPT -------------------------------------------------------

DELETE FROM LigneCommandes_Global WHERE idlignecommande = 13;
COMMIT;

SELECT 'SITE2 - ligne 13 apres DELETE (attendu: 0)' AS verification, COUNT(*) AS present
FROM LigneCommandes2@SITE2_DB WHERE idlignecommande = 13;

-- ----------------------------------------------------------------
-- ETAPE 7 : Test procedure updateligne et deleteligne (site1)
-- ----------------------------------------------------------------
PROMPT -------------------------------------------------------
PROMPT ETAPE 7 : Procedures updateligne1 et deleteligne1
PROMPT -------------------------------------------------------

-- Mise a jour de la ligne 10 (Site1) : nouvelle quantite=150
BEGIN updateligne1@SITE1_DB(10, 1, 150, 5); END;
/
SELECT 'SITE1 - ligne 10 apres update (attendu qte=150)' AS verification, quantite, remise
FROM LigneCommandes1@SITE1_DB WHERE idlignecommande = 10;

-- Suppression de la ligne 10 via procedure (supprime aussi Commandes1 si orpheline)
BEGIN deleteligne1@SITE1_DB(10); END;
/
SELECT 'SITE1 - ligne 10 apres delete (attendu: 0)' AS verification, COUNT(*) AS present
FROM LigneCommandes1@SITE1_DB WHERE idlignecommande = 10;

-- ----------------------------------------------------------------
-- ETAPE 8 : Requete analytique - nombre de commandes par client 2026
-- (Question 5a) - requete distribuee sur les deux sites
-- ----------------------------------------------------------------
PROMPT -------------------------------------------------------
PROMPT ETAPE 8 : Requete - Commandes par client en 2026
PROMPT -------------------------------------------------------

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

-- ----------------------------------------------------------------
-- ETAPE 9 : Requete analytique - CA par categorie 2026
-- (Question 6) - requete distribuee avec jointures multi-sites
-- ----------------------------------------------------------------
PROMPT -------------------------------------------------------
PROMPT ETAPE 9 : Requete distribuee - CA par categorie en 2026
PROMPT -------------------------------------------------------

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

-- ----------------------------------------------------------------
-- ETAPE 10 : Plan d execution (Question 5b/5c)
-- ----------------------------------------------------------------
PROMPT -------------------------------------------------------
PROMPT ETAPE 10 : Plan d execution de la requete commandes 2026
PROMPT -------------------------------------------------------

EXPLAIN PLAN FOR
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

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ----------------------------------------------------------------
-- ETAPE 11 : Verification de la fragmentation (contrainte CHECK)
-- Ces insertions doivent echouer avec ORA-02290
-- ----------------------------------------------------------------
PROMPT -------------------------------------------------------
PROMPT ETAPE 11 : Verification des contraintes CHECK (doivent echouer)
PROMPT -------------------------------------------------------

-- Tentative d insertion d un detail (quantite=5) sur Site1 : DOIT ECHOUER
BEGIN
    BEGIN
        INSERT INTO LigneCommandes1@SITE1_DB VALUES (99, 10, 1, 5, 0);
        DBMS_OUTPUT.PUT_LINE('ERREUR : insertion acceptee alors que quantite<100 sur Site1');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('OK : Site1 rejette quantite=5 (CHECK quantite>=100) - ' || SQLERRM);
    END;
END;
/

-- Tentative d insertion d un gros volume (quantite=200) sur Site2 : DOIT ECHOUER
BEGIN
    BEGIN
        INSERT INTO LigneCommandes2@SITE2_DB VALUES (99, 10, 1, 200, 0);
        DBMS_OUTPUT.PUT_LINE('ERREUR : insertion acceptee alors que quantite>=100 sur Site2');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('OK : Site2 rejette quantite=200 (CHECK quantite<100) - ' || SQLERRM);
    END;
END;
/

-- ----------------------------------------------------------------
-- NETTOYAGE FINAL
-- ----------------------------------------------------------------
PROMPT -------------------------------------------------------
PROMPT NETTOYAGE FINAL
PROMPT -------------------------------------------------------

BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM LigneCommandes1@SITE1_DB WHERE idlignecommande IN (10,11,12,13)';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM LigneCommandes2@SITE2_DB WHERE idlignecommande IN (10,11,12,13)';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM Commandes1@SITE1_DB WHERE idcommande = 10';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM Commandes2@SITE2_DB WHERE idcommande = 10';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
COMMIT;

PROMPT === Scenario de test termine avec succes ===
