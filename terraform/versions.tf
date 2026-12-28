terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # Configuração parcial: bucket/key/region vêm do arquivo backend.hcl
  # (gerado por scripts/01-bootstrap-backend.sh)
  backend "s3" {}
}
