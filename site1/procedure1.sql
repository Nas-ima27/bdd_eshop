CREATE OR REPLACE PROCEDURE insertligne1 (
    p_idlignecommande NUMBER,
    p_idcommande NUMBER,
    p_idproduit NUMBER,
    p_quantite NUMBER,
    p_remise NUMBER
)
IS
BEGIN

    INSERT INTO LigneCommandes1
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

CREATE OR REPLACE PROCEDURE updateligne1 (
    p_idlignecommande NUMBER,
    p_idproduit NUMBER,
    p_quantite NUMBER,
    p_remise NUMBER
)
IS
BEGIN
    UPDATE LigneCommandes1
    SET idproduit = p_idproduit,
        quantite = p_quantite,
        remise = p_remise
    WHERE idlignecommande = p_idlignecommande;

    COMMIT;
END;
/

CREATE OR REPLACE PROCEDURE deleteligne1 (
    p_idlignecommande NUMBER
)
IS
    v_idcommande NUMBER;
BEGIN
    SELECT idcommande
    INTO v_idcommande
    FROM LigneCommandes1
    WHERE idlignecommande = p_idlignecommande;

    DELETE FROM LigneCommandes1
    WHERE idlignecommande = p_idlignecommande;

    DELETE FROM Commandes1
    WHERE idcommande = v_idcommande
      AND NOT EXISTS (
            SELECT 1
            FROM LigneCommandes1
            WHERE idcommande = v_idcommande
        );

    COMMIT;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        NULL;
END;
/
