# syntax=docker/dockerfile:1.7

# ---------- bagimliliklar ----------
# Once sadece manifest kopyalanir: kaynak kod degistiginde bu katman
# cache'ten gelir, npm ci yeniden calismaz.
FROM node:20-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

# ---------- runtime ----------
FROM node:20-alpine AS runtime
WORKDIR /app
ENV NODE_ENV=production
ENV PORT=3000

COPY --from=deps /app/node_modules ./node_modules
COPY package.json ./
COPY src ./src

# node:alpine icinde hazir gelen uid 1000. Container'in root calismasi,
# bir RCE'yi dogrudan host riskine cevirir.
USER node
EXPOSE 3000

# Ek paket kurmamak icin healthcheck Node'un kendi fetch'iyle yazildi.
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:3000/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"

CMD ["node", "src/server.js"]
