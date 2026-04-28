# =================================================================
# Dockerfile - COBOL Bank API
# Multi-stage: build COBOL + runtime Node.js
# =================================================================
FROM ubuntu:22.04 AS cobol-builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    gnucobol \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build/cobol
COPY cobol/ ./
RUN mkdir -p data && \
    cobc -x -free -I copybooks BANKENGN.CBL -o bankengn && \
    cobc -x -free -I copybooks ACCTINIT.CBL -o acctinit

# =================================================================
FROM node:20-alpine AS runtime

RUN apk add --no-cache libcob

WORKDIR /app

COPY api/package*.json ./
RUN npm ci --only=production && npm cache clean --force

COPY api/src/ ./src/
COPY --from=cobol-builder /build/cobol/bankengn /app/cobol/bankengn
COPY --from=cobol-builder /build/cobol/acctinit /app/cobol/acctinit

RUN mkdir -p /app/cobol/data /app/logs && \
    addgroup -S cobolapi && adduser -S cobolapi -G cobolapi && \
    chown -R cobolapi:cobolapi /app

USER cobolapi

ENV NODE_ENV=production \
    PORT=3000 \
    COBOL_ENGINE_PATH=/app/cobol/bankengn \
    DATA_DIR=/app/cobol/data \
    LOG_LEVEL=info

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s \
  CMD wget -qO- http://localhost:3000/health || exit 1

CMD ["node", "src/server.js"]
