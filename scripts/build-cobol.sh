#!/bin/bash
# =================================================================
# build-cobol.sh - Compilation des programmes COBOL
# Prérequis: GnuCOBOL (cobc) installé
# =================================================================
set -euo pipefail

COBOL_DIR="$(cd "$(dirname "$0")/../cobol" && pwd)"
DATA_DIR="${COBOL_DIR}/data"

echo "=== Compilation des programmes COBOL ==="
echo "Répertoire COBOL: ${COBOL_DIR}"

# Vérification de GnuCOBOL
if ! command -v cobc &>/dev/null; then
  echo "ERREUR: GnuCOBOL (cobc) non trouvé."
  echo "Installation: sudo apt-get install gnucobol  (Debian/Ubuntu)"
  echo "              sudo dnf install gnucobol       (Fedora/RHEL)"
  exit 1
fi

echo "Version GnuCOBOL: $(cobc --version | head -1)"

# Création du répertoire data
mkdir -p "${DATA_DIR}"

# Compilation du moteur principal
echo ""
echo "[1/2] Compilation de BANKENGN.CBL..."
cobc -x -free \
  -I "${COBOL_DIR}/copybooks" \
  "${COBOL_DIR}/BANKENGN.CBL" \
  -o "${COBOL_DIR}/bankengn"
echo "      -> ${COBOL_DIR}/bankengn [OK]"

# Compilation de l'initialisateur de données
echo "[2/2] Compilation de ACCTINIT.CBL..."
cobc -x -free \
  -I "${COBOL_DIR}/copybooks" \
  "${COBOL_DIR}/ACCTINIT.CBL" \
  -o "${COBOL_DIR}/acctinit"
echo "      -> ${COBOL_DIR}/acctinit [OK]"

echo ""
echo "=== Compilation terminée avec succès ==="
