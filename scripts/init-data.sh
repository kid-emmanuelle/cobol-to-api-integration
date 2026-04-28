#!/bin/bash
# =================================================================
# init-data.sh - Initialisation des données de test
# =================================================================
set -euo pipefail

COBOL_DIR="$(cd "$(dirname "$0")/../cobol" && pwd)"
DATA_DIR="${COBOL_DIR}/data"

echo "=== Initialisation des données de test ==="

mkdir -p "${DATA_DIR}"

if [ ! -f "${COBOL_DIR}/acctinit" ]; then
  echo "ERREUR: acctinit non trouvé. Lancez d'abord: npm run build:cobol"
  exit 1
fi

# Suppression des anciens fichiers
rm -f "${DATA_DIR}/ACCOUNTS.DAT" \
      "${DATA_DIR}/ACCOUNTS.DAT.idx" \
      "${DATA_DIR}/TRANSACTIONS.DAT" \
      "${DATA_DIR}/TRANSACTIONS.DAT.idx" \
      "${DATA_DIR}/TXNEXPORT.TXT"

echo "Création des comptes de test..."
cd "${COBOL_DIR}" && ./acctinit

echo ""
echo "=== Données initialisées ==="
echo "Comptes créés:"
echo "  ACC0000001 - Jean Dupont      (Courant  - 15 000,00 €)"
echo "  ACC0000002 - Marie Martin     (Epargne  - 75 000,00 €)"
echo "  ACC0000003 - SARL TechCorp   (Business - 250 000,00 €)"
echo "  ACC0000004 - Pierre Leclerc  (Courant  - 500,00 € - BLOQUE)"
