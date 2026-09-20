// Adim 2 - Demo 7: SonarQube analizi eklendi.
// Bu dosya adimin sonundaki Jenkinsfile'in tam halidir.

pipeline {
  // Node bu controller'in image'inda kurulu; ayri agent yok.
  // GitLab'daki "image: node:20-alpine" satirinin karsiligi burada
  // "agent { docker { image 'node:20-alpine' } }" olurdu.
  agent any

  stages {
    stage('build') {
      steps {
        sh 'npm ci --prefer-offline --no-audit --no-fund'
      }
    }

    stage('test') {
      steps {
        sh 'npm test'
      }
      post {
        // Testler kirmizi olsa da rapor yayinlansin; asil ihtiyac o an.
        // GitLab'daki "artifacts: when: always / reports: junit" karsiligi.
        always {
          junit 'raporlar/unit.xml'
          recordCoverage tools: [[parser: 'COBERTURA', pattern: 'coverage/cobertura-coverage.xml']]
        }
      }
    }

    stage('analiz') {
      steps {
        // 'SonarQube' adi Jenkins global yapilandirmasindaki sunucu tanimi.
        // URL ve token oradan ortam degiskeni olarak gelir; buraya yazilmaz.
        // GitLab'da ayni is instance CI degiskenleriyle yapiliyor.
        withSonarQubeEnv('SonarQube') {
          sh 'sonar-scanner-npm'
        }
      }
    }
  }
}
