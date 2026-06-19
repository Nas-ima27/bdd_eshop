INSERT INTO Clients2
VALUES(

    1,
    'C002',
    'Carrefour'

);

---------------------------------------------------

INSERT INTO Produits2
VALUES(

    1,
    20,
    'Souris Logitech',
    250

);

---------------------------------------------------

INSERT INTO Commandes2
VALUES(

    1,
    1,
    1,
    SYSDATE

);

---------------------------------------------------

INSERT INTO LigneCommandes2
VALUES(

    1,
    1,
    1,
    20,
    0

);

COMMIT;