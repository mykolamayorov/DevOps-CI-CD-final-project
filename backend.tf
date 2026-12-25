terraform {
  backend "s3" {
    bucket         = "devops-cicd-final-project-terraform-state-322405785915"
    key            = "final-project/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "final-project-terraform-locks"
    encrypt        = true
  }
}
