FROM node:20-alpine
ARG SURUM=dev
ENV SURUM=${SURUM}
WORKDIR /app
COPY server.js migrate.sh temizle.sh .
EXPOSE 8080
USER node
# exec form: SIGTERM dogrudan node'a gider (shell araya girmez)
CMD ["node", "server.js"]
