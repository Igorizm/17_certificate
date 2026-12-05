pipeline {
    agent any

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Terraform') {
            steps {
                dir('terraform') {
                    sh 'terraform init'
                    sh 'terraform apply -auto-approve'
                }
            }
        }

        stage('Ansible') {
            steps {
                dir('ansible') {
                    sh 'sleep 20'
                    sh 'ansible-playbook -i hosts.ini playbook.yml'
                }
            }
        }
    }

    post {
        success {
            dir('terraform') {
                echo 'Deploy complete. Stage URL:'
                sh 'terraform output stage_url'
            }
        }
    }
}
