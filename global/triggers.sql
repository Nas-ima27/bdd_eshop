CREATE OR REPLACE TRIGGER SYC_INSERT_LIGNE

INSTEAD OF INSERT
ON LigneCommandes_Global

FOR EACH ROW

BEGIN

    IF :NEW.quantite >= 100 THEN

        INSERT INTO LigneCommandes1@SITE1_DB
        VALUES (
            :NEW.idlignecommande,
            :NEW.idcommande,
            :NEW.idproduit,
            :NEW.quantite,
            :NEW.remise
        );

    ELSE
        INSERT INTO LigneCommandes2@SITE2_DB
        VALUES (
            :NEW.idlignecommande,
            :NEW.idcommande,
            :NEW.idproduit,
            :NEW.quantite,
            :NEW.remise
        );
    END IF;

END;
/

CREATE OR REPLACE TRIGGER SYC_DELETE_LIGNE
INSTEAD OF DELETE
ON LigneCommandes_Global
FOR EACH ROW
BEGIN
    IF :OLD.quantite >= 100 THEN
        DELETE FROM LigneCommandes1@SITE1_DB
        WHERE idlignecommande = :OLD.idlignecommande;
    ELSE
        DELETE FROM LigneCommandes2@SITE2_DB
        WHERE idlignecommande = :OLD.idlignecommande;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER SYC_UPDATE_LIGNE
INSTEAD OF UPDATE
ON LigneCommandes_Global
FOR EACH ROW
BEGIN
    IF :OLD.quantite >= 100 AND :NEW.quantite >= 100 THEN
        UPDATE LigneCommandes1@SITE1_DB
        SET idproduit = :NEW.idproduit,
            quantite = :NEW.quantite,
            remise = :NEW.remise
        WHERE idlignecommande = :OLD.idlignecommande;
    ELSIF :OLD.quantite < 100 AND :NEW.quantite < 100 THEN
        UPDATE LigneCommandes2@SITE2_DB
        SET idproduit = :NEW.idproduit,
            quantite = :NEW.quantite,
            remise = :NEW.remise
        WHERE idlignecommande = :OLD.idlignecommande;
    ELSIF :OLD.quantite >= 100 AND :NEW.quantite < 100 THEN
        DELETE FROM LigneCommandes1@SITE1_DB
        WHERE idlignecommande = :OLD.idlignecommande;

        INSERT INTO LigneCommandes2@SITE2_DB
        VALUES (
            :NEW.idlignecommande,
            :NEW.idcommande,
            :NEW.idproduit,
            :NEW.quantite,
            :NEW.remise
        );
    ELSE
        DELETE FROM LigneCommandes2@SITE2_DB
        WHERE idlignecommande = :OLD.idlignecommande;

        INSERT INTO LigneCommandes1@SITE1_DB
        VALUES (
            :NEW.idlignecommande,
            :NEW.idcommande,
            :NEW.idproduit,
            :NEW.quantite,
            :NEW.remise
        );
    END IF;
END;
/