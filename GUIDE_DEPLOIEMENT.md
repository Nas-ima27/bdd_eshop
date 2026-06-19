# Guide de Déploiement — EShop BDD Distribuée (Oracle XE + Docker)

## Architecture

Le projet implémente une base de données distribuée en **fragmentation horizontale** sur `LigneCommandes` :

| Instance | Conteneur | Port | Rôle |
|---|---|---|---|
| **Global** | `Eshop-global` | 1520 | Vue unifiée, db links, triggers de routage |
| **Site 1** | `Eshop-site1` | 1523 | Gros volumes (`quantite >= 100`) |
| **Site 2** | `Eshop-site2` | 1522 | Détail (`quantite < 100`) |

**Credentials :**
- System Oracle : `system / Eshop`
- Global DB : `globaldb / globaldb`
- Site 1 : `site1 / site1`
- Site 2 : `site2 / site2`

---

## Prérequis

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) installé et **démarré**
- Git Bash ou WSL (pour exécuter les scripts `.sh`)

---

## Étape 1 — Cloner le dépôt

```bash
git clone https://github.com/Nas-ima27/bdd_eshop.git
cd bdd_eshop
```

---

## Étape 2 — Démarrer les conteneurs

```bash
docker-compose up -d
```

Vérifier que les 3 conteneurs sont bien démarrés :

```bash
docker ps
```

Attendre que les bases Oracle soient prêtes (~2 minutes chacune) :

```bash
docker logs -f Eshop-site1
# Attendre le message : "DATABASE IS READY TO USE!"
# Ctrl+C pour quitter les logs
```

Répéter pour `Eshop-site2` et `Eshop-global`.

---

## Étape 3 — Initialiser les bases de données

> **Important :** respecter cet ordre. Le script global crée les database links vers site1 et site2, qui doivent exister avant.

### 3.1 Initialiser Site 1

```bash
docker exec -it Eshop-site1 bash /init/init-site1.sh
```

Crée :
- Utilisateur `site1`
- Tables, procédures, données initiales, indexes

### 3.2 Initialiser Site 2

```bash
docker exec -it Eshop-site2 bash /init/init-site2.sh
```

Crée :
- Utilisateur `site2`
- Tables, procédures, données initiales, indexes

### 3.3 Initialiser la base Globale

```bash
docker exec -it Eshop-global bash /init/init-global.sh
```

Crée :
- Utilisateur `globaldb`
- Database links `SITE1_DB` → `oracle-site1:1521` et `SITE2_DB` → `oracle-site2:1521`
- Vues distribuées (`LigneCommandes_Global`, etc.)
- Triggers de routage automatique (`SYC_INSERT_LIGNE`, `SYC_UPDATE_LIGNE`, `SYC_DELETE_LIGNE`)
- Indexes

---

## Étape 4 — Vérifier le déploiement

### Se connecter aux bases

```bash
# Base globale
docker exec -it Eshop-global sqlplus globaldb/globaldb@XEPDB1

# Site 1
docker exec -it Eshop-site1 sqlplus site1/site1@XEPDB1

# Site 2
docker exec -it Eshop-site2 sqlplus site2/site2@XEPDB1
```

### Tester les database links (depuis global)

```sql
-- Vérifier la connexion aux sites distants
SELECT COUNT(*) FROM LigneCommandes1@SITE1_DB;
SELECT COUNT(*) FROM LigneCommandes2@SITE2_DB;
```

---

## Étape 5 — Exécuter le scénario de test complet

Le fichier `global/tests.sql` couvre 11 étapes de validation :

```bash
docker exec -it Eshop-global sqlplus globaldb/globaldb@XEPDB1 @/scripts/global/tests.sql
```

### Ce que le scénario vérifie

| Étape | Test |
|---|---|
| 1 | Préparation — insertion de commandes sur les deux sites |
| 2 | Procédures locales `insertligne1` / `insertligne2` |
| 3 | Trigger `SYC_INSERT_LIGNE` — routage automatique selon quantité |
| 4 | Trigger `SYC_UPDATE_LIGNE` — mise à jour sur le même site |
| 5 | Trigger `SYC_UPDATE_LIGNE` — **déplacement Site1 → Site2** quand quantite passe sous 100 |
| 6 | Trigger `SYC_DELETE_LIGNE` — suppression via vue globale |
| 7 | Procédures `updateligne1` / `deleteligne1` |
| 8 | Requête distribuée — commandes par client en 2026 |
| 9 | Requête distribuée — CA par catégorie en 2026 |
| 10 | Plan d'exécution (`EXPLAIN PLAN`) |
| 11 | Contraintes CHECK — rejets attendus (quantite invalide pour le site) |

---

## Gestion des conteneurs

```bash
# Arrêter sans supprimer les données
docker-compose stop

# Relancer après un arrêt
docker-compose start

# Voir les logs d'un conteneur
docker logs Eshop-global

# Reset complet (supprime toutes les données)
docker-compose down -v
```

Après un reset complet, reprendre depuis l'**Étape 3**.

---

## Dépannage

### Erreur "ORA-12541: No listener" lors de l'init global

Les bases site1/site2 ne sont pas encore prêtes. Attendre et réessayer.

### Erreur "ORA-01017: invalid username/password"

Vérifier que les scripts `user1.sql` / `user2.sql` ont bien été exécutés avant `init-global.sh`.

### Database link injoignable depuis global

Les conteneurs communiquent via le réseau Docker par leur nom (`oracle-site1`, `oracle-site2`). Vérifier que les trois conteneurs sont dans le même réseau :

```bash
docker network inspect bdd_eshop_default
```

### Réinitialiser un seul site

Les scripts sont idempotents (DROP USER CASCADE avant CREATE). Il suffit de relancer le script d'init du site concerné.
