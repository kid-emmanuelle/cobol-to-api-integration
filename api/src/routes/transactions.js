'use strict';

const express = require('express');
const { param, query, validationResult } = require('express-validator');
const fs = require('fs');
const path = require('path');
const logger = require('../utils/logger');

const router = express.Router();

const DATA_DIR = process.env.DATA_DIR
  ? path.resolve(process.env.DATA_DIR)
  : path.resolve(__dirname, '../../../cobol/data');

/**
 * GET /api/v1/transactions/:accountId
 * Historique des transactions d'un compte (lecture du fichier VSAM simulé)
 * Note: Lecture directe du fichier séquentiel d'export pour la démo.
 * En production, un programme COBOL dédié TXNLIST.CBL serait invoqué.
 */
router.get(
  '/:accountId',
  [
    param('accountId')
      .trim()
      .isLength({ min: 3, max: 10 })
      .matches(/^[A-Z0-9]+$/)
      .withMessage('accountId invalide'),
    query('limit')
      .optional()
      .isInt({ min: 1, max: 100 })
      .withMessage('limit: entier entre 1 et 100'),
    query('type')
      .optional()
      .isIn(['DP', 'WD', 'TR', 'IQ'])
      .withMessage('type: DP, WD, TR ou IQ')
  ],
  (req, res, next) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({ errors: errors.array() });
    }

    const txnExportFile = path.join(DATA_DIR, 'TXNEXPORT.TXT');
    const accountId = req.params.accountId;
    const limit = parseInt(req.query.limit || '20', 10);
    const typeFilter = req.query.type;

    try {
      if (!fs.existsSync(txnExportFile)) {
        return res.status(200).json({
          success: true,
          accountId,
          transactions: [],
          total: 0,
          message: 'Aucune transaction enregistrée'
        });
      }

      const lines = fs.readFileSync(txnExportFile, { encoding: 'utf8' })
        .split('\n')
        .filter(Boolean);

      let transactions = lines
        .filter(line => line.includes(`|${accountId}|`))
        .map(parseTxnLine)
        .filter(Boolean);

      if (typeFilter) {
        transactions = transactions.filter(t => t.type === typeFilter);
      }

      transactions = transactions
        .sort((a, b) => b.date.localeCompare(a.date))
        .slice(0, limit);

      logger.info('TRANSACTION_HISTORY', { accountId, count: transactions.length });

      res.json({
        success: true,
        accountId,
        transactions,
        total: transactions.length
      });
    } catch (err) {
      next(err);
    }
  }
);

function parseTxnLine(line) {
  const parts = line.split('|');
  if (parts.length < 7) return null;
  return {
    transactionId: (parts[0] || '').trim(),
    accountId: (parts[1] || '').trim(),
    type: (parts[2] || '').trim(),
    amount: parseFloat(parts[3] || '0'),
    date: (parts[4] || '').trim(),
    time: (parts[5] || '').trim(),
    description: (parts[6] || '').trim(),
    status: (parts[7] || '').trim(),
    balanceAfter: parseFloat(parts[8] || '0'),
    currency: 'EUR'
  };
}

module.exports = router;
