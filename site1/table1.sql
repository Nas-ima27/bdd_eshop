CREATE TABLE Clients1 (
    idclient NUMBER PRIMARY KEY,
    codeclient VARCHAR2(50),
    societe VARCHAR2(100)
);

CREATE TABLE Produits1 (
    idproduit NUMBER PRIMARY KEY,
    idcateg NUMBER,
    designation VARCHAR2(100),
    prixunitaire NUMBER(10,2)
);

CREATE TABLE Commandes1 (
    idcommande NUMBER PRIMARY KEY,
    idemploye NUMBER,
    idclient NUMBER,
    datecommande DATE,
    FOREIGN KEY(idclient)
    REFERENCES Clients1(idclient)
);

CREATE TABLE LigneCommandes1 (
    idlignecommande NUMBER PRIMARY KEY,
    idcommande NUMBER,
    idproduit NUMBER,
    quantite NUMBER,
    remise NUMBER(5,2),
    FOREIGN KEY(idcommande)
    REFERENCES Commandes1(idcommande),
    FOREIGN KEY(idproduit)
    REFERENCES Produits1(idproduit),
    CHECK(quantite >= 100)
);
