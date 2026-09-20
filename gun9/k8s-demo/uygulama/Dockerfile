FROM node:20-alpine
ARG SURUM=dev
ENV SURUM=${SURUM} NODE_ENV=production
WORKDIR /app
# once bagimliliklar (katman cache'i), sonra kod
COPY package.json package-lock.json ./
RUN npm ci --omit=dev
COPY server.js migrate.sh temizle.sh ./
EXPOSE 8080
# sayisal UID: runAsNonRoot kontrolu icin kubelet sayisal kullanici ister ("node" adi yetmez)
USER 1000
# exec form: SIGTERM dogrudan node'a gider (shell araya girmez)
CMD ["node", "server.js"]
