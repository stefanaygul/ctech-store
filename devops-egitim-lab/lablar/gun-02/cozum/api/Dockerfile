# Gun 2 sonu (Gun 2 Modul 4 cikisi).
# Tek asamali ama iyilestirilmis: uretim bagimliliklari, root olmayan kullanici,
# onbellek dostu katman sirasi. Gun 3'te multi-stage haline getirilecek.
FROM node:20.11-bullseye

WORKDIR /app

# Once bagimlilik tanimlari: kaynak kod degisince npm katmani yeniden calismasin.
COPY package.json package-lock.json ./

RUN npm ci --omit=dev

COPY src ./src

# Uygulamayi root ile calistirmayin.
RUN groupadd -r app && useradd -r -g app app && chown -R app:app /app
USER app

EXPOSE 3000

CMD ["node", "src/index.js"]
