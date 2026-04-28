'use strict';

const logger = require('../utils/logger');

function errorHandler(err, req, res, next) {
  logger.error('Unhandled error', {
    message: err.message,
    stack: process.env.NODE_ENV !== 'production' ? err.stack : undefined,
    path: req.path,
    method: req.method
  });

  // Ne pas exposer les détails en production
  const isDev = process.env.NODE_ENV !== 'production';

  res.status(err.status || 500).json({
    success: false,
    error: 'Erreur interne du serveur',
    detail: isDev ? err.message : undefined
  });
}

module.exports = { errorHandler };
