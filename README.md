# COBOL Bank API - Modernisation Legacy

Système de gestion de transactions bancaires combinant un moteur métier **COBOL** et une couche **API REST Node.js**. Ce projet démontre une approche de modernisation d'applications mainframe via l'interopérabilité avec des architectures cloud-ready.

---

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                   Client HTTP / Frontend                │
└──────────────────────────┬──────────────────────────────┘
                           │ REST (JSON)
┌──────────────────────────▼──────────────────────────────┐
│              API REST  Node.js (Express)                │
│  /accounts  /transactions  /health                      │
│  Validation • Sécurité • Logging (Winston)              │
└──────────────────────────┬──────────────────────────────┘
                           │ Pipe IPC (fichiers temporaires)
┌──────────────────────────▼──────────────────────────────┐
│           Moteur COBOL - BANKENGN.CBL                   │
│  Dépôt • Retrait • Virement • Consultation solde        │
│  Règles métier • Plafonds • Découverts                  │
└──────────────────────────┬──────────────────────────────┘
                           │ Fichiers VSAM Indexés
┌──────────────────────────▼──────────────────────────────┐
│         Stockage VSAM simulé (GnuCOBOL ISAM)            │
│  ACCOUNTS.DAT • TRANSACTIONS.DAT                        │
└─────────────────────────────────────────────────────────┘
```

---

## Structure du projet

```
cobol-to-api-integration/
├── cobol/
│   ├── copybooks/
│   │   ├── ACCOUNT.CPY        # Structure compte bancaire
│   │   ├── TRANSACTION.CPY    # Structure transaction
│   │   └── APIMSG.CPY         # Messages API ↔ COBOL
│   ├── BANKENGN.CBL           # Moteur principal de transactions
│   ├── ACCTINIT.CBL           # Initialisation des données de test
│   └── data/                  # Fichiers VSAM (générés)
├── api/
│   ├── src/
│   │   ├── server.js          # Point d'entrée Express
│   │   ├── routes/
│   │   │   ├── accounts.js    # Routes comptes bancaires
│   │   │   └── transactions.js # Routes historique transactions
│   │   ├── services/
│   │   │   └── cobolBridge.js # Pont Node.js ↔ COBOL
│   │   ├── middleware/
│   │   │   └── errorHandler.js
│   │   └── utils/
│   │       └── logger.js      # Winston logger
│   ├── tests/
│   │   └── unit/
│   │       └── accounts.test.js
│   ├── package.json
│   ├── jest.config.json
│   └── .env.example
├── scripts/
│   ├── build-cobol.sh         # Compilation GnuCOBOL
│   └── init-data.sh           # Initialisation données test
├── Dockerfile                 # Multi-stage COBOL + Node.js
├── docker-compose.yml
└── .gitignore
```

---

## Prérequis

| Outil | Version minimale |
|---|---|
| GnuCOBOL | 3.1+ |
| Node.js | 18+ |
| npm | 8+ |
| Docker + Compose | (optionnel) |

---

## Démarrage rapide

### 1. Compiler les programmes COBOL

```bash
chmod +x scripts/*.sh
npm run build:cobol --prefix api
# ou directement:
./scripts/build-cobol.sh
```

### 2. Initialiser les données de test

```bash
npm run init:data --prefix api
# ou directement:
./scripts/init-data.sh
```

Comptes créés:
| ID | Propriétaire | Type | Solde | Statut |
|---|---|---|---|---|
| ACC0000001 | Jean Dupont | Courant | 15 000 € | Actif |
| ACC0000002 | Marie Martin | Épargne | 75 000 € | Actif |
| ACC0000003 | SARL TechCorp | Business | 250 000 € | Actif |
| ACC0000004 | Pierre Leclerc | Courant | 500 € | Bloqué |

### 3. Démarrer l'API

```bash
cd api
cp .env.example .env
npm install
npm start        # production
npm run dev      # développement (nodemon)
```

### 4. Via Docker (tout-en-un)

```bash
# Build et démarrage
docker compose up --build

# Initialisation des données (première fois)
docker compose --profile init run data-init
```

---

## API REST

### Base URL: `http://localhost:3000/api/v1`

### Créer un compte
```http
POST /accounts
Content-Type: application/json

{
  "accountId": "ACC0000010",
  "owner": "Alice Durand",
  "accountType": "SA"
}
```

### Consulter le solde
```http
GET /accounts/ACC0000001/balance
```

### Effectuer un dépôt
```http
POST /accounts/ACC0000001/deposit
Content-Type: application/json

{
  "amount": 500.00,
  "description": "Virement salaire"
}
```

### Effectuer un retrait
```http
POST /accounts/ACC0000001/withdraw
Content-Type: application/json

{
  "amount": 200.00,
  "description": "Retrait DAB"
}
```

### Effectuer un virement
```http
POST /accounts/ACC0000001/transfer
Content-Type: application/json

{
  "targetAccountId": "ACC0000002",
  "amount": 1000.00,
  "description": "Remboursement"
}
```

### Historique des transactions
```http
GET /transactions/ACC0000001?limit=10&type=DP
```

### Codes retour COBOL

| Code | Signification | HTTP |
|---|---|---|
| 0000 | Succès | 200/201 |
| 0001 | Compte introuvable | 404 |
| 0002 | Fonds insuffisants | 422 |
| 0003 | Compte bloqué | 403 |
| 0004 | Compte fermé | 410 |
| 0005 | Paramètre invalide / limite dépassée | 400 |
| 9999 | Erreur système | 500 |

---

## Règles métier COBOL

- **Plafond de retrait journalier**: 50 000 €
- **Découvert autorisé**: jusqu'à la limite configurée par compte (défaut 5 000 €)
- **Épargne**: découvert = 0 € (interdit)
- **Compte bloqué/fermé**: toutes opérations refusées
- **Virement**: vérification des deux comptes source et destinataire
- **IDs de transaction**: générés par le moteur COBOL (date + heure + compteur)

---

## Protocole IPC Node.js ↔ COBOL

La communication utilise des fichiers temporaires pipe-delimited:

**Requête** (`REQUEST.TMP`):
```
OPERATION|ACCOUNT_ID|AMOUNT|DESCRIPTION|OWNER|TYPE|TARGET_ACCOUNT
```

**Réponse** (`RESPONSE.TMP`):
```
RETURN_CODE|MESSAGE|ACCOUNT_ID|BALANCE|TXN_ID|DATE|TIME
```

---

## Tests

```bash
cd api
npm test                    # Tests unitaires (Jest + mocks COBOL)
npm run test:integration    # Tests d'intégration (requiert COBOL compilé)
```

---

## Sécurité

- **Helmet.js**: headers HTTP sécurisés
- **CORS** configuré avec origines autorisées
- **Validation des entrées**: express-validator sur tous les endpoints
- **Pas d'exposition** des détails d'erreur en production
- **Limite de taille** des requêtes JSON (10 KB)
- Utilisateur non-root dans le conteneur Docker

---

## Technologies

| Couche | Technologie |
|---|---|
| Moteur métier | GnuCOBOL 3.1+ (ANSI 85 / ISO 2002) |
| Stockage | Fichiers VSAM indexés (ISAM simulé GnuCOBOL) |
| API REST | Node.js 20 + Express 4 |
| Validation | express-validator |
| Logging | Winston |
| Sécurité | Helmet, CORS, input validation |
| Tests | Jest + Supertest |
| Conteneurisation | Docker multi-stage + Compose |
