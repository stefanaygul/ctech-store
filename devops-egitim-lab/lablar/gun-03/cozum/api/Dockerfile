# Gun 3 - Gun 3 Modul 1 cozumu. Multi-stage, alpine tabanli, root olmayan kullanici.
# --- 1. asama: bagimliliklar ---
FROM node:20-alpine AS deps

WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

# --- 2. asama: calisma zamani ---
FROM node:20-alpine

ENV NODE_ENV=production
WORKDIR /app

# Gun 3 Modul 4: temel imajin isletim sistemi paketlerini son yamalara guncelle.
RUN apk --no-cache upgrade

RUN addgroup -S app && adduser -S -G app app

COPY --from=deps --chown=app:app /app/node_modules ./node_modules
COPY --chown=app:app package.json ./
COPY --chown=app:app src ./src

USER app

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD node -e "require('http').get('http://127.0.0.1:3000/health',r=>process.exit(r.statusCode===200?0:1)).on('error',()=>process.exit(1))"

CMD ["node", "src/index.js"]
