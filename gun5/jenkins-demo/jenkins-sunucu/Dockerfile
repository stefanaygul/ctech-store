# Demo icin Jenkins controller: resmi LTS image + Node 22 + gerekli eklentiler.
# Node, node:22-slim image'indan kopyalanir (ikisi de Debian bookworm, glibc ayni).
FROM node:22-slim AS node

FROM jenkins/jenkins:lts-jdk17
USER root
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && ln -s /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
 && node --version && npm --version
# SonarQube scanner'i (npm paketi) makine capinda kurulu: Jenkinsfile
# "scanner'i kur" demez, "scanner'i calistir" der. GitLab tarafinda ayni is
# job icinde yapiliyor; iki platformun tool yaklasimi farki bu.
RUN npm install -g @sonar/scan && sonar-scanner-npm --version >/dev/null 2>&1 || true
USER jenkins

# Eklentiler: SonarQube Scanner, Pipeline, Git, JUnit, Coverage (JaCoCo'nun
# dil bagimsiz halefi; Node projesinde cobertura okur), JCasC ve Job DSL.
RUN jenkins-plugin-cli --plugins \
      sonar workflow-aggregator git junit coverage configuration-as-code job-dsl

# Kurulum sihirbazi kapali; yapilandirma casc.yaml'dan gelir.
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false"
ENV CASC_JENKINS_CONFIG=/usr/share/jenkins/ref/casc.yaml
COPY casc.yaml /usr/share/jenkins/ref/casc.yaml
