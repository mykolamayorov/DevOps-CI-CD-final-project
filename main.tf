terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = "eu-north-1"
}

module "vpc" {
  source             = "./modules/vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = ["eu-north-1a", "eu-north-1b", "eu-north-1c"]
  vpc_name           = "final-project-vpc"
}

module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = "final-project-ecr"
  scan_on_push = true
}

module "eks" {
  source              = "./modules/eks"
  cluster_name        = "final-project-eks"
  cluster_version     = "1.36"
  subnet_ids          = module.vpc.private_subnet_ids
  node_instance_types = ["m7i-flex.large"]
  node_desired_size   = 2
  node_min_size       = 2
  node_max_size       = 3
}

module "jenkins" {
  cluster_name  = module.eks.cluster_name
  source        = "./modules/jenkins"
  chart_version = "5.15.9"

  depends_on = [module.eks]
}

module "argo_cd" {
  source                 = "./modules/argo_cd"
  chart_version          = "10.20.9"
  gitops_repo_url        = "https://github.com/mykolamayorov/DevOps-CI-CD-final-project.git"
  gitops_target_revision = "final-project"

  depends_on = [module.eks]
}

module "rds" {
  source = "./modules/rds"

  name           = "final-project-db"
  use_aurora     = false
  engine         = "postgres"
  engine_version = "16.16"
  instance_class = "db.t3.micro"

  db_name  = "appdb"
  username = "dbadmin"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_cidr_blocks = [
    "10.0.4.0/24",
    "10.0.5.0/24",
    "10.0.6.0/24"
  ]

  backup_retention_period = 0

  tags = {
    Project = "DevOps-CI-CD-final-project"
  }
}

module "monitoring" {
  source = "./modules/monitoring"

  chart_version = "96.9.5"

  depends_on = [module.eks]
}
