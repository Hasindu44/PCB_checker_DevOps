pipeline {
    agent any

    stages {
        stage('Backend tests') {
            steps {
                dir('backend') {
                    bat 'npm ci'
                    bat 'npm test'
                }
            }
        }

        stage('Frontend build') {
            steps {
                dir('frontend') {
                    bat 'npm ci'
                    bat 'npm run build'
                }
            }
        }

        stage('Build and deploy') {
            steps {
                withCredentials([
                    string(credentialsId: 'circuitguard-db-password', variable: 'POSTGRES_PASSWORD'),
                    string(credentialsId: 'circuitguard-jwt-secret', variable: 'JWT_SECRET')
                ]) {
                    bat 'docker compose up -d --build'
                }
            }
        }
    }
}