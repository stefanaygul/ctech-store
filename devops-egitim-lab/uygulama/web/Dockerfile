FROM nginx:1.27-alpine

# nginx imaji /etc/nginx/templates altindaki .template dosyalarinda
# ortam degiskenlerini acilista genisletir.
COPY nginx.conf /etc/nginx/templates/default.conf.template
COPY index.html style.css app.js /usr/share/nginx/html/

ENV API_UPSTREAM=api:3000

EXPOSE 8080
