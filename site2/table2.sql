CREATE TABLE Clients2 (
    idclient NUMBER PRIMARY KEY,
    codeclient VARCHAR2(50),
    societe VARCHAR2(100)
);

CREATE TABLE Produits2 (
    idproduit NUMBER PRIMARY KEY,
    idcateg NUMBER,
    designation VARCHAR2(100),
    prixunitaire NUMBER(10,2)
);

CREATE TABLE Commandes2 (
    idcommande NUMBER PRIMARY KEY,
    idemploye NUMBER,
    idclient NUMBER,
    datecommande DATE,
    FOREIGN KEY(idclient)
    REFERENCES Clients2(idclient)
);

CREATE TABLE LigneCommandes2 (
    idlignecommande NUMBER PRIMARY KEY,
    idcommande NUMBER,
    idproduit NUMBER,
    quantite NUMBER,
    remise NUMBER(5,2),
    FOREIGN KEY(idcommande)
    REFERENCES Commandes2(idcommande),
    FOREIGN KEY(idproduit)
    REFERENCES Produits2(idproduit),
    CHECK(quantite < 100)
);
