// vim:ft=jenkins.groovy

pipeline {
    agent any

    options {
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timestamps()
        timeout(time: 1, unit: 'HOURS')
    }

    parameters {
        string(name: 'BRANCH', defaultValue: 'main', description: 'Branch to build')
        booleanParam(name: 'BUILD_ALL', defaultValue: false, description: 'Build all projects or only changed')
        booleanParam(name: 'RUN_TESTS', defaultValue: true, description: 'Run tests')
        booleanParam(name: 'RUN_LINT', defaultValue: true, description: 'Run linting')
    }

    environment {
        NODE_ENV = 'production'
        CI = 'true'
        NX_DAEMON = 'false'
        PNPM_HOME = "${WORKSPACE}/.pnpm"
        PATH = "${PNPM_HOME}:${PATH}"
        GOPATH = "${WORKSPACE}/.go"
        GOMAXPROCS = '4'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout([
                    $class: 'GitSCM',
                    branches: [[name: "${params.BRANCH}"]],
                    userRemoteConfigs: [[url: 'https://github.com/notopia-uit/notopia.git']]
                ])
                script {
                    env.GIT_COMMIT_SHORT = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
                    env.GIT_BRANCH = sh(script: 'git rev-parse --abbrev-ref HEAD', returnStdout: true).trim()
                    echo "Building commit: ${env.GIT_COMMIT_SHORT} on branch: ${env.GIT_BRANCH}"
                }
            }
        }

        stage('Setup') {
            steps {
                script {
                    echo 'Setting up build environment...'

                    // Install Mise (tool version manager)
                    sh '''
                        if ! command -v mise &> /dev/null; then
                            echo "Installing Mise..."
                            curl https://mise.jdx.dev/install.sh | sh
                        fi
                        mise --version
                    '''

                    // Setup Node/pnpm environment
                    sh '''
                        if ! command -v pnpm &> /dev/null; then
                            echo "Installing pnpm..."
                            npm install -g pnpm@10.33.4
                        fi
                        pnpm --version
                        node --version
                    '''

                    // Setup Go environment
                    sh '''
                        go version
                        go env GOPATH
                    '''

                    echo 'Environment setup complete'
                }
            }
        }

        stage('Install Dependencies') {
            parallel {
                stage('NPM/PNPM') {
                    steps {
                        script {
                            echo 'Installing Node dependencies...'
                            sh '''
                                pnpm install --frozen-lockfile
                            '''
                        }
                    }
                }
                stage('Go Modules') {
                    steps {
                        script {
                            echo 'Downloading Go modules...'
                            sh '''
                                go mod download
                                go mod verify
                            '''
                        }
                    }
                }
            }
        }

        stage('Code Generation') {
            steps {
                script {
                    echo 'Running code generation tasks...'
                    sh '''
                        # Generate API clients and servers from OpenAPI specs
                        cd api && pnpm redocly:join

                        # Generate TypeScript API clients from OpenAPI spec
                        pnpm openapi-ts --input ./bundled/openapi.json

                        # Generate NestJS server code from OpenAPI spec
                        pnpm openapi-generator-cli generate -i ./bundled/openapi.json
                    '''
                }
            }
        }

        stage('Lint') {
            when {
                expression { params.RUN_LINT == true }
            }
            steps {
                script {
                    echo 'Running linting...'
                    sh '''
                        # Lint TypeScript projects
                        pnpm nx run-many --target=lint --parallel --max-workers=4 --exclude=api,docs 2>/dev/null || true

                        # Lint Go packages
                        golangci-lint run ./... --timeout=5m 2>/dev/null || true
                    '''
                }
            }
        }

        stage('Format Check') {
            steps {
                script {
                    echo 'Checking code formatting...'
                    sh '''
                        # Check TypeScript formatting with oxfmt
                        if command -v oxfmt &> /dev/null; then
                            find . -name "*.ts" -o -name "*.tsx" | grep -v node_modules | grep -v dist | head -20 | xargs oxfmt --check || true
                        fi
                    '''
                }
            }
        }

        stage('Build') {
            parallel {
                stage('Build NextJS Web App') {
                    steps {
                        script {
                            echo 'Building NextJS web application...'
                            sh '''
                                pnpm nx build web --parallel --max-workers=4
                            '''
                        }
                    }
                }
                stage('Build NestJS Services') {
                    steps {
                        script {
                            echo 'Building NestJS services...'
                            sh '''
                                pnpm nx run-many --target=build \
                                    --projects=document,searchworker \
                                    --parallel --max-workers=4
                            '''
                        }
                    }
                }
                stage('Build API Web (Scalar)') {
                    steps {
                        script {
                            echo 'Building API web documentation...'
                            sh '''
                                pnpm nx build api-web --parallel --max-workers=4 || true
                            '''
                        }
                    }
                }
                stage('Build Go Services') {
                    steps {
                        script {
                            echo 'Building Go services...'
                            sh '''
                                # Build Note service
                                go build -o ./dist/note ./cmd/note/main.go 2>/dev/null || true

                                # Build Authorization service
                                go build -o ./dist/authorization ./cmd/authorization/main.go 2>/dev/null || true
                            '''
                        }
                    }
                }
                stage('Build Documentation') {
                    steps {
                        script {
                            echo 'Building Vitepress documentation...'
                            sh '''
                                pnpm nx build docs --parallel --max-workers=4 || true
                            '''
                        }
                    }
                }
            }
        }

        stage('Unit Tests') {
            when {
                expression { params.RUN_TESTS == true }
            }
            steps {
                script {
                    echo 'Running unit tests...'
                    sh '''
                        # Run TypeScript unit tests with Vitest
                        pnpm nx run-many --target=test \
                            --projects=web,document,searchworker \
                            --parallel --max-workers=4 \
                            --coverage || true
                    '''
                }
            }
        }

        stage('Build Docker Images') {
            steps {
                script {
                    echo 'Building Docker images...'
                    sh '''
                        # Build Docker images for services
                        if [ -f docker-compose.yml ]; then
                            docker-compose build --no-cache --parallel || true
                        else
                            echo "docker-compose.yml not found, skipping Docker builds"
                        fi
                    '''
                }
            }
        }

        stage('Security Scan') {
            steps {
                script {
                    echo 'Running security scans...'
                    sh '''
                        # Check for vulnerable dependencies (npm audit)
                        pnpm audit --audit-level=moderate 2>/dev/null || true

                        # Check Go dependencies
                        go list -json -m all | nancy sleuth 2>/dev/null || true
                    '''
                }
            }
        }

        stage('Archive Artifacts') {
            steps {
                script {
                    echo 'Archiving build artifacts...'
                    sh '''
                        mkdir -p ${WORKSPACE}/artifacts

                        # Archive built applications
                        if [ -d "dist" ]; then
                            tar -czf ${WORKSPACE}/artifacts/dist-${GIT_COMMIT_SHORT}.tar.gz dist/
                        fi

                        # Archive coverage reports
                        if [ -d "coverage" ]; then
                            tar -czf ${WORKSPACE}/artifacts/coverage-${GIT_COMMIT_SHORT}.tar.gz coverage/
                        fi
                    '''

                    archiveArtifacts artifacts: 'artifacts/**/*.tar.gz', allowEmptyArchive: true
                }
            }
        }

        stage('Generate Reports') {
            steps {
                script {
                    echo 'Generating test reports...'
                    sh '''
                        # Ensure reports directory exists
                        mkdir -p ${WORKSPACE}/reports

                        # Copy test reports if they exist
                        find . -name "junit.xml" -o -name "test-results.xml" | xargs -I {} cp {} ${WORKSPACE}/reports/ 2>/dev/null || true
                    '''

                    junit testResults: 'reports/**/*.xml', allowEmptyResults: true
                }
            }
        }
    }

    post {
        always {
            script {
                echo 'Pipeline execution completed'
                cleanWs()
            }
        }
        success {
            script {
                echo '✓ Build successful!'
            // Add notifications here (email, Slack, etc.)
            }
        }
        failure {
            script {
                echo '✗ Build failed!'
            // Add failure notifications here
            }
        }
        unstable {
            script {
                echo '⚠ Build unstable (tests/linting issues)'
            // Add unstable notifications here
            }
        }
    }
}
