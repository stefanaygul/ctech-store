// Adim 3 - Demo 7: quality gate beklemesi eklendi, tam hal.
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

    stage('gate') {
      steps {
        // SonarQube sonucu bir webhook ile geri bildirir; Jenkins onu bekler.
        // timeout olmadan webhook gelmezse build sonsuza kadar asili kalir.
        // abortPipeline: true kirmizi gate'te build'i FAILURE ile bitirir;
        // false olsaydi sonuc loga yazilir, build yesil kalirdi (senaryo-1).
        timeout(time: 5, unit: 'MINUTES') {
          waitForQualityGate abortPipeline: true
        }
      }
    }
  }
}
