'use strict';

const express = require('express');
const { body, param, validationResult } = require('express-validator');
const { callCobolEngine, cobolCodeToHttp } = require('../services/cobolBridge');
const logger = require('../utils/logger');

const router = express.Router();

/**
 * POST /api/v1/accounts
 * Création d'un nouveau compte bancaire
 */
router.post(
  '/',
  [
    body('accountId')
      .trim()
      .isLength({ min: 3, max: 10 })
      .matches(/^[A-Z0-9]+$/)
      .withMessage('accountId: 3-10 caractères alphanumériques majuscules'),
    body('owner')
      .trim()
      .isLength({ min: 2, max: 40 })
      .withMessage('owner: 2-40 caractères requis'),
    body('accountType')
      .trim()
      .isIn(['CH', 'SA', 'BU'])
      .withMessage('accountType: CH (courant), SA (épargne), BU (professionnel)')
  ],
  async (req, res, next) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({ errors: errors.array() });
    }
    try {
      const result = await callCobolEngine('CREA', {
        accountId: req.body.accountId,
        owner: req.body.owner,
        accountType: req.body.accountType
      });
      logger.info('CREATE_ACCOUNT', { accountId: req.body.accountId, result });
      res.status(result.success ? 201 : cobolCodeToHttp(result.returnCode)).json(
        formatAccountResponse(result)
      );
    } catch (err) {
      next(err);
    }
  }
);

/**
 * GET /api/v1/accounts/:accountId/balance
 * Consultation du solde
 */
router.get(
  '/:accountId/balance',
  [
    param('accountId')
      .trim()
      .isLength({ min: 3, max: 10 })
      .matches(/^[A-Z0-9]+$/)
      .withMessage('accountId invalide')
  ],
  async (req, res, next) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({ errors: errors.array() });
    }
    try {
      const result = await callCobolEngine('BALQ', {
        accountId: req.params.accountId
      });
      logger.info('BALANCE_INQUIRY', { accountId: req.params.accountId });
      res.status(cobolCodeToHttp(result.returnCode)).json(
        formatAccountResponse(result)
      );
    } catch (err) {
      next(err);
    }
  }
);

/**
 * POST /api/v1/accounts/:accountId/deposit
 * Dépôt sur un compte
 */
router.post(
  '/:accountId/deposit',
  [
    param('accountId').trim().isLength({ min: 3, max: 10 }).matches(/^[A-Z0-9]+$/),
    body('amount')
      .isFloat({ min: 0.01, max: 999999999 })
      .withMessage('amount: montant positif requis'),
    body('description').optional().trim().isLength({ max: 50 })
  ],
  async (req, res, next) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({ errors: errors.array() });
    }
    try {
      const result = await callCobolEngine('DEPO', {
        accountId: req.params.accountId,
        amount: req.body.amount,
        description: req.body.description || 'Depot'
      });
      logger.info('DEPOSIT', {
        accountId: req.params.accountId,
        amount: req.body.amount,
        txnId: result.transactionId
      });
      res.status(cobolCodeToHttp(result.returnCode)).json(
        formatTransactionResponse(result)
      );
    } catch (err) {
      next(err);
    }
  }
);

/**
 * POST /api/v1/accounts/:accountId/withdraw
 * Retrait d'un compte
 */
router.post(
  '/:accountId/withdraw',
  [
    param('accountId').trim().isLength({ min: 3, max: 10 }).matches(/^[A-Z0-9]+$/),
    body('amount')
      .isFloat({ min: 0.01, max: 50000 })
      .withMessage('amount: entre 0.01 et 50000'),
    body('description').optional().trim().isLength({ max: 50 })
  ],
  async (req, res, next) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({ errors: errors.array() });
    }
    try {
      const result = await callCobolEngine('WITH', {
        accountId: req.params.accountId,
        amount: req.body.amount,
        description: req.body.description || 'Retrait'
      });
      logger.info('WITHDRAWAL', {
        accountId: req.params.accountId,
        amount: req.body.amount,
        txnId: result.transactionId
      });
      res.status(cobolCodeToHttp(result.returnCode)).json(
        formatTransactionResponse(result)
      );
    } catch (err) {
      next(err);
    }
  }
);

/**
 * POST /api/v1/accounts/:accountId/transfer
 * Virement vers un autre compte
 */
router.post(
  '/:accountId/transfer',
  [
    param('accountId').trim().isLength({ min: 3, max: 10 }).matches(/^[A-Z0-9]+$/),
    body('targetAccountId')
      .trim()
      .isLength({ min: 3, max: 10 })
      .matches(/^[A-Z0-9]+$/)
      .withMessage('targetAccountId invalide'),
    body('amount')
      .isFloat({ min: 0.01, max: 999999999 })
      .withMessage('amount: montant positif requis'),
    body('description').optional().trim().isLength({ max: 50 })
  ],
  async (req, res, next) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({ errors: errors.array() });
    }
    if (req.params.accountId === req.body.targetAccountId) {
      return res.status(400).json({
        error: 'Le compte source et destinataire ne peuvent pas être identiques'
      });
    }
    try {
      const result = await callCobolEngine('TRSF', {
        accountId: req.params.accountId,
        targetAccountId: req.body.targetAccountId,
        amount: req.body.amount,
        description: req.body.description || 'Virement'
      });
      logger.info('TRANSFER', {
        from: req.params.accountId,
        to: req.body.targetAccountId,
        amount: req.body.amount,
        txnId: result.transactionId
      });
      res.status(cobolCodeToHttp(result.returnCode)).json(
        formatTransactionResponse(result)
      );
    } catch (err) {
      next(err);
    }
  }
);

// Formateurs de réponse
function formatAccountResponse(result) {
  return {
    success: result.success,
    returnCode: result.returnCode,
    message: result.message,
    data: result.success ? {
      accountId: result.accountId,
      balance: result.balance,
      currency: 'EUR',
      date: result.date,
      time: result.time
    } : null,
    error: !result.success ? result.message : null
  };
}

function formatTransactionResponse(result) {
  return {
    success: result.success,
    returnCode: result.returnCode,
    message: result.message,
    data: result.success ? {
      transactionId: result.transactionId,
      accountId: result.accountId,
      balanceAfter: result.balance,
      currency: 'EUR',
      date: result.date,
      time: result.time
    } : null,
    error: !result.success ? result.message : null
  };
}

module.exports = router;
