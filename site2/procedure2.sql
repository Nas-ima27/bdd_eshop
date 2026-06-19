CREATE OR REPLACE PROCEDURE insertligne2 (

    p_idlignecommande NUMBER,
    p_idcommande NUMBER,
    p_idproduit NUMBER,
    p_quantite NUMBER,
    p_remise NUMBER

)

IS

BEGIN

    INSERT INTO LigneCommandes2

    VALUES(

        p_idlignecommande,
        p_idcommande,
        p_idproduit,
        p_quantite,
        p_remise

    );

    COMMIT;

END;
/
CREATE OR REPLACE PROCEDURE updateligne2 (

    p_idlignecommande NUMBER,
    p_idproduit NUMBER,
    p_quantite NUMBER,
    p_remise NUMBER

)

IS

BEGIN

    UPDATE LigneCommandes2

    SET

        idproduit = p_idproduit,
        quantite = p_quantite,
        remise = p_remise

    WHERE idlignecommande = p_idlignecommande;

    COMMIT;

END;
/
CREATE OR REPLACE PROCEDURE deleteligne2 (

    p_idlignecommande NUMBER

)

IS
    v_idcommande NUMBER;

BEGIN

    SELECT idcommande
    INTO v_idcommande
    FROM LigneCommandes2
    WHERE idlignecommande = p_idlignecommande;

    DELETE FROM LigneCommandes2
    WHERE idlignecommande = p_idlignecommande;

    DELETE FROM Commandes2
    WHERE idcommande = v_idcommande
      AND NOT EXISTS (
            SELECT 1
            FROM LigneCommandes2
            WHERE idcommande = v_idcommande
        );

    COMMIT;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        NULL;

END;
/