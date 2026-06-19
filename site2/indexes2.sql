CREATE INDEX idx_ligne2_produit

ON LigneCommandes2(idproduit);

---------------------------------------------------

CREATE INDEX idx_commande2_client

ON Commandes2(idclient);

---------------------------------------------------

CREATE INDEX idx_commande2_date

ON Commandes2(datecommande);