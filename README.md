
# DevOps CI/CD Infrastructure on AWS

## Overview

This project implements a modular DevOps infrastructure on Amazon Web Services using Terraform.

It integrates Kubernetes orchestration, continuous integration and delivery, container image management, PostgreSQL database services, infrastructure monitoring, and application autoscaling.

The infrastructure supports a containerized Django application deployed to Amazon EKS.

## Architecture

The solution consists of the following components:

- **Amazon VPC:** Network isolation with public and private subnets.
- **Amazon EKS:** Managed Kubernetes cluster for containerized workloads.
- **Amazon RDS:** PostgreSQL database hosted in private subnets.
- **Amazon ECR:** Container registry for Django application images.
- **Jenkins:** Continuous integration and Docker image automation.
- **Kaniko:** Container image builds inside Kubernetes.
- **Argo CD:** GitOps-based application deployment.
- **Prometheus:** Kubernetes metrics collection.
- **Grafana:** Infrastructure monitoring dashboards.
- **Kubernetes HPA:** Automatic application scaling based on CPU utilization.

### Infrastructure Networking

The AWS infrastructure uses:

- Region: `eu-north-1`
- VPC CIDR: `10.0.0.0/16`
- Three public subnets
- Three private subnets
- Internet Gateway
- NAT Gateway
- Security Groups for network access control

EKS worker nodes and RDS resources are deployed within private subnets.

## Technology Stack

| Component | Technology |
|---|---|
| Infrastructure as Code | Terraform |
| Cloud Platform | AWS |
| Container Orchestration | Kubernetes / Amazon EKS |
| Container Registry | Amazon ECR |
| Database | Amazon RDS PostgreSQL |
| CI | Jenkins |
| Container Builds | Kaniko |
| CD | Argo CD |
| Package Management | Helm |
| Monitoring | Prometheus |
| Visualization | Grafana |
| Application | Django |
| Containerization | Docker |
| Autoscaling | Kubernetes HPA |

## Project Structure

    .
    ├── main.tf
    ├── backend.tf
    ├── providers.tf
    ├── variables.tf
    ├── outputs.tf
    ├── bootstrap/
    ├── modules/
    │   ├── s3-backend/
    │   ├── vpc/
    │   ├── ecr/
    │   ├── eks/
    │   ├── rds/
    │   ├── jenkins/
    │   ├── argo_cd/
    │   └── monitoring/
    ├── charts/
    │   └── django-app/
    │       ├── Chart.yaml
    │       ├── values.yaml
    │       └── templates/
    ├── Django/
    │   ├── app/
    │   ├── config/
    │   ├── Dockerfile
    │   ├── Jenkinsfile
    │   ├── docker-compose.yaml
    │   ├── manage.py
    │   └── requirements.txt
    └── scripts/
        └── create-django-secret.sh

## Terraform Infrastructure

The infrastructure is organized into reusable Terraform modules.

### VPC

Creates the networking environment, including subnets, routing tables, Internet Gateway, NAT Gateway, and related networking resources.

### EKS

Creates the Kubernetes cluster and managed worker node group.

Cluster configuration:

- Name: `final-project-eks`
- Kubernetes version: `1.36`
- Instance type: `m7i-flex.large`
- Desired nodes: 2
- Minimum nodes: 2
- Maximum nodes: 3

### RDS

Creates an encrypted PostgreSQL database.

Configuration:

- PostgreSQL version: `16.16`
- Instance type: `db.t3.micro`
- Database name: `appdb`
- Private network access
- AWS-managed database credentials

### ECR

Creates the container repository:

`final-project-ecr`

Container images are built by Jenkins and pushed to ECR.

### Terraform Backend

Terraform state is stored in an encrypted Amazon S3 bucket with versioning enabled.

DynamoDB provides state locking.

The backend infrastructure is managed separately through the `bootstrap/` configuration.

## CI/CD Pipeline

The CI/CD workflow integrates Jenkins, Kaniko, Amazon ECR, GitHub, and Argo CD.

### Continuous Integration

1. Jenkins checks out the `final-project` branch.
2. Kaniko builds the Django Docker image.
3. The image is tagged with the Jenkins build number.
4. Jenkins pushes the image to Amazon ECR.
5. Jenkins updates the image tag in the Django Helm chart.

### Continuous Delivery

Argo CD monitors the Git repository and manages application deployment to Amazon EKS.

Application configuration:

- Repository: `DevOps-CI-CD-final-project`
- Branch: `final-project`
- Helm chart: `charts/django-app`
- Kubernetes namespace: `default`

Jenkins automatically updates the Docker image tag in GitHub. Argo CD detects the Git changes, while application synchronization is performed manually through the Argo CD interface.

## Django Application

The Django application is containerized using Docker and served by Gunicorn.

Application configuration:

- Container port: `8000`
- Database: PostgreSQL
- Deployment: Kubernetes Deployment
- Service: Kubernetes Service
- Configuration: ConfigMap and Kubernetes Secret

Database credentials are managed through AWS Secrets Manager.

A deployment helper script provisions the Kubernetes Secret required by Django.

Sensitive credentials are excluded from Git.

## Monitoring

The monitoring stack uses `kube-prometheus-stack`.

### Prometheus

Collects metrics from Kubernetes infrastructure and workloads.

### Grafana

Provides dashboards for monitoring:

- Kubernetes nodes
- Pods and workloads
- CPU utilization
- Memory utilization
- Cluster resource usage

## Autoscaling

The Django application uses Kubernetes Horizontal Pod Autoscaler.

Configuration:

- Minimum replicas: 2
- Maximum replicas: 6
- CPU utilization target: 70%

The EKS managed node group also supports node scaling.

## Deployment

### Prerequisites

- Terraform >= 1.10
- AWS CLI
- kubectl
- Helm
- Docker
- Git
- AWS credentials with appropriate permissions

### Initialize Terraform Backend

    terraform -chdir=bootstrap init
    terraform -chdir=bootstrap plan
    terraform -chdir=bootstrap apply

### Deploy Infrastructure

    terraform init
    terraform validate
    terraform plan
    terraform apply

### Configure Kubernetes Access

    aws eks update-kubeconfig --region eu-north-1 --name final-project-eks

### Configure Django Credentials

After EKS and RDS are available:

    ./scripts/create-django-secret.sh

### Jenkins Access

    kubectl port-forward svc/jenkins 8080:8080 -n jenkins

URL: http://localhost:8080

### Argo CD Access

    kubectl port-forward svc/argocd-server 8081:443 -n argocd

URL: https://localhost:8081

### Grafana Access

    kubectl port-forward svc/grafana 3000:80 -n monitoring

URL: http://localhost:3000

## Infrastructure Cleanup

AWS infrastructure resources may incur charges while running.

To remove the main infrastructure:

    terraform destroy

The Terraform backend is managed separately through `bootstrap/`.

First, confirm that the main infrastructure has been destroyed successfully. Then remove all object versions and delete markers from the backend S3 bucket. Only after the bucket is empty should the backend resources be destroyed:

    terraform -chdir=bootstrap destroy

