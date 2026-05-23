# 🍽️ Zomato Clone - DevSecOps CI/CD Pipeline Project

## 📌 Project Overview

This project demonstrates the implementation of an **End-to-End DevSecOps CI/CD Pipeline** for a React-based **Zomato Clone Application** using modern DevOps and Security tools.

The complete workflow automates:

- Source Code Integration
- Continuous Integration & Continuous Delivery (CI/CD)
- Static Code Analysis
- Dependency Vulnerability Scanning
- Filesystem & Container Security Scanning
- Docker Image Build & Push
- Automated Container Deployment

The project was implemented on an AWS EC2 Ubuntu server using Jenkins as the automation server.

---

# 🚀 Tech Stack & Tools Used

| Tool | Purpose |
|------|----------|
| GitHub | Source Code Management |
| Jenkins | CI/CD Automation |
| Docker | Containerization |
| SonarQube | Static Code Analysis |
| OWASP Dependency Check | Dependency Vulnerability Scanning |
| Trivy | Filesystem & Docker Image Scanning |
| NodeJS | Frontend Build Environment |
| AWS EC2 | Cloud Infrastructure |
| Ubuntu 22.04 | Operating System |

---

# 🏗️ Project Architecture

```text
Developer
   ↓
GitHub Repository
   ↓
Jenkins Pipeline
   ↓
Code Checkout
   ↓
SonarQube Analysis
   ↓
Quality Gate Validation
   ↓
OWASP Dependency Scan
   ↓
Trivy Filesystem Scan
   ↓
Docker Build
   ↓
Docker Image Scan
   ↓
DockerHub Push
   ↓
Container Deployment
```

---

# ☁️ AWS EC2 Setup

## Step 1 — Launch EC2 Instance

Created an Ubuntu 22.04 EC2 instance with required inbound rules.

### Open Ports

| Port | Purpose |
|------|----------|
| 22 | SSH |
| 8080 | Jenkins |
| 9000 | SonarQube |
| 3000 | React Application |

---

# ⚙️ Jenkins Installation

## Install Java & Jenkins

```bash
sudo apt update -y

wget -O - https://packages.adoptium.net/artifactory/api/gpg/key/public | tee /etc/apt/keyrings/adoptium.asc

echo "deb [signed-by=/etc/apt/keyrings/adoptium.asc] \
https://packages.adoptium.net/artifactory/deb \
$(awk -F= '/^VERSION_CODENAME/{print$2}' /etc/os-release) main" \
| tee /etc/apt/sources.list.d/adoptium.list

sudo apt update -y
sudo apt install temurin-17-jdk -y

curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key \
| sudo tee /usr/share/keyrings/jenkins-keyring.asc > /dev/null

echo deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] \
https://pkg.jenkins.io/debian-stable binary/ \
| sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null

sudo apt-get update -y
sudo apt-get install jenkins -y

sudo systemctl enable jenkins
sudo systemctl start jenkins
```

---

# 🐳 Docker Installation

```bash
sudo apt-get update
sudo apt-get install docker.io -y

sudo usermod -aG docker ubuntu
newgrp docker

sudo chmod 777 /var/run/docker.sock
```

---

# 🔍 SonarQube Setup

## Run SonarQube Container

```bash
docker run -d --name sonar -p 9000:9000 sonarqube:lts-community
```

Access:

```text
http://<EC2-PUBLIC-IP>:9000
```

Default Credentials:

```text
Username: admin
Password: admin
```

---

# 🛡️ Trivy Installation

```bash
sudo apt-get install wget apt-transport-https gnupg lsb-release -y

wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key \
| gpg --dearmor | sudo tee /usr/share/keyrings/trivy.gpg > /dev/null

echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] \
https://aquasecurity.github.io/trivy-repo/deb \
$(lsb_release -sc) main" \
| sudo tee -a /etc/apt/sources.list.d/trivy.list

sudo apt-get update
sudo apt-get install trivy -y
```

---

# 🔌 Jenkins Plugin Installation

Installed the following plugins:

- Eclipse Temurin Installer
- SonarQube Scanner
- NodeJS Plugin
- OWASP Dependency Check
- Docker
- Docker Pipeline
- Docker Commons

---

# 🧰 Global Tool Configuration

Configured:

- JDK 17
- NodeJS 16
- SonarQube Scanner
- Dependency Check Tool
- Docker

---

# 🔐 SonarQube Integration with Jenkins

## Steps Performed

1. Generated SonarQube Token
2. Added Secret Text Credential in Jenkins
3. Configured SonarQube Server
4. Added Webhook

Webhook URL:

```text
http://<JENKINS-IP>:8080/sonarqube-webhook/
```

---

# 📜 Jenkins Declarative Pipeline

