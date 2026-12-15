// Works on both Linux (Ubuntu lab PC) and Windows Jenkins:
// run() uses `sh` on Linux and `bat` on Windows.
def run(String command) {
    if (isUnix()) {
        sh command
    } else {
        bat command
    }
}

// Uses the Jenkins "NodeJS" plugin tool named node22 when it is configured (no Node install
// needed on the machine). If it is not configured, falls back to the Node on the PATH.
def withNode(Closure body) {
    String nodeHome = null
    try {
        nodeHome = tool(name: 'node22', type: 'nodejs')
    } catch (Exception e) {
        echo 'NodeJS tool "node22" is not configured in Jenkins; using node from PATH.'
    }
    if (nodeHome) {
        String binDir = isUnix() ? "${nodeHome}/bin" : nodeHome
        withEnv(["PATH+NODE=${binDir}"]) {
            body()
        }
    } else {
        body()
    }
}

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
                    // Each image is tagged with the short git commit ID, e.g. 6b332c1.
                    // GIT_COMMIT is set by Jenkins' checkout, so no git program is needed here.
                    env.TAG = env.GIT_COMMIT.take(7)
                    echo "Image tag: ${env.TAG}"
                }
            }
        }

        stage('Backend tests') {
            steps {
                dir('backend') {
                    script {
                        withNode {
                            run('npm ci')
                            run('npm test')
                        }
                    }
                }
            }
        }

        stage('Frontend build') {
            steps {
                dir('frontend') {
                    script {
                        withNode {
                            run('npm ci')
                            run('npm run build')
                        }
                    }
                }
            }
        }

        stage('Build Docker images') {
            steps {
                script {
                    run("docker build -t ${env.DOCKERHUB_USER}/circuitguard-backend:${env.TAG} backend")
                    run("docker build -t ${env.DOCKERHUB_USER}/circuitguard-frontend:${env.TAG} frontend")
                    run("docker build -t ${env.DOCKERHUB_USER}/circuitguard-drc-engine:${env.TAG} backend-fastapi")
                }
            }
        }

        stage('Push to Docker Hub') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub',
                        usernameVariable: 'DH_USER', passwordVariable: 'DH_TOKEN')]) {
                    script {
                        // Single quotes: the shell reads the token, so it never appears in the Groovy code or logs.
                        if (isUnix()) {
                            sh 'echo "$DH_TOKEN" | docker login -u "$DH_USER" --password-stdin'
                        } else {
                            bat 'echo %DH_TOKEN%| docker login -u %DH_USER% --password-stdin'
                        }
                        run("docker push ${env.DOCKERHUB_USER}/circuitguard-backend:${env.TAG}")
                        run("docker push ${env.DOCKERHUB_USER}/circuitguard-frontend:${env.TAG}")
                        run("docker push ${env.DOCKERHUB_USER}/circuitguard-drc-engine:${env.TAG}")
                    }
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
                    script {
                        if (isUnix()) {
                            sh 'bash k8s/deploy.sh "$TAG"'
                        } else {
                            powershell '& ./k8s/deploy.ps1 -Tag $env:TAG'
                        }
                    }
                }
            }
        }
    }

    post {
        always {
            script {
                run('docker logout')
            }
        }
    }
}
