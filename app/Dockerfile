# Multi-stage security hardened Dockerfile
FROM node:20-alpine AS builder
WORKDIR /app
COPY src/ ./src/

FROM node:20-alpine AS runner
WORKDIR /app

# Create unprivileged user (UID 10001)
RUN addgroup -g 10001 appgroup && \
    adduser -u 10001 -G appgroup -s /bin/sh -D appuser

COPY --from=builder --chown=appuser:appgroup /app/src ./src

USER 10001
EXPOSE 8080

CMD ["node", "src/index.js"]
