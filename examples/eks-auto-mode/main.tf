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

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  description = "AWS region for the example."
  type        = string
  default     = "eu-west-2"
}

variable "cluster_name" {
  description = "Unique EKS cluster name."
  type        = string
  default     = "nitro-sandbox-eks-demo"
}

variable "namespace" {
  description = "Namespace for the sample workload."
  type        = string
  default     = "nitro-sandboxes"
}

variable "workload_name" {
  description = "Name for the sample deployment and identity."
  type        = string
  default     = "example-worker"
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "Public IPv4 CIDRs allowed to access the Kubernetes API. Set your address with /32."
  type        = list(string)
}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 2)
}

resource "aws_vpc" "this" {
  cidr_block           = "10.30.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = { Name = "${var.cluster_name}-vpc" }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = "${var.cluster_name}-igw" }
}

resource "aws_subnet" "public" {
  for_each = { for index, az in local.azs : az => index }

  vpc_id                  = aws_vpc.this.id
  cidr_block              = cidrsubnet(aws_vpc.this.cidr_block, 8, each.value)
  availability_zone       = each.key
  map_public_ip_on_launch = true
  tags                    = { Name = "${var.cluster_name}-public-${each.key}" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = { Name = "${var.cluster_name}-nat" }
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = values(aws_subnet.public)[0].id
  depends_on    = [aws_internet_gateway.this]
  tags          = { Name = "${var.cluster_name}-nat" }
}

resource "aws_subnet" "private" {
  for_each = { for index, az in local.azs : az => index }

  vpc_id            = aws_vpc.this.id
  cidr_block        = cidrsubnet(aws_vpc.this.cidr_block, 8, each.value + 10)
  availability_zone = each.key
  tags = {
    Name                                        = "${var.cluster_name}-private-${each.key}"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/internal-elb"           = "1"
  }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }
}

resource "aws_route_table_association" "private" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}

module "eks_cluster" {
  source = "../../"

  cluster_name                 = var.cluster_name
  kubernetes_version           = "1.37"
  subnet_ids                   = [for subnet in aws_subnet.private : subnet.id]
  endpoint_public_access_cidrs = var.cluster_endpoint_public_access_cidrs
}

data "aws_eks_cluster" "this" {
  name       = module.eks_cluster.cluster_name
  depends_on = [module.eks_cluster]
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

resource "kubernetes_namespace_v1" "sandbox" {
  metadata {
    name = var.namespace
  }
}

module "sandbox_workload" {
  source = "../../modules/workload"

  cluster_name  = module.eks_cluster.cluster_name
  namespace     = var.namespace
  sandbox_modes = ["isolated", "confidential"]
  name          = var.workload_name
  mode          = "isolated"
  image         = "public.ecr.aws/nginx/nginx-unprivileged:alpine"
  replicas      = 1
  port          = 8080
  allow_ingress = false
  run_as_user   = 101

  depends_on = [module.eks_cluster, kubernetes_namespace_v1.sandbox]
}

output "cluster_name" {
  value = module.eks_cluster.cluster_name
}

output "workload_role_arn" {
  value = module.sandbox_workload.role_arn
}

output "service_account" {
  value = module.sandbox_workload.service_account
}
