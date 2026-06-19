-- ============================================================
-- PLAN D'EXECUTION : nombre de commandes par client en 2026
-- ============================================================
-- Cette requete est distribuee : elle accede a deux tables
-- distantes via les database links SITE1_DB et SITE2_DB.
-- Oracle genere un plan en plusieurs etapes decrites ci-dessous.
-- ============================================================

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

SELECT *
FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ============================================================
-- ANALYSE DU PLAN D'EXECUTION
-- ============================================================
--
-- Operations attendues et leur cout :
--
-- 1. REMOTE (acces distant via database link)
--    - Oracle envoie une sous-requete a chaque site distant.
--    - Si aucun index sur datecommande n'existe sur le site,
--      Oracle effectue un FULL TABLE SCAN sur Commandes1 et
--      Commandes2 : toutes les lignes de la table sont lues
--      pour trouver celles de 2026. C'est l'operation la plus
--      couteuse, surtout si les tables sont volumineuses.
--    - Cout eleve : proportionnel au nombre total de lignes
--      dans Commandes, pas seulement celles de 2026.
--
-- 2. UNION ALL
--    - Les resultats des deux sites sont simplement concatenes
--      sans tri ni deduplication.
--    - Operation peu couteuse : pas de tri, pas de hachage.
--
-- 3. HASH GROUP BY (ou SORT GROUP BY)
--    - Oracle regroupe les lignes par idclient pour calculer
--      COUNT(*). Oracle utilise generalement un HASH GROUP BY
--      qui construit une table de hachage en memoire.
--    - Si le volume depasse la memoire allouee (PGA), Oracle
--      bascule vers des operations de tri sur disque (TEMP),
--      ce qui augmente significativement le cout.
--    - Un SORT GROUP BY peut apparaitre a la place si Oracle
--      juge plus efficace de trier les donnees avant de grouper.
--
-- OPERATIONS COUTEUSES identifiees :
--
--   * FULL TABLE SCAN sur Commandes1 et Commandes2 :
--     Sans index sur datecommande, Oracle parcourt 100% des
--     lignes. Sur une table de N lignes, le cout est O(N)
--     meme si seule une fraction appartient a 2026.
--
--   * Transfert reseau (REMOTE) :
--     Dans une requete distribuee, les lignes filtrees sont
--     rapatriees via le reseau depuis chaque site. Plus le
--     filtre est peu selectif (full scan), plus le volume
--     transfere est important, augmentant la latence globale.
--
--   * HASH GROUP BY avec deversement sur disque :
--     Si le nombre de clients distincts est tres grand,
--     la table de hachage peut deborder en zone temporaire,
--     rendant cette etape tres couteuse en I/O.
--
-- AMELIORATIONS APPORTEES PAR LES INDEX (voir indexes1.sql / indexes2.sql) :
--
--   * idx_commande1_date sur Commandes1(datecommande)
--     et idx_commande2_date sur Commandes2(datecommande) :
--     Oracle remplace le FULL TABLE SCAN par un INDEX RANGE SCAN,
--     ne lisant que les lignes dont datecommande est en 2026.
--     Le cout passe de O(N) a O(nb_lignes_2026), ce qui reduit
--     aussi le volume transfere via le database link.
--
--   * idx_commande1_client / idx_commande2_client :
--     Utile si Oracle choisit une strategie index-based pour
--     le GROUP BY, mais l'impact est moindre que l'index date.
-- ============================================================
