// vim:ft=jenkins.groovy

pipeline {
    agent any

    tools {
        nodejs '26.2'
    }

    environment {
        DOCKER_REGISTRY = 'docker.io'
        DOCKER_REPOSITORY = 'kevinnitrog'
        IMAGE_NAME = 'hello-world-express'
        IMAGE_TAG = "${BUILD_NUMBER}"
    }

    stages {
        stage('Checkout') {
            steps {
                echo 'Checking out code...'
                git url: 'https://github.com/kevinNitroG/hello-devops.git', branch: 'main'
            }
        }

        stage('Install Dependencies') {
            steps {
                nodejs(nodeJSInstallationName: '26.2') {
                    echo 'Installing npm dependencies...'
                    dir('jenkins-start/expressjs') {
                        sh 'npm install'
                    }
                }
            }
        }

        stage('Build') {
            steps {
                nodejs(nodeJSInstallationName: '26.2') {
                    echo 'Building the project...'
                    dir('jenkins-start/expressjs') {
                        sh 'npm run build || echo "No build script defined"'
                    }
                }
            }
        }

        stage('Test') {
            steps {
                nodejs(nodeJSInstallationName: '26.2') {
                    echo 'Running tests...'
                    dir('jenkins-start/expressjs') {
                        sh 'npm test || echo "No test script defined"'
                    }
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                echo 'Building Docker image...'
                dir('jenkins-start/expressjs') {
                    script {
                        def customImage = docker.build("${DOCKER_REPOSITORY}/${IMAGE_NAME}:${IMAGE_TAG}")
                        customImage.tag('latest')
                    }
                }
            }
        }

        stage('Push Docker Image') {
            when {
                expression { false }
            }
            steps {
                echo 'Pushing Docker image to registry...'
                script {
                    docker.withRegistry("https://${DOCKER_REGISTRY}") {
                        docker.image("${DOCKER_REPOSITORY}/${IMAGE_NAME}:${IMAGE_TAG}").push()
                        docker.image("${DOCKER_REPOSITORY}/${IMAGE_NAME}:latest").push()
                    }
                }
            }
        }
    }

    post {
        always {
            echo 'Pipeline finished.'
            cleanWs()
        }
        success {
            echo "Build successful! Docker image: ${DOCKER_REPOSITORY}/${IMAGE_NAME}:${IMAGE_TAG}"
        }
        failure {
            echo 'Build failed!'
        }
    }
}
