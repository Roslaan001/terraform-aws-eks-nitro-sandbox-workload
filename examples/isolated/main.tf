terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.35"
    }
  }
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "cluster_name" {
  type = string
}

variable "namespace" {
  type    = string
  default = "nitro-sandboxes"
}

variable "workload_name" {
  description = "Unique workload name for this example."
  type        = string
  default     = "example-worker"
}

provider "aws" {
  region = var.aws_region
}

data "aws_eks_cluster" "this" {
  name = var.cluster_name
}

provider "kubernetes" {
  host                   = data.aws_eks_cluster.this.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", var.cluster_name, "--region", var.aws_region]
  }
}

module "sandbox_workload" {
  source = "../../modules/workload"

  cluster_name  = var.cluster_name
  namespace     = var.namespace
  sandbox_modes = ["isolated", "confidential"]
  name          = var.workload_name
  mode          = "isolated"

  image         = "public.ecr.aws/nginx/nginx-unprivileged:alpine"
  replicas      = 1
  port          = 8080
  allow_ingress = true
  run_as_user   = 101
}

output "workload_role_arn" {
  value = module.sandbox_workload.role_arn
}

output "service_account" {
  value = module.sandbox_workload.service_account
}
