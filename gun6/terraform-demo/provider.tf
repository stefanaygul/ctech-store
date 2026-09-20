terraform {
  required_version = ">= 1.9.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.70"
    }
  }
}

provider "aws" {

  region = "us-east-2"
  # Kimlik: AWS CLI'daki profil (SSO). Dersten once "aws sso login".
  profile = var.profile
  # Her kaynaga otomatik eklenen etiketler; silerken "bu benim mi" diye
  # bakmak icin. Environment etiketi dinamik envanterin filtresi.
  default_tags {
    tags = {
      Environment = var.environment
      YonetilenBy = "terraform"
    }
  }
}
