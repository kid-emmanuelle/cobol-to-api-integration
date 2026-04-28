'use strict';

const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const morgan = require('morgan');

const logger = require('./utils/logger');
const accountRoutes = require('./routes/accounts');
const transactionRoutes = require('./routes/transactions');
const { errorHandler } = require('./middleware/errorHandler');

const app = express();
const PORT = process.env.PORT || 3000;

// Sécurité & middlewares
app.use(helmet());
app.use(cors({
  origin: process.env.ALLOWED_ORIGINS
    ? process.env.ALLOWED_ORIGINS.split(',')
    : ['http://localhost:3000'],
  methods: ['GET', 'POST', 'PUT'],
  allowedHeaders: ['Content-Type', 'Authorization']
}));
app.use(express.json({ limit: '10kb' }));
app.use(morgan('combined', { stream: { write: msg => logger.info(msg.trim()) } }));

// Routes
app.use('/api/v1/accounts', accountRoutes);
app.use('/api/v1/transactions', transactionRoutes);

// Healthcheck
app.get('/health', (req, res) => {
  res.json({
    status: 'UP',
    service: 'cobol-bank-api',
    timestamp: new Date().toISOString(),
    engine: 'COBOL BANKENGN v1.0'
  });
});

// 404
app.use((req, res) => {
  res.status(404).json({ error: 'Endpoint introuvable', path: req.path });
});

// Gestionnaire d'erreurs global
app.use(errorHandler);

// Démarrage
if (require.main === module) {
  app.listen(PORT, () => {
    logger.info(`Serveur COBOL Bank API démarré sur le port ${PORT}`);
    logger.info(`Moteur COBOL: ${process.env.COBOL_ENGINE_PATH || '../cobol/bankengn'}`);
  });
}

module.exports = app;
