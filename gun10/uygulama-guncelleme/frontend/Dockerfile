FROM node:20-alpine
ARG SURUM=dev
ENV SURUM=${SURUM} NODE_ENV=production
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev
COPY server.js ./
EXPOSE 8080
USER 1000
CMD ["node", "server.js"]
