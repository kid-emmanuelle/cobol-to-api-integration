'use strict';

const { execFile } = require('child_process');
const fs = require('fs');
const path = require('path');
const { v4: uuidv4 } = require('uuid');
const logger = require('../utils/logger');

const COBOL_ENGINE = process.env.COBOL_ENGINE_PATH
  ? path.resolve(process.env.COBOL_ENGINE_PATH)
  : path.resolve(__dirname, '../../../cobol/bankengn');

const DATA_DIR = process.env.DATA_DIR
  ? path.resolve(process.env.DATA_DIR)
  : path.resolve(__dirname, '../../../cobol/data');

/**
 * Exécute le moteur COBOL avec une requête structurée.
 * Protocole pipe-delimited: OPERATION|ACCOUNT_ID|AMOUNT|DESCRIPTION|OWNER|TYPE|TARGET
 * Réponse: CODE|MESSAGE|ACCOUNT_ID|BALANCE|TXN_ID|DATE|TIME
 */
async function callCobolEngine(operation, params = {}) {
  const requestId = uuidv4().replace(/-/g, '').substring(0, 16);
  const reqFile = path.join(DATA_DIR, `REQUEST.TMP`);
  const resFile = path.join(DATA_DIR, `RESPONSE.TMP`);

  const amount = params.amount !== undefined
    ? Number(params.amount).toFixed(2)
    : '0.00';

  const requestLine = [
    (operation || '').padEnd(4).substring(0, 4),
    (params.accountId || '').padEnd(10).substring(0, 10),
    amount,
    (params.description || '').substring(0, 50),
    (params.owner || '').substring(0, 40),
    (params.accountType || '').padEnd(2).substring(0, 2),
    (params.targetAccountId || '').padEnd(10).substring(0, 10)
  ].join('|');

  // Écriture atomique de la requête
  fs.writeFileSync(reqFile, requestLine + '\n', { encoding: 'utf8' });

  return new Promise((resolve, reject) => {
    execFile(
      COBOL_ENGINE,
      [],
      {
        cwd: path.join(DATA_DIR, '..'),
        timeout: 10000,
        maxBuffer: 4096
      },
      (error, stdout, stderr) => {
        if (error && error.code !== 0) {
          logger.error(`COBOL engine error: ${error.message}`, { stderr });
          return reject(new Error('Erreur interne du moteur COBOL'));
        }

        try {
          if (!fs.existsSync(resFile)) {
            return reject(new Error('Pas de réponse du moteur COBOL'));
          }
          const raw = fs.readFileSync(resFile, { encoding: 'utf8' }).trim();
          const parsed = parseCobolResponse(raw);
          resolve(parsed);
        } catch (parseErr) {
          logger.error('Erreur parsing réponse COBOL', { parseErr });
          reject(new Error('Réponse COBOL invalide'));
        } finally {
          // Nettoyage des fichiers temporaires
          try { fs.unlinkSync(reqFile); } catch (_) {}
          try { fs.unlinkSync(resFile); } catch (_) {}
        }
      }
    );
  });
}

/**
 * Parse la réponse pipe-delimited du moteur COBOL.
 */
function parseCobolResponse(raw) {
  const parts = raw.split('|');
  const returnCode = parseInt(parts[0] || '9999', 10);
  const balance = parseFloat((parts[3] || '0').replace(/\s/g, '')) || 0;

  return {
    returnCode,
    success: returnCode === 0,
    message: (parts[1] || '').trim(),
    accountId: (parts[2] || '').trim(),
    balance: Math.round(balance * 100) / 100,
    transactionId: (parts[4] || '').trim(),
    date: (parts[5] || '').trim(),
    time: (parts[6] || '').trim()
  };
}

/**
 * Mappe les codes retour COBOL en codes HTTP.
 */
function cobolCodeToHttp(returnCode) {
  const map = {
    0: 200,
    1: 404,
    2: 422,
    3: 403,
    4: 410,
    5: 400,
    9999: 500
  };
  return map[returnCode] || 500;
}

module.exports = { callCobolEngine, cobolCodeToHttp };
