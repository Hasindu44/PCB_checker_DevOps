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
                    // GIT_COMMIT is set by Jenkins' checkout, so this works even with JGit (no git program installed)
                    env.TAG = env.GIT_COMMIT
                        ? env.GIT_COMMIT.take(7)
                        : sh(returnStdout: true, script: 'git rev-parse --short HEAD').trim()
                    echo "Image tag: ${env.TAG}"
                }
            }
        }

        stage('Backend tests') {
            steps {
                dir('backend') {
                    sh 'npm ci'
                    sh 'npm test'
                }
            }
        }

        stage('Frontend build') {
            steps {
                dir('frontend') {
                    sh 'npm ci'
                    sh 'npm run build'
                }
            }
        }

        stage('Build Docker images') {
            steps {
                sh 'docker build -t $DOCKERHUB_USER/circuitguard-backend:$TAG backend'
                sh 'docker build -t $DOCKERHUB_USER/circuitguard-frontend:$TAG frontend'
                sh 'docker build -t $DOCKERHUB_USER/circuitguard-drc-engine:$TAG backend-fastapi'
            }
        }

        stage('Push to Docker Hub') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub',
                        usernameVariable: 'DH_USER', passwordVariable: 'DH_TOKEN')]) {
                    sh 'echo "$DH_TOKEN" | docker login -u "$DH_USER" --password-stdin'
                    sh 'docker push $DOCKERHUB_USER/circuitguard-backend:$TAG'
                    sh 'docker push $DOCKERHUB_USER/circuitguard-frontend:$TAG'
                    sh 'docker push $DOCKERHUB_USER/circuitguard-drc-engine:$TAG'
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
                    sh 'bash k8s/deploy.sh "$TAG"'
                }
            }
        }
    }

    post {
        always {
            sh 'docker logout'
        }
    }
}
