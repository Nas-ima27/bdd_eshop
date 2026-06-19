CREATE VIEW LigneCommandes_Global AS

SELECT * FROM LigneCommandes1@SITE1_DB

UNION ALL

SELECT * FROM LigneCommandes2@SITE2_DB;