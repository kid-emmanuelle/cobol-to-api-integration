'use strict';

const request = require('supertest');
const app = require('../../src/server');
const { callCobolEngine } = require('../../src/services/cobolBridge');

jest.mock('../../src/services/cobolBridge');

describe('Accounts API', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe('POST /api/v1/accounts', () => {
    it('devrait créer un compte avec des données valides', async () => {
      callCobolEngine.mockResolvedValue({
        returnCode: 0,
        success: true,
        message: 'Compte cree avec succes',
        accountId: 'TESTACCT01',
        balance: 0,
        transactionId: '',
        date: '20260428',
        time: '120000'
      });

      const res = await request(app)
        .post('/api/v1/accounts')
        .send({ accountId: 'TESTACCT01', owner: 'Test User', accountType: 'CH' });

      expect(res.status).toBe(201);
      expect(res.body.success).toBe(true);
      expect(res.body.data.accountId).toBe('TESTACCT01');
    });

    it('devrait rejeter un accountId invalide', async () => {
      const res = await request(app)
        .post('/api/v1/accounts')
        .send({ accountId: 'invalid id!', owner: 'Test', accountType: 'CH' });

      expect(res.status).toBe(400);
      expect(res.body.errors).toBeDefined();
    });

    it('devrait rejeter un type de compte invalide', async () => {
      const res = await request(app)
        .post('/api/v1/accounts')
        .send({ accountId: 'ACC001', owner: 'Test', accountType: 'XX' });

      expect(res.status).toBe(400);
    });
  });

  describe('GET /api/v1/accounts/:accountId/balance', () => {
    it('devrait retourner le solde d\'un compte existant', async () => {
      callCobolEngine.mockResolvedValue({
        returnCode: 0,
        success: true,
        message: 'Consultation solde effectuee',
        accountId: 'ACC0000001',
        balance: 15000.00,
        transactionId: '',
        date: '20260428',
        time: '120000'
      });

      const res = await request(app).get('/api/v1/accounts/ACC0000001/balance');
      expect(res.status).toBe(200);
      expect(res.body.data.balance).toBe(15000);
    });

    it('devrait retourner 404 pour un compte inexistant', async () => {
      callCobolEngine.mockResolvedValue({
        returnCode: 1,
        success: false,
        message: 'ERREUR: Compte introuvable',
        accountId: '',
        balance: 0,
        transactionId: '',
        date: '',
        time: ''
      });

      const res = await request(app).get('/api/v1/accounts/UNKNOWN001/balance');
      expect(res.status).toBe(404);
    });
  });

  describe('POST /api/v1/accounts/:accountId/deposit', () => {
    it('devrait effectuer un dépôt valide', async () => {
      callCobolEngine.mockResolvedValue({
        returnCode: 0,
        success: true,
        message: 'Depot effectue avec succes',
        accountId: 'ACC0000001',
        balance: 16000.00,
        transactionId: 'TXN202604281200001',
        date: '20260428',
        time: '120000'
      });

      const res = await request(app)
        .post('/api/v1/accounts/ACC0000001/deposit')
        .send({ amount: 1000, description: 'Test depot' });

      expect(res.status).toBe(200);
      expect(res.body.data.transactionId).toBeDefined();
      expect(res.body.data.balanceAfter).toBe(16000);
    });

    it('devrait rejeter un montant négatif', async () => {
      const res = await request(app)
        .post('/api/v1/accounts/ACC0000001/deposit')
        .send({ amount: -100 });

      expect(res.status).toBe(400);
    });
  });

  describe('POST /api/v1/accounts/:accountId/withdraw', () => {
    it('devrait retourner 422 si fonds insuffisants', async () => {
      callCobolEngine.mockResolvedValue({
        returnCode: 2,
        success: false,
        message: 'ERREUR: Fonds insuffisants',
        accountId: 'ACC0000001',
        balance: 0,
        transactionId: '',
        date: '',
        time: ''
      });

      const res = await request(app)
        .post('/api/v1/accounts/ACC0000001/withdraw')
        .send({ amount: 999999 });

      expect(res.status).toBe(422);
    });
  });

  describe('POST /api/v1/accounts/:accountId/transfer', () => {
    it('devrait rejeter un virement vers soi-même', async () => {
      const res = await request(app)
        .post('/api/v1/accounts/ACC0000001/transfer')
        .send({
          targetAccountId: 'ACC0000001',
          amount: 100,
          description: 'Auto-virement'
        });

      expect(res.status).toBe(400);
    });
  });

  describe('GET /health', () => {
    it('devrait retourner le statut UP', async () => {
      const res = await request(app).get('/health');
      expect(res.status).toBe(200);
      expect(res.body.status).toBe('UP');
    });
  });
});
