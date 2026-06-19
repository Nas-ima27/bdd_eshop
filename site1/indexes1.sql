CREATE INDEX idx_ligne1_prod
ON LigneCommandes1(idproduit);

CREATE INDEX idx_commande1_client
ON Commandes1(idclient);

CREATE INDEX idx_commande1_date
ON Commandes1(datecommande);
