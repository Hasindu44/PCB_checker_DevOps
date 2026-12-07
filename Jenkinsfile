pipeline {
    agent any

    options {
        disableConcurrentBuilds()
    }

    environment {
        DOCKERHUB_USER = 'hasindu44'
    }

    stages {
        stage('Set image tag') {
            steps {
                script {
                    // Each image is tagged with the short git commit ID, e.g. 6b332c1
                    env.TAG = bat(returnStdout: true, script: '@git rev-parse --short HEAD').trim()
                    echo "Image tag: ${env.TAG}"
                }
            }
        }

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

        stage('Build Docker images') {
            steps {
                bat 'docker build -t %DOCKERHUB_USER%/circuitguard-backend:%TAG% backend'
                bat 'docker build -t %DOCKERHUB_USER%/circuitguard-frontend:%TAG% frontend'
                bat 'docker build -t %DOCKERHUB_USER%/circuitguard-drc-engine:%TAG% backend-fastapi'
            }
        }

        stage('Push to Docker Hub') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub',
                        usernameVariable: 'DH_USER', passwordVariable: 'DH_TOKEN')]) {
                    bat 'echo %DH_TOKEN%| docker login -u %DH_USER% --password-stdin'
                    bat 'docker push %DOCKERHUB_USER%/circuitguard-backend:%TAG%'
                    bat 'docker push %DOCKERHUB_USER%/circuitguard-frontend:%TAG%'
                    bat 'docker push %DOCKERHUB_USER%/circuitguard-drc-engine:%TAG%'
                }
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                withCredentials([
                    file(credentialsId: 'kubeconfig', variable: 'KUBECONFIG'),
                    string(credentialsId: 'circuitguard-db-password', variable: 'POSTGRES_PASSWORD'),
                    string(credentialsId: 'circuitguard-jwt-secret', variable: 'JWT_SECRET')
                ]) {
                    powershell '& ./k8s/deploy.ps1 -Tag $env:TAG'
                }
            }
        }
    }

    post {
        always {
            bat 'docker logout'
        }
    }
}