```groovy
pipeline {
    agent any

    tools {
        jdk 'jdk17'
        nodejs 'node16'
    }

    environment {
        SCANNER_HOME = tool 'sonar-scanner'
    }

    stages {

        stage('Clean Workspace') {
            steps {
                cleanWs()
            }
        }

        stage('Checkout Code') {
            steps {
                git branch: 'main',
                url: 'https://github.com/YOUR_USERNAME/Zomato-App.git'
            }
        }

        stage('SonarQube Analysis') {
            steps {
                withSonarQubeEnv('sonar-server') {
                    sh '''
                    $SCANNER_HOME/bin/sonar-scanner \
                    -Dsonar.projectName=zomato \
                    -Dsonar.projectKey=zomato
                    '''
                }
            }
        }

        stage('Quality Gate') {
            steps {
                waitForQualityGate abortPipeline: false,
                credentialsId: 'Sonar-token'
            }
        }

        stage('Install Dependencies') {
            steps {
                sh 'npm install'
            }
        }

        stage('OWASP Dependency Check') {
            steps {
                dependencyCheck additionalArguments:
                '--scan ./ --disableYarnAudit --disableNodeAudit',
                odcInstallation: 'DP-Check'

                dependencyCheckPublisher pattern:
                '**/dependency-check-report.xml'
            }
        }

        stage('Trivy Filesystem Scan') {
            steps {
                sh 'trivy fs . > trivyfs.txt'
            }
        }

        stage('Docker Build') {
            steps {
                sh 'docker build -t zomato .'
            }
        }

        stage('Docker Image Scan') {
            steps {
                sh 'trivy image zomato > trivy.txt'
            }
        }

        stage('Docker Tag & Push') {
            steps {
                script {
                    withDockerRegistry(credentialsId: 'docker') {

                        sh 'docker tag zomato YOUR_DOCKERHUB_USERNAME/zomato:latest'

                        sh 'docker push YOUR_DOCKERHUB_USERNAME/zomato:latest'
                    }
                }
            }
        }

        stage('Deploy Container') {
            steps {
                sh '''
                docker run -d \
                --name zomato \
                -p 3000:3000 \
                YOUR_DOCKERHUB_USERNAME/zomato:latest
                '''
            }
        }
    }
}
```

---

# 🔒 Security Implementations

## ✅ SonarQube

- Static code analysis
- Code smell detection
- Maintainability checks
- Vulnerability identification

---

## ✅ OWASP Dependency Check

- Scanned third-party dependencies
- Detected CVEs
- Generated vulnerability reports

---

## ✅ Trivy

Performed:

- Filesystem scanning
- Docker image vulnerability scanning

---

# 🐳 Dockerization

## Docker Build

```bash
docker build -t zomato .
```

## Docker Push

```bash
docker push <dockerhub-username>/zomato:latest
```

---

# 🚀 Deployment

Application deployed using Docker container:

```bash
docker run -d --name zomato -p 3000:3000 <dockerhub-username>/zomato:latest
```

Application Access:

```text
http://<EC2-PUBLIC-IP>:3000
```

---

# 📊 CI/CD Pipeline Outcome

Successfully implemented:

- Automated CI/CD workflow
- DevSecOps integration
- Secure Dockerized deployment
- Automated vulnerability scanning
- Continuous quality validation

---

# ⚠️ Challenges Faced & Debugging

## 1. Docker Permission Denied

### Issue

```text
permission denied while trying to connect to docker daemon
```

### Fix

```bash
sudo usermod -aG docker jenkins
sudo chmod 777 /var/run/docker.sock
sudo systemctl restart jenkins
```

---

## 2. GitHub 403 Permission Error

### Issue

```text
403 Permission denied
```

### Cause

Attempted pushing to another user's repository.

### Fix

- Forked repository
- Changed remote URL
- Used GitHub PAT Token

---

## 3. npm install Killed

### Issue

```text
Killed
```

### Cause

Low EC2 RAM / Out Of Memory.

### Debugging

```bash
free -h
```

### Fix

Added swap memory:

```bash
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
```

---

## 4. Jenkins Node Offline

### Debugging

```bash
sudo systemctl status jenkins
```

### Fix

```bash
sudo systemctl restart jenkins
```

---

## 5. Non-Fast-Forward Git Push Error

### Fix

```bash
git push -f origin main
```

---

# 📈 Project Benefits

- Automated Software Delivery
- Faster Deployment
- Improved Security
- Reduced Manual Effort
- Continuous Monitoring
- Scalable Deployment Process

---

# 📌 Future Enhancements

- Kubernetes Deployment
- Helm Integration
- GitHub Webhooks
- ArgoCD GitOps
- Terraform Infrastructure Automation
- Monitoring with Prometheus & Grafana

---

# 👨‍💻 Author

## Milind Nagne

DevOps & Cloud Enthusiast

---

# ⭐ Conclusion

This project demonstrates a complete DevSecOps implementation using Jenkins, Docker, SonarQube, OWASP, and Trivy by automating secure application delivery from code commit to production deployment.
